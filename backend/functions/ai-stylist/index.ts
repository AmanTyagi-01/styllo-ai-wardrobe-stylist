// SwipeWardrobe Edge Function stub: ai-stylist
//
// POST {
//   "messages": [{ "role": "user" | "assistant", "content": "..." }, ...],
//   "wardrobeItemIds": ["<uuid>", ...]        // optional context selection
// }
// Validates the caller's Supabase JWT and — once an AI provider is wired in —
// will answer styling questions grounded in the caller's own wardrobe
// (fetched server-side with the caller's identity, so RLS still applies).
//
// Secrets (set with `supabase secrets set`, never committed):
//   AI_API_KEY  — required; without it this function returns 501.
//   AI_MODEL    — optional model name override for the chosen provider.
// SUPABASE_URL / SUPABASE_ANON_KEY are injected by the Supabase platform.

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

function json(body: unknown, status: number): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json" },
  });
}

async function requireUser(req: Request): Promise<{ id: string } | null> {
  const authHeader = req.headers.get("Authorization");
  if (!authHeader?.startsWith("Bearer ")) return null;

  const supabaseUrl = Deno.env.get("SUPABASE_URL");
  const anonKey = Deno.env.get("SUPABASE_ANON_KEY");
  if (!supabaseUrl || !anonKey) return null;

  const res = await fetch(`${supabaseUrl}/auth/v1/user`, {
    headers: { Authorization: authHeader, apikey: anonKey },
  });
  if (!res.ok) return null;
  const user = await res.json();
  return typeof user?.id === "string" ? { id: user.id } : null;
}

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: corsHeaders });
  if (req.method !== "POST") return json({ error: "method_not_allowed" }, 405);

  const user = await requireUser(req);
  if (!user) return json({ error: "unauthorized", message: "A valid Supabase session is required." }, 401);

  const apiKey = Deno.env.get("AI_API_KEY");
  if (!apiKey) {
    return json(
      {
        error: "not_configured",
        message:
          "The AI Stylist is not configured on the server (AI_API_KEY is missing). " +
          "Local outfit recommendations in the app remain available.",
      },
      501,
    );
  }

  let body: { messages?: unknown; wardrobeItemIds?: unknown };
  try {
    body = await req.json();
  } catch {
    return json({ error: "invalid_json" }, 400);
  }

  const messages = Array.isArray(body.messages) ? body.messages : [];
  const valid = messages.length > 0 && messages.every(
    (m) =>
      m !== null && typeof m === "object" &&
      ["user", "assistant"].includes((m as { role?: unknown }).role as string) &&
      typeof (m as { content?: unknown }).content === "string",
  );
  if (!valid) {
    return json(
      { error: "invalid_messages", message: "messages must be a non-empty array of { role, content } objects." },
      400,
    );
  }

  // TODO(provider): fetch the caller's wardrobe rows (RLS-scoped, using the
  // caller's JWT — never another user's data), build a grounded prompt that
  // references only garments the caller actually owns, call the configured
  // provider with `apiKey` (model: Deno.env.get("AI_MODEL")), and return
  //   { reply: string, suggestedOutfitItemIds: string[] }
  // Do not ship a canned/fake chat responder and present it as AI.
  return json(
    {
      error: "not_implemented",
      message:
        "AI_API_KEY is configured, but no AI provider integration has been implemented yet. " +
        "Use the app's local recommendation engine in the meantime.",
    },
    501,
  );
});
