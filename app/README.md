# SwipeWardrobe

**Don't Search Your Wardrobe. Swipe Your Style.**

SwipeWardrobe is a production-oriented wardrobe and outfit-styling app for
Android and iOS, built with Flutter. You digitise the clothes you already own,
and the app builds outfits from *your* wardrobe — swipe to like or pass, save
favourites, plan outfits on a calendar, and see your real style patterns over
time.

| | |
| --- | --- |
| Application ID | `com.swipewardrobe.swipewardrobe` |
| Framework | Flutter 3.24.5 · Dart 3.5.4 · Material 3 |
| Platforms | Android and iOS (one codebase) |
| Design source | Google Stitch project "SwipeWardrobe AI Stylist App" (107 screens) |

SwipeWardrobe was migrated from an Android Kotlin / Jetpack Compose app. The
original source is preserved unchanged at
`~/workspace/swipewardrobe/original_kotlin` (the supplied ZIP was left
untouched) and the migration decisions are documented in
`~/workspace/swipewardrobe/MIGRATION_SPEC.md`.

---

## Features

Bottom navigation follows the Stitch design: **Home · Wardrobe · Create
(centre) · Discover · Profile**.

| Area | What it does | Stitch screens |
| --- | --- | --- |
| Onboarding | Welcome, profile, style preferences, colours, fit, occasions, inspiration, climate & location, notifications, wardrobe setup, completion | 05–06, 14–24 |
| Authentication | Sign in / sign up, Google or email entry, forgot password, reset, email verification, success states. The **local account is real** (salted-hash password, persisted session); cloud sign-in and emailed resets activate when Supabase is configured (see *Configuration*) | 07–13 |
| Home | "What are we wearing today?" — outfit of the day built from your wardrobe, quick actions | 25 |
| Digital wardrobe | Overview, category views, search & filters, sort options, garment detail, edit, delete/archive, empty states | 26–34 |
| Add clothes | Camera, gallery & multi-upload via `image_picker`, manual entry; AI-recognition confirm-and-edit flow when a classifier endpoint is configured | 35–43 |
| Create Outfit | Occasion & style, weather & colour, must-use & exclude pieces, advanced preferences, generation results, honest "no outfit found" state | 44–51 |
| Discover | Swipe right to like, left to pass; save, undo, open outfit details, replace a garment, regenerate | 52 |
| Outfit Studio | View the outfit and each garment; replace top, bottom, footwear, accessories; add/remove pieces; save the modified combination. Preview uses your actual garment photos — there is no virtual try-on in this build | 53–60 |
| Saved outfits | Save/remove (with confirmation screen), search, detail view, empty state | 61–62, 67–68 |
| History & planner | Outfit history, recently worn, outfit calendar, weekly planner, mark worn | 63–66 |
| AI Stylist | Chat with suggested prompts and outfit responses. In this build the stylist is an **on-device, rule-based assistant**, clearly labelled as such; it answers from your actual wardrobe. A cloud AI endpoint can be configured (see *Configuration*) | 89–95 |
| Inspired By | Upload a reference photo, pick the categories/colours you like, build a matching outfit from your wardrobe, see which pieces you are missing, save the result | 96–100 |
| Weather styling | Season-based outfit suggestions. Live weather activates only when a weather API key is configured — the app never invents temperatures | 101 |
| Trends | Personal trends computed from your wardrobe and history. Live trend feeds require a configured data source and are labelled unavailable until then | 102 |
| Style DNA | Preferred colours, styles and outfit patterns **computed from your real wardrobe and saved outfits**, plus an editor for your preferences | 103–106 |
| Profile & settings | Edit profile, style settings, theme (light / dark / system), notification preferences, privacy & data, help & support, feedback, about, delete account | 69–75, 80–85 |
| Subscription | Free vs Pro comparison, usage & limits, upgrade and restore-purchase entry points — real billing only when store products are configured | 76–79 |
| States | Loading, error/offline, success/toast and empty states across the app | 86–88 |

Screen 107 (3D Digital Closet) is marked *Optional* in the design. It is
implemented as a 2D shelf-by-shelf closet view (one rail per category, your
actual garment photos) — a true 3D closet needs a 3D engine and is out of
scope; the screen says so rather than faking it.

## Brand themes — Obsidian Rose

Two genuinely different themes share one brand identity, applied
centrally in `lib/theme/app_theme.dart` (no screen hardcodes colours).
Theme choice (System / Light / Dark) persists across restarts.

- **Dark — Obsidian Rose:** background Obsidian Black `#09090B`,
  secondary Charcoal `#151416`, cards Dark Plum `#211015`, elevated
  `#2B1820`, primary Deep Burgundy `#501E2B`, accent Rose Gold
  `#C58D83`, text Warm Ivory `#F5EEE9`, secondary text Muted Taupe
  `#A99B98`, borders Dark Rose `#38252A`. Type: Playfair Display
  headlines, Plus Jakarta Sans body.
- **Light — Rose Ivory:** background Warm Ivory `#F5EEE9`, secondary
  `#EDE3DD`, cards `#FFFAF7` / `#F2E9E4`, primary Deep Burgundy
  `#501E2B`, accent `#A96F67` with Rose Gold `#C58D83` highlights,
  text `#24191B`, secondary text `#746665`, borders `#D8C7C2`.
  Type: EB Garamond headlines, Manrope body.

The original Stitch design tokens are inventoried in
`~/workspace/swipewardrobe/STITCH_DESIGN.md`; the screen-by-screen
mapping is in `~/workspace/swipewardrobe/SCREEN_COVERAGE_REPORT.md`.

---

## Screenshots

<!-- TODO: add screenshots before store submission.
     Suggested set: Home, Wardrobe, Discover (swipe), Outfit Studio,
     Style DNA — in both light and dark themes. -->

_Screenshots to be added._

---

## Architecture

Feature-based, layered structure. Business rules live in pure Dart under
`lib/core` and are covered by unit tests; the UI never talks to storage
directly.

```text
lib/
  core/
    models/       Garment, Outfit, UserPreferences
    logic/        Recommendation engine, colour compatibility,
                  wardrobe filtering, Style DNA statistics
    data/         WardrobeRepository over a LocalStore interface
                  (shared_preferences in the app, in-memory in tests),
                  sample starter wardrobe
    config/       AppConfig — feature gates from --dart-define values
    services/     Interfaces for Auth, AI classifier, AI stylist,
                  Weather and Billing (no fake implementations)
  state/          AppState (ChangeNotifier) — single source of truth
  theme/          Stitch design tokens, light + dark themes
  widgets/        Shared cards, tiles, empty/loading/error states
  features/
    onboarding/   auth/          home/          wardrobe/
    discover/     create/        outfit_studio/ saved/
    history/      planner/       stylist/       inspiration/
    weather/      trends/        style_dna/     profile/
    subscription/ shell/
  main.dart
```

Data flow:

```text
UI (features) ──▶ AppState (state) ──▶ WardrobeRepository (core/data)
                                            │
                                            ├─▶ LocalStore (shared_preferences)
                                            └─▶ Recommendation engine (core/logic)
```

Key design decisions:

- **Recommendations are real.** Outfits are assembled only from garments in
  the user's wardrobe, filtered by occasion, season, colour compatibility,
  must-use / excluded pieces, and previously shown combinations. Rationales
  are plain-language explanations of the rules that matched. There are no
  invented harmony/confidence percentages.
- **Persistence is real.** Wardrobe, outfits, swipe interactions, saved
  outfits, history, planner entries and preferences are stored on-device with
  `shared_preferences` and survive restarts.
- **Deleting a garment cleans up.** Outfits referencing a deleted garment have
  the reference removed (a defect in the original Kotlin app that was fixed
  during migration).

---

## Quick start

```bash
flutter pub get
flutter analyze
flutter test
flutter run            # local mode — no configuration needed
```

Full prerequisites and build commands (debug/release APK, iOS):
see **[BUILD_INSTRUCTIONS.md](BUILD_INSTRUCTIONS.md)**.

Production services (Supabase, AI, weather, billing):
see **[PRODUCTION_SETUP.md](PRODUCTION_SETUP.md)**.

Test evidence: see **[TESTING_REPORT.md](TESTING_REPORT.md)**.

---

## Configuration

Cloud and AI features are gated through compile-time values
(`AppConfig` in `lib/core/config/`). **No secret keys are stored in the app
source.** Only public values (Supabase URL and anon key) are passed to the
client; private provider keys live in Supabase Edge Function secrets.

| `--dart-define` | Enables | If missing |
| --- | --- | --- |
| `SUPABASE_URL` + `SUPABASE_ANON_KEY` | Supabase Auth, cloud database, profiles, cloud image storage, Google sign-in | App runs fully in local mode; account screens show a setup message |
| `AI_CLASSIFIER_ENDPOINT` | AI garment recognition via a secure backend endpoint | Manual classification with a clear "not configured" message |
| `AI_STYLIST_ENDPOINT` | Cloud AI stylist via a secure backend endpoint | On-device rule-based stylist, clearly labelled |
| `WEATHER_API_KEY` | Live weather and weather-based suggestions | Season-based styling with manual location/season selection |
| `PRO_PRODUCT_ID` | Store billing for Pro (upgrade / restore) | Upgrade screen explains billing is not configured; no purchase is simulated |

Example:

```bash
flutter run \
  --dart-define=SUPABASE_URL=https://<project-ref>.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=<anon-key>
```

The Supabase backend pack (schema, Row-Level Security, private storage
buckets, Edge Function stubs for `classify-garment`, `ai-stylist` and
`weather-style`) lives at `~/workspace/swipewardrobe/backend/` — see its
`README.md` for the setup order, or PRODUCTION_SETUP.md for the full
production checklist.

---

## Honesty note: local mode

SwipeWardrobe does not fake functionality. Without external configuration the
app is a complete **local** product — wardrobe, outfit builder, Discover,
planner, history and Style DNA all work on-device — and every feature that
needs a service says exactly what is missing and how to enable it. There are
no fabricated AI results, no invented live weather or trends, no fake
confidence scores, and no simulated successful purchases.

A small sample wardrobe is offered on first run purely so the app can be
explored; it is labelled as sample content and can be cleared in one tap. It
is never presented as the user's real data.

---

## Documentation

| Document | Contents |
| --- | --- |
| [BUILD_INSTRUCTIONS.md](BUILD_INSTRUCTIONS.md) | Prerequisites, run/analyze/test commands, Android & iOS builds, troubleshooting |
| [PRODUCTION_SETUP.md](PRODUCTION_SETUP.md) | Supabase, Auth, Edge Functions, billing, signing, pre-launch checklist |
| [TESTING_REPORT.md](TESTING_REPORT.md) | What was tested, where, and the verified results |
| `~/workspace/swipewardrobe/STITCH_DESIGN.md` | Stitch design tokens and the 107-screen inventory |
| `~/workspace/swipewardrobe/MIGRATION_SPEC.md` | Kotlin → Flutter migration specification |
| `~/workspace/swipewardrobe/backend/README.md` | Backend pack setup |
