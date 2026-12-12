// SwipeWardrobe Edge Function stub: classify-garment
//
// POST { "imagePath": "<user_id>/<file>.jpg", "bucket": "garment-images" }
// Validates the caller's Supabase JWT, checks the image path belongs to the
// caller, and — once a vision provider is wired in — will return suggested
// category / colours / pattern / season for user confirmation.
//
// Secrets (set with `supabase secrets set`, never committed):
//   VISION_API_KEY  — required; without it this function returns 501.
//   VISION_API_URL  — optional provider endpoint override.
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

  const apiKey = Deno.env.get("VISION_API_KEY");
  if (!apiKey) {
    return json(
      {
        error: "not_configured",
        message:
          "AI garment classification is not configured on the server (VISION_API_KEY is missing). " +
          "The garment can still be added with manual classification in the app.",
      },
      501,
    );
  }

  let body: { imagePath?: unknown; bucket?: unknown };
  try {
    body = await req.json();
  } catch {
    return json({ error: "invalid_json" }, 400);
  }

  const imagePath = typeof body.imagePath === "string" ? body.imagePath : "";
  const bucket = body.bucket === "inspiration-images" ? "inspiration-images" : "garment-images";
  if (!imagePath || !imagePath.startsWith(`${user.id}/`)) {
    return json(
      { error: "invalid_image_path", message: "imagePath must point to an object inside the caller's own storage folder." },
      400,
    );
  }

  // TODO(provider): create a short-lived signed URL for `bucket`/`imagePath`
  // with the service role, send it to the configured vision provider using
  // `apiKey`, and map the provider response to:
  //   { category, subcategory, primaryColour, secondaryColours, pattern,
  //     season, occasions, styleTags }
  // Never return invented confidence scores. Until a provider is integrated,
  // fail honestly instead of fabricating a classification.
  void bucket;
  return json(
    {
      error: "not_implemented",
      message:
        "VISION_API_KEY is configured, but no vision provider integration has been implemented yet. " +
        "Use manual classification in the app.",
    },
    501,
  );
});
