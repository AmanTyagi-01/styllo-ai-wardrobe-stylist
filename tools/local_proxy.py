#!/usr/bin/env python3
"""Local forwarding proxy for the SwipeWardrobe build environment.

Why this exists: this sandbox's egress proxy (hatch-egress-proxy:3128)
requires preemptive Proxy-Authorization and resets unauthenticated
CONNECT attempts. curl handles that from the credentialled *_proxy env
vars, but Gradle's HTTP client only answers 407 challenges, so its
connections get reset. This forwarder listens on 127.0.0.1:18080 (no
auth) and relays to the egress proxy, injecting the credentials read
from the https_proxy environment variable at runtime. No credentials
are stored in this file.
"""
import base64
import os
import select
import socket
import threading
import urllib.parse

LISTEN_HOST = "127.0.0.1"
LISTEN_PORT = 18080


def upstream_and_auth():
    raw = os.environ.get("https_proxy") or os.environ.get("HTTPS_PROXY") or ""
    u = urllib.parse.urlparse(raw)
    host = u.hostname or "hatch-egress-proxy"
    port = u.port or 3128
    auth = ""
    if u.username:
        token = base64.b64encode(
            f"{urllib.parse.unquote(u.username)}:{urllib.parse.unquote(u.password or '')}".encode()
        ).decode()
        auth = f"Proxy-Authorization: Basic {token}\r\n"
    return host, port, auth


UP_HOST, UP_PORT, UP_AUTH = upstream_and_auth()


def pipe(a, b):
    try:
        while True:
            r, _, _ = select.select([a], [], [], 60)
            if not r:
                break
            data = a.recv(65536)
            if not data:
                break
            b.sendall(data)
    except OSError:
        pass
    finally:
        for s in (a, b):
            try:
                s.shutdown(socket.SHUT_RDWR)
            except OSError:
                pass


def read_until(sock, marker=b"\r\n\r\n", limit=262144):
    buf = b""
    while marker not in buf and len(buf) < limit:
        chunk = sock.recv(65536)
        if not chunk:
            break
        buf += chunk
    return buf


def handle(client):
    try:
        client.settimeout(30)
        req = read_until(client)
        if not req:
            client.close()
            return
        first_line = req.split(b"\r\n", 1)[0].decode("latin1")
        parts = first_line.split(" ")
        method = parts[0].upper()
        upstream = socket.create_connection((UP_HOST, UP_PORT), timeout=30)
        if method == "CONNECT":
            target = parts[1]
            head = f"CONNECT {target} HTTP/1.1\r\nHost: {target}\r\n{UP_AUTH}Proxy-Connection: Keep-Alive\r\n\r\n".encode()
            upstream.sendall(head)
            resp = read_until(upstream)
            status = resp.split(b"\r\n", 1)[0]
            if b" 200 " not in status and not status.endswith(b" 200"):
                client.sendall(resp)
                upstream.close()
                client.close()
                return
            # Any bytes already read past the header belong to the tunnel.
            extra = resp.split(b"\r\n\r\n", 1)[1] if b"\r\n\r\n" in resp else b""
            client.sendall(b"HTTP/1.1 200 Connection Established\r\n\r\n")
            if extra:
                client.sendall(extra)
            t = threading.Thread(target=pipe, args=(client, upstream), daemon=True)
            t.start()
            pipe(upstream, client)
        else:
            # Plain HTTP: forward the request, injecting proxy auth and
            # stripping any Proxy-Authorization the client may have sent.
            lines = req.split(b"\r\n")
            out = [lines[0]]
            for line in lines[1:]:
                if line.lower().startswith(b"proxy-authorization:"):
                    continue
                out.append(line)
            head = b"\r\n".join(out)
            if UP_AUTH:
                head = head.replace(b"\r\n\r\n", ("\r\n" + UP_AUTH.rstrip("\r\n") + "\r\n\r\n").encode(), 1) \
                    if b"\r\n\r\n" in head else head + UP_AUTH.encode()
            upstream.sendall(head)
            t = threading.Thread(target=pipe, args=(client, upstream), daemon=True)
            t.start()
            pipe(upstream, client)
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
    print(f"local_proxy listening on {LISTEN_HOST}:{LISTEN_PORT} -> {UP_HOST}:{UP_PORT}", flush=True)
    while True:
        client, _ = srv.accept()
        threading.Thread(target=handle, args=(client,), daemon=True).start()


if __name__ == "__main__":
    main()
