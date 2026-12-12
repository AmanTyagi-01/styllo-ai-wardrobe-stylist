# SwipeWardrobe — Production Setup

Everything needed to take SwipeWardrobe from local mode to a production
release. Follow the steps **in order**. Until a step is done, the
corresponding feature stays visibly "not configured" in the app — nothing is
faked in the meantime.

The backend pack lives at `~/workspace/swipewardrobe/backend/`:

| File | Purpose |
| --- | --- |
| `supabase_schema.sql` | Tables, constraints, indexes, `updated_at` triggers, Row-Level Security, grants |
| `storage.sql` | Private `garment-images` and `inspiration-images` buckets with per-user policies |
| `functions/classify-garment/index.ts` | AI garment classification (needs `VISION_API_KEY`) |
| `functions/ai-stylist/index.ts` | Wardrobe-aware AI stylist (needs `AI_API_KEY`) |
| `functions/weather-style/index.ts` | Live weather for styling (needs `WEATHER_API_KEY`) |
| `.env.example` | Every required variable — placeholders only, no real secrets |

---

## 1. Create the Supabase project and apply the schema

1. Create a project at [supabase.com](https://supabase.com).
2. Install the [Supabase CLI](https://supabase.com/docs/guides/cli) and link:

   ```bash
   supabase login
   supabase link --project-ref <your-project-ref>
   ```

3. Apply the database schema, then the storage configuration. Either paste
   each file into Dashboard → SQL Editor and run it, or use `psql`:

   ```bash
   psql "$DATABASE_URL" -f backend/supabase_schema.sql
   psql "$DATABASE_URL" -f backend/storage.sql
   ```

   Both files are idempotent, so re-running them is safe.

   This creates: `profiles`, `user_preferences`, `wardrobe_items`, `outfits`,
   `outfit_items`, `swipe_interactions`, `saved_outfits`, `outfit_history`,
   `calendar_entries`, `inspiration_uploads`, `subscriptions` — all with
   Row-Level Security enabled so a user can only ever access their own rows,
   and two **private** storage buckets. Images are stored as objects in the
   buckets (paths namespaced `{user_id}/...`); database rows store only the
   object path, never image bytes. The app must use short-lived signed URLs
   to display images — do not make the buckets public.

4. Verify in the Dashboard: tables exist, RLS is **on** for every table, and
   both buckets are private.

---

## 2. Configure Authentication

Dashboard → Authentication:

1. **Email** provider: enable it. Sign-up, email verification and password
   reset are handled by Supabase (this powers the app's Sign In, Sign Up,
   Email Verification, Forgot Password and Password Reset screens).
2. **Google** provider (for "Continue with Google"):
   - In Google Cloud Console, create an OAuth 2.0 client.
   - Paste the client ID/secret into the Supabase Google provider settings
     (`GOOGLE_CLIENT_ID` / `GOOGLE_CLIENT_SECRET` in `backend/.env.example`).
   - Add the Supabase callback URL shown in the Dashboard to the Google
     client's authorised redirect URIs.
3. **URL Configuration**: add the app's redirect URLs / deep links for
   Android and iOS so verification and reset links return to the app.
4. Customise the email templates (verification, reset) with SwipeWardrobe
   branding.

Smoke-test with two accounts before continuing (see the checklist in §8).

---

## 3. Deploy the Edge Functions and set secrets

Set provider secrets (server-side only — never in the app):

```bash
supabase secrets set VISION_API_KEY=<...> VISION_API_URL=<...>
supabase secrets set AI_API_KEY=<...> AI_MODEL=<...>
supabase secrets set WEATHER_API_KEY=<...> WEATHER_API_URL=<...>
supabase secrets set BILLING_WEBHOOK_SECRET=<...>
```

Deploy:

```bash
cd ~/workspace/swipewardrobe/backend
supabase functions deploy classify-garment
supabase functions deploy ai-stylist
supabase functions deploy weather-style
```

Behaviour contract of the stubs — replace each `TODO(provider)` section with
your real provider integration before launch:

| Situation | Response |
| --- | --- |
| No / invalid Supabase JWT | `401` |
| Provider key missing | `501 {"error":"not_configured", ...}` — the app falls back (manual classification / on-device stylist / season-based styling) and tells the user |
| Key present, provider not yet integrated | `501 {"error":"not_implemented", ...}` |

The stubs never fabricate classifications, chat replies or weather.

---

## 4. Create the Pro store products and billing

1. **Google Play Console**: create the Pro subscription product for
   application ID `com.swipewardrobe.swipewardrobe`.
2. **App Store Connect**: create the matching Pro subscription for bundle ID
   `com.swipewardrobe.swipewardrobe` (same product ID on both stores where
   possible).
3. Set that product ID as `PRO_PRODUCT_ID` for builds (§5).
4. Wire a **billing webhook / receipt-verification endpoint** that:
   - verifies purchase receipts with the store,
   - checks `BILLING_WEBHOOK_SECRET`,
   - writes the user's row in the `subscriptions` table using the
     **service role** (clients have read-own access only — a client cannot
     grant itself Pro).
5. Test purchase, expiry, restore and refund flows in the store sandbox
   environments. Until this step is complete and tested, the upgrade screen
   must remain in its "billing not configured" state — no simulated
   purchases.

---

## 5. Pass configuration to the app builds

Only **public** values go into the app binary:

```bash
flutter build appbundle --release \
  --dart-define=SUPABASE_URL=https://<project-ref>.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=<anon-key> \
  --dart-define=AI_CLASSIFIER_ENDPOINT=https://<project-ref>.supabase.co/functions/v1/classify-garment \
  --dart-define=AI_STYLIST_ENDPOINT=https://<project-ref>.supabase.co/functions/v1/ai-stylist \
  --dart-define=WEATHER_API_KEY=<public-key-if-applicable> \
  --dart-define=PRO_PRODUCT_ID=<store-product-id>
```

Rules:

- `SUPABASE_ANON_KEY` is safe to ship **only because** RLS is enabled —
  keep it that way.
- `SUPABASE_SERVICE_ROLE_KEY`, `DATABASE_URL`, `VISION_API_KEY`,
  `AI_API_KEY` and `BILLING_WEBHOOK_SECRET` must **never** be passed to the
  app or committed to the repository.
- Keep real values in your CI/secret manager; `backend/.env.example` stays
  placeholders-only.

---

## 6. Signing

### Android

1. Create a release keystore and keep it backed up securely (losing it means
   losing the ability to update the Play listing):

   ```bash
   keytool -genkey -v -keystore ~/swipewardrobe-release.jks \
     -keyalg RSA -keysize 2048 -validity 10000 -alias swipewardrobe
   ```

2. Create `android/key.properties` (not committed) pointing at the keystore,
   and confirm `android/app/build.gradle` loads it for the release build
   type.
3. Verify a signed bundle: `flutter build appbundle --release`, then upload
   to a Play Console internal-testing track first.

### iOS (macOS)

1. In Xcode, select the development team for the Runner target
   (bundle ID `com.swipewardrobe.swipewardrobe`).
2. Use automatic signing for development; for release, ensure the App Store
   provisioning profile and distribution certificate are in place (or let
   Xcode manage signing with an App Store Connect account).
3. Archive via Xcode or `flutter build ipa --release` and upload to
   TestFlight first.

---

## 7. Privacy policy and terms

- The Stitch design includes in-app Privacy Policy and Terms of Service
  screens. Host the full documents at stable public HTTPS URLs and link those
  URLs from the app screens **and** from both store listings (both stores
  require a privacy policy URL for an app with accounts and user photos).
- The documents must accurately describe: account data, wardrobe photos
  (stored privately in Supabase Storage), what is sent to the AI/weather
  providers configured in §3, and how account deletion works.
- Account deletion must delete the Auth user and cascade to profiles,
  wardrobe data and stored images — test it with a throwaway account.

---

## 8. Pre-launch checklist

**Backend**

- [ ] `supabase_schema.sql` and `storage.sql` applied; RLS on everywhere; buckets private
- [ ] Two-user test: user A cannot read/modify user B's rows or storage objects
- [ ] Edge Functions deployed; no-JWT call returns `401`; missing key returns `501 not_configured`
- [ ] Real provider integrated in each function (no `not_implemented` left)
- [ ] Auth: email sign-up + verification + reset tested end-to-end
- [ ] Google sign-in tested on Android and iOS
- [ ] Account deletion tested (Auth user, rows and images removed)

**Billing**

- [ ] Pro product live in Play Console and App Store Connect
- [ ] Webhook verifies receipts and writes `subscriptions` via service role
- [ ] Purchase, restore, expiry and refund tested in sandbox
- [ ] A client cannot insert/update its own `subscriptions` row

**App**

- [ ] Release builds made with the production `--dart-define` values (§5)
- [ ] Android release bundle signed with the release keystore (not debug)
- [ ] iOS archive signed and uploaded from macOS/Xcode; TestFlight pass done
- [ ] `flutter analyze` → no issues; `flutter test` → all passing
- [ ] Camera/gallery permission flows tested on a real Android device and a real iPhone
- [ ] Privacy policy and terms URLs live and linked in-app and in both listings
- [ ] Screenshots captured (light + dark) for both store listings
- [ ] No secrets in the repository (`git grep` for keys before release)
