# SwipeWardrobe — Supabase Backend Pack

Auth, database, image storage, and server-side function stubs for the
SwipeWardrobe Flutter app. No real credentials live in this folder — see
`.env.example` for the full list of values you must supply.

## Contents

| File | Purpose |
| --- | --- |
| `supabase_schema.sql` | Tables, constraints, indexes, `updated_at` triggers, Row-Level Security policies, and grants. |
| `storage.sql` | Private `garment-images` and `inspiration-images` buckets with per-user folder policies. |
| `functions/classify-garment/index.ts` | Edge Function stub: AI garment classification (needs `VISION_API_KEY`). |
| `functions/ai-stylist/index.ts` | Edge Function stub: wardrobe-aware AI stylist chat (needs `AI_API_KEY`). |
| `functions/weather-style/index.ts` | Edge Function stub: live weather for outfit suggestions (needs `WEATHER_API_KEY`). |
| `.env.example` | Every required/optional variable, placeholders only. |

## Data model at a glance

- `profiles` — one row per Auth user (`id` = `auth.users.id`).
- `user_preferences` — styles, colours, fits, theme, units, default location, notification settings.
- `wardrobe_items` — garments. Images live in Storage; only object **paths** are stored here.
- `outfits` + `outfit_items` — outfits and their garments, each with a `slot` (top, bottom, footwear, …).
- `swipe_interactions` — append-only Discover log; `direction` is `left` (pass) or `right` (like).
- `saved_outfits` — dedicated save table (own timestamp/folder/note) instead of a flag on `outfits`.
- `outfit_history` — viewed / liked / passed / saved / worn events.
- `calendar_entries` — planner rows: an outfit (optional) on a date, `planned` → `worn`/`cancelled`.
- `inspiration_uploads` — "Inspired By" photos, detected/missing categories, and the outfit created from them.
- `subscriptions` — `free`/`pro` plan and billing status. **Read-own only for clients**; rows are written by the service role from a verified billing webhook so users cannot grant themselves Pro.

## Setup (in order)

### 1. Prerequisites

- A [Supabase](https://supabase.com) account and a new project.
- The [Supabase CLI](https://supabase.com/docs/guides/cli) installed locally.
- A copy of `.env.example` filled in inside your secret manager / an uncommitted local file.

### 2. Link the CLI to your project

```bash
supabase login
supabase link --project-ref <your-project-ref>
```

### 3. Apply the database schema

Option A — Supabase Dashboard → SQL Editor: paste and run `supabase_schema.sql`,
then `storage.sql`.

Option B — command line:

```bash
psql "$DATABASE_URL" -f supabase_schema.sql
psql "$DATABASE_URL" -f storage.sql
```

Both files are idempotent (`if not exists` / `on conflict` / policy drops), so
re-running them is safe.

### 4. Configure Authentication

In the Dashboard → Authentication:

- Enable the **Email** provider (sign-up, email verification, password reset
  templates are handled by Supabase).
- Optionally enable **Google**: paste the OAuth client ID/secret
  (`GOOGLE_CLIENT_ID` / `GOOGLE_CLIENT_SECRET` in `.env.example`).
- Add your app's redirect URLs (deep links for Android/iOS) under
  *URL Configuration*.

### 5. Verify Storage

Dashboard → Storage should show two **private** buckets: `garment-images` and
`inspiration-images` (10 MiB limit, image MIME types only).

Upload paths are namespaced by user id — the policies enforce this:

```text
garment-images/{user_id}/{item_id}.jpg
inspiration-images/{user_id}/{upload_id}.jpg
```

The app must request short-lived **signed URLs** to display images; do not make
the buckets public.

### 6. Set Edge Function secrets

```bash
supabase secrets set VISION_API_KEY=<...> VISION_API_URL=<...>
supabase secrets set AI_API_KEY=<...> AI_MODEL=<...>
supabase secrets set WEATHER_API_KEY=<...> WEATHER_API_URL=<...>
```

`SUPABASE_URL` and `SUPABASE_ANON_KEY` are injected automatically.
`SUPABASE_SERVICE_ROLE_KEY` is also available to functions automatically —
keep it server-side only.

### 7. Deploy the Edge Functions

From this `backend/` folder:

```bash
supabase functions deploy classify-garment
supabase functions deploy ai-stylist
supabase functions deploy weather-style
```

Current behaviour of each stub, by design:

- No/invalid Supabase JWT → `401`.
- Provider key missing → `501 {"error":"not_configured", ...}` with a clear
  message; the app falls back to manual classification / local
  recommendations / season-based suggestions and says so.
- Key present → `501 {"error":"not_implemented", ...}` until a real provider
  integration replaces the marked `TODO(provider)` section. The stubs never
  fabricate classifications, chat replies, or weather.

### 8. Configure the Flutter app

Give the app **only** the public values:

```bash
flutter run \
  --dart-define=SWIPEWARDROBE_SUPABASE_URL=https://<project-ref>.supabase.co \
  --dart-define=SWIPEWARDROBE_SUPABASE_ANON_KEY=<anon-key>
```

Never ship the service-role key, provider API keys, or `DATABASE_URL` in the
app — all privileged calls go through Edge Functions.

### 9. Subscriptions

- Clients read their row in `subscriptions` to determine Free/Pro.
- Purchases are verified by your store/billing webhook, which writes rows
  using the service role (RLS-bypassing) after verifying the receipt and
  `BILLING_WEBHOOK_SECRET`.
- Until billing is configured and tested, the app must show the upgrade screen
  as unavailable rather than simulating a successful purchase.

### 10. Smoke-test security

With two test users A and B, confirm:

1. A cannot select/update/delete any of B's rows in any table (RLS).
2. A cannot download B's objects from either storage bucket, even with a path.
3. Calling an Edge Function without a JWT returns `401`.
4. Calling one without its provider key returns `501 not_configured`.
5. A cannot insert/update a `subscriptions` row to grant themselves Pro.
