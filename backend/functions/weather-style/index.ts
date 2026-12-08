// SwipeWardrobe Edge Function stub: weather-style
//
// POST { "latitude": 28.61, "longitude": 77.20 }
//   or { "locationLabel": "New Delhi" }
// Validates the caller's Supabase JWT and — once a weather provider is wired
// in — will return real current conditions so the app can adapt outfit
// suggestions. It must never fabricate weather data.
//
// Secrets (set with `supabase secrets set`, never committed):
//   WEATHER_API_KEY  — required; without it this function returns 501.
//   WEATHER_API_URL  — optional provider endpoint override.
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

  const apiKey = Deno.env.get("WEATHER_API_KEY");
  if (!apiKey) {
    return json(
      {
        error: "not_configured",
        message:
          "Live weather is not configured on the server (WEATHER_API_KEY is missing). " +
          "The app should fall back to season-based suggestions and say so.",
      },
      501,
    );
  }

  let body: { latitude?: unknown; longitude?: unknown; locationLabel?: unknown };
  try {
    body = await req.json();
  } catch {
    return json({ error: "invalid_json" }, 400);
  }

  const lat = typeof body.latitude === "number" ? body.latitude : null;
  const lon = typeof body.longitude === "number" ? body.longitude : null;
  const label = typeof body.locationLabel === "string" ? body.locationLabel.trim() : "";

  const validCoords =
    lat !== null && lon !== null && lat >= -90 && lat <= 90 && lon >= -180 && lon <= 180;
  if (!validCoords && !label) {
    return json(
      {
        error: "invalid_location",
        message: "Provide latitude/longitude or a locationLabel.",
      },
      400,
    );
  }

  // TODO(provider): call the configured weather provider with `apiKey` for the
  // supplied coordinates/label and normalise the response to:
  //   { temperatureC, condition, humidityPercent, windKph, observedAt, source }
  // Return the provider's real observation time. Never invent conditions.
  return json(
    {
      error: "not_implemented",
      message:
        "WEATHER_API_KEY is configured, but no weather provider integration has been implemented yet. " +
        "No weather data is available from this endpoint yet.",
    },
    501,
  );
});
