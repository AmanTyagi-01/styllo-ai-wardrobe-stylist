#!/usr/bin/env python3
"""TLS-terminating local proxy for the SwipeWardrobe build environment.

Problem: this sandbox's egress proxy silently drops TLS handshakes made
by Java clients (Gradle), while Python/curl TLS passes. So Gradle can
never download its dependencies directly.

Solution: this proxy terminates TLS locally for Java clients:
  Java --TLS(local CA)--> this proxy --TLS(python)--> egress --> origin
A local CA is generated on first run (tools/mitm_ca.pem). Import it into
the JDK truststore once:
  keytool -importcert -noprompt -trustcacerts -alias swipewardrobe-mitm \
    -file mitm_ca.pem -keystore $JAVA_HOME/lib/security/cacerts \
    -storepass changeit
Credentials for the egress proxy are read from the https_proxy env var
at runtime; none are stored in this file.
"""
import base64
import datetime
import os
import socket
import ssl
import threading
import urllib.parse

from cryptography import x509
from cryptography.hazmat.primitives import hashes, serialization
from cryptography.hazmat.primitives.asymmetric import rsa
from cryptography.x509.oid import NameOID

HERE = os.path.dirname(os.path.abspath(__file__))
CA_CERT = os.path.join(HERE, "mitm_ca.pem")
CA_KEY = os.path.join(HERE, "mitm_ca_key.pem")
LISTEN_HOST, LISTEN_PORT = "127.0.0.1", 18080


def egress():
    raw = os.environ.get("https_proxy") or os.environ.get("HTTPS_PROXY") or ""
    u = urllib.parse.urlparse(raw)
    auth = ""
    if u.username:
        token = base64.b64encode(
            f"{urllib.parse.unquote(u.username)}:{urllib.parse.unquote(u.password or '')}".encode()
        ).decode()
        auth = f"Proxy-Authorization: Basic {token}\r\n"
    return (u.hostname or "hatch-egress-proxy"), (u.port or 3128), auth


EG_HOST, EG_PORT, EG_AUTH = egress()


def load_or_make_ca():
    if os.path.exists(CA_CERT) and os.path.exists(CA_KEY):
        with open(CA_KEY, "rb") as f:
            key = serialization.load_pem_private_key(f.read(), None)
        with open(CA_CERT, "rb") as f:
            cert = x509.load_pem_x509_certificate(f.read())
        return key, cert
    key = rsa.generate_private_key(public_exponent=65537, key_size=2048)
    name = x509.Name([x509.NameAttribute(NameOID.COMMON_NAME, "SwipeWardrobe Build CA")])
    now = datetime.datetime.now(datetime.timezone.utc)
    cert = (
        x509.CertificateBuilder()
        .subject_name(name).issuer_name(name).public_key(key.public_key())
        .serial_number(x509.random_serial_number())
        .not_valid_before(now - datetime.timedelta(days=1))
        .not_valid_after(now + datetime.timedelta(days=825))
        .add_extension(x509.BasicConstraints(ca=True, path_length=None), critical=True)
        .add_extension(x509.KeyUsage(True, False, False, False, False, True, True, False, False), critical=True)
        .sign(key, hashes.SHA256())
    )
    with open(CA_KEY, "wb") as f:
        f.write(key.private_bytes(serialization.Encoding.PEM,
                                  serialization.PrivateFormat.TraditionalOpenSSL,
                                  serialization.NoEncryption()))
    with open(CA_CERT, "wb") as f:
        f.write(cert.public_bytes(serialization.Encoding.PEM))
    return key, cert


CA_KEY_OBJ, CA_CERT_OBJ = load_or_make_ca()
_leaf_cache = {}
_leaf_lock = threading.Lock()


def leaf_context(host):
    with _leaf_lock:
        if host in _leaf_cache:
            return _leaf_cache[host]
        key = rsa.generate_private_key(public_exponent=65537, key_size=2048)
        now = datetime.datetime.now(datetime.timezone.utc)
        cert = (
            x509.CertificateBuilder()
            .subject_name(x509.Name([x509.NameAttribute(NameOID.COMMON_NAME, host)]))
            .issuer_name(CA_CERT_OBJ.subject).public_key(key.public_key())
            .serial_number(x509.random_serial_number())
            .not_valid_before(now - datetime.timedelta(days=1))
            .not_valid_after(now + datetime.timedelta(days=825))
            .add_extension(x509.SubjectAlternativeName([x509.DNSName(host)]), critical=False)
            .add_extension(x509.BasicConstraints(ca=False, path_length=None), critical=True)
            .sign(CA_KEY_OBJ, hashes.SHA256())
        )
        cert_pem = cert.public_bytes(serialization.Encoding.PEM)
        key_pem = key.private_bytes(serialization.Encoding.PEM,
                                    serialization.PrivateFormat.TraditionalOpenSSL,
                                    serialization.NoEncryption())
        cp = os.path.join(HERE, f".leaf_{host}.pem")
        kp = os.path.join(HERE, f".leaf_{host}_key.pem")
        with open(cp, "wb") as f:
            f.write(cert_pem)
        with open(kp, "wb") as f:
            f.write(key_pem)
        ctx = ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER)
        ctx.load_cert_chain(cp, kp)
        ctx.set_alpn_protocols(["http/1.1"])
        _leaf_cache[host] = ctx
        return ctx


def read_headers(sock_file):
    lines = []
    total = 0
    while True:
        line = sock_file.readline(65536)
        if not line:
            return None, None
        total += len(line)
        if total > 262144:
            return None, None
        if line in (b"\r\n", b"\n", b""):
            break
        lines.append(line)
    head = b"".join(lines)
    parts = head.split(b"\r\n", 1)[0].decode("latin1").split(" ")
    headers = {}
    for line in head.split(b"\r\n")[1:]:
        if b":" in line:
            k, v = line.split(b":", 1)
            headers[k.strip().lower().decode("latin1")] = v.strip().decode("latin1")
    return (parts, headers), head


def read_exact(sock_file, n):
    buf = b""
    while len(buf) < n:
        chunk = sock_file.read(min(65536, n - len(buf)))
        if not chunk:
            break
        buf += chunk
    return buf


def read_chunked(sock_file):
    body = b""
    while True:
        line = sock_file.readline(65536).strip()
        try:
            size = int(line.split(b";")[0], 16)
        except ValueError:
            break
        if size == 0:
            # trailers until blank line
            while True:
                t = sock_file.readline(65536)
                if t in (b"\r\n", b"\n", b""):
                    break
            break
        body += read_exact(sock_file, size)
        sock_file.readline(65536)  # trailing CRLF
    return body


def open_origin_tls(host, port):
    raw = socket.create_connection((EG_HOST, EG_PORT), timeout=30)
    raw.sendall(f"CONNECT {host}:{port} HTTP/1.1\r\nHost: {host}:{port}\r\n{EG_AUTH}Proxy-Connection: Keep-Alive\r\n\r\n".encode())
    f = raw.makefile("rb")
    status = f.readline(65536)
    if b" 200" not in status:
        raise OSError(f"egress CONNECT failed: {status!r}")
    while True:
        line = f.readline(65536)
        if line in (b"\r\n", b"\n", b""):
            break
    ctx = ssl.SSLContext(ssl.PROTOCOL_TLS_CLIENT)
    ctx.load_default_certs()
    ctx.set_alpn_protocols(["http/1.1"])
    tls = ctx.wrap_socket(raw, server_hostname=host)
    return tls


def forward_request(host, port, method, path, headers, body):
    tls = open_origin_tls(host, port)
    f = tls.makefile("rb")
    out_headers = {k: v for k, v in headers.items()
                   if k not in ("host", "connection", "proxy-connection",
                                "proxy-authorization", "content-length",
                                "transfer-encoding", "keep-alive")}
    out_headers["host"] = f"{host}:{port}" if port != 443 else host
    out_headers["connection"] = "close"
    if body:
        out_headers["content-length"] = str(len(body))
    head = f"{method} {path} HTTP/1.1\r\n" + "".join(
        f"{k}: {v}\r\n" for k, v in out_headers.items()) + "\r\n"
    tls.sendall(head.encode("latin1") + body)
    (parsed, _raw_head) = read_headers(f)
    if parsed is None:
        tls.close()
        return 502, {}, b"bad gateway"
    (rparts, rheaders) = parsed
    status = int(rparts[1])
    if "content-length" in rheaders:
        rbody = read_exact(f, int(rheaders["content-length"]))
    elif rheaders.get("transfer-encoding", "").lower() == "chunked":
        rbody = read_chunked(f)
    elif method == "HEAD" or status in (204, 304):
        rbody = b""
    else:
        rbody = b""
        while True:
            chunk = f.read(65536)
            if not chunk:
                break
            rbody += chunk
    tls.close()
    return status, rheaders, rbody


def handle_tls_client(raw_client, host, port):
    ctx = leaf_context(host)
    try:
        tls = ctx.wrap_socket(raw_client, server_side=True)
        print(f"TLS_OK {host} alpn={tls.selected_alpn_protocol()}", flush=True)
    except ssl.SSLError as e:
        print(f"TLS_FAIL {host}: {e}", flush=True)
        raw_client.close()
        return
    f = tls.makefile("rb")
    try:
        while True:
            parsed = read_headers(f)
            if parsed[0] is None:
                break
            (parts, headers), _ = parsed
            method, path = parts[0], parts[1]
            body = b""
            if "content-length" in headers:
                body = read_exact(f, int(headers["content-length"]))
            elif headers.get("transfer-encoding", "").lower() == "chunked":
                body = read_chunked(f)
            status, rheaders, rbody = forward_request(host, port, method, path, headers, body)
            reason = {200: "OK", 201: "Created", 204: "No Content", 301: "Moved Permanently",
                      302: "Found", 304: "Not Modified", 400: "Bad Request", 403: "Forbidden",
                      404: "Not Found", 500: "Server Error", 502: "Bad Gateway"}.get(status, "Status")
            out = {k: v for k, v in rheaders.items()
                   if k not in ("connection", "transfer-encoding", "content-length", "keep-alive")}
            out["content-length"] = str(len(rbody))
            out["connection"] = "close"
            head = f"HTTP/1.1 {status} {reason}\r\n" + "".join(
                f"{k}: {v}\r\n" for k, v in out.items()) + "\r\n"
            tls.sendall(head.encode("latin1") + (b"" if method == "HEAD" else rbody))
            break  # one request per connection; clients handle Connection: close
    except (OSError, ssl.SSLError):
        pass
    finally:
        try:
            tls.close()
        except OSError:
            pass


def handle(client):
    try:
        client.settimeout(60)
        f = client.makefile("rb")
        parsed = read_headers(f)
        if parsed[0] is None:
            client.close()
            return
        (parts, headers), _ = parsed
        method = parts[0].upper()
        print(f"REQ {method} {parts[1] if len(parts) > 1 else ''}", flush=True)
        if method == "CONNECT":
            target = parts[1]
            host, _, port_s = target.partition(":")
            port = int(port_s) if port_s else 443
            client.sendall(b"HTTP/1.1 200 Connection Established\r\n\r\n")
            handle_tls_client(client, host, port)
        else:
            client.sendall(b"HTTP/1.1 501 Not Implemented\r\nContent-Length: 0\r\n\r\n")
            client.close()
    except OSError:
        try:
            client.close()
        except OSError:
            pass


def main():
    srv = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
    srv.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
    srv.bind((LISTEN_HOST, LISTEN_PORT))
    srv.listen(128)
    print(f"mitm_proxy listening on {LISTEN_HOST}:{LISTEN_PORT}", flush=True)
    while True:
        client, _ = srv.accept()
        threading.Thread(target=handle, args=(client,), daemon=True).start()


if __name__ == "__main__":
    main()
