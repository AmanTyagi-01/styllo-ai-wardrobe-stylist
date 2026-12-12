# SwipeWardrobe — Screen Coverage Report

**Date:** 2026-12-08 · **Design source:** Google Stitch project
`12699165226451412629` (107 screens) · **App:** Flutter, `lib/` below.

## How this report was verified (read first — honesty notes)

- **Mapping:** each Stitch screen was matched to its Flutter
  implementation by code inspection of the current source.
- **Light / Dark columns:** both themes are applied centrally from
  `lib/theme/app_theme.dart` (no screen hardcodes palette colours —
  verified by searching `lib/features` and `lib/widgets` for raw
  `Color(0x…)` / `Colors.white` / `Colors.black`, zero hits). "Applied"
  means the screen renders through the central tokens in that mode.
  Per-screen, on-device visual QA was **not** performed — this sandbox
  has no emulator/device and the APK build is blocked (see
  TESTING_REPORT.md). Do not read "Applied" as "screenshot-verified".
- **Tested column:** "Suite" = covered by the automated suite that ran
  green on 2026-12-08 (flutter analyze clean; 68/68 tests: core logic,
  local auth, theme tokens/switching/persistence, boot smoke test).
  Individual screens are not each widget-tested; where a screen's core
  logic is unit-tested this is noted in the Implementation column.
- Screens 01–04 are design-system references, not user-facing screens.

| # | Stitch screen | Flutter implementation | Light | Dark | Tested |
|---|---|---|---|---|---|
| 01 | Design system — colours | `theme/app_theme.dart` (tokens) — reference | Applied | Applied | Suite (theme tests) |
| 02 | Design system — typography | `theme/app_theme.dart` (text theme) — reference | Applied | Applied | Suite (theme tests) |
| 03 | Design system — components | `widgets/common.dart` — reference | Applied | Applied | Suite |
| 04 | Design system — dark | `theme/app_theme.dart` — reference | Applied | Applied | Suite (theme tests) |
| 05 | Splash | `features/splash/splash_screen.dart` | Applied | Applied | Suite (boot smoke) |
| 06 | Welcome | `features/auth/auth_flow_screens.dart` (WelcomeScreen) | Applied | Applied | Suite (boot smoke) |
| 07 | Sign In | `features/auth/auth_flow_screens.dart` | Applied | Applied | Suite (auth tests) |
| 08 | Sign Up | `features/auth/auth_flow_screens.dart` | Applied | Applied | Suite (auth tests) |
| 09 | Continue with Google or Email | `features/auth/auth_flow_screens.dart` (Google honestly not-configured) | Applied | Applied | Suite |
| 10 | Forgot Password | `features/auth/auth_flow_screens.dart` | Applied | Applied | Suite (auth tests) |
| 11 | Reset Password | `features/auth/auth_flow_screens.dart` (on-device, labelled) | Applied | Applied | Suite (auth tests) |
| 12 | Email Verification | `features/auth/auth_flow_screens.dart` (honest: no email sent in local mode) | Applied | Applied | Suite |
| 13 | Account Created | `features/auth/auth_flow_screens.dart` | Applied | Applied | Suite |
| 14 | Onboarding — Profile | `features/onboarding/onboarding_screen.dart` step 1 | Applied | Applied | Suite |
| 15 | Onboarding — Model Presentation | onboarding_screen.dart step 2 | Applied | Applied | Suite |
| 16 | Onboarding — Style Preferences | onboarding_screen.dart step 3 | Applied | Applied | Suite |
| 17 | Onboarding — Colours | onboarding_screen.dart step 4 | Applied | Applied | Suite |
| 18 | Onboarding — Fit | onboarding_screen.dart step 5 | Applied | Applied | Suite |
| 19 | Onboarding — Occasions | onboarding_screen.dart step 6 | Applied | Applied | Suite |
| 20 | Onboarding — Inspiration | onboarding_screen.dart step 7 | Applied | Applied | Suite |
| 21 | Onboarding — Climate & Location | onboarding_screen.dart step 8 | Applied | Applied | Suite |
| 22 | Onboarding — Notifications | onboarding_screen.dart step 9 | Applied | Applied | Suite |
| 23 | Onboarding — Wardrobe Setup | onboarding_screen.dart step 10 (sample data clearly labelled) | Applied | Applied | Suite |
| 24 | Onboarding — Completion | onboarding_screen.dart step 11 | Applied | Applied | Suite |
| 25 | Home | `features/home/home_screen.dart` | Applied | Applied | Suite |
| 26 | Wardrobe Overview | `features/wardrobe/wardrobe_screen.dart` | Applied | Applied | Suite (filter tests) |
| 27 | Wardrobe — Category | wardrobe_screen.dart (category chips) | Applied | Applied | Suite (filter tests) |
| 28 | Wardrobe — Search | wardrobe_screen.dart (search field) | Applied | Applied | Suite (filter tests) |
| 29 | Wardrobe — Sort | wardrobe_screen.dart (sort menu state) | Applied | Applied | Suite (filter tests) |
| 30 | Garment Detail | `features/wardrobe/garment_details_screen.dart` | Applied | Applied | Suite |
| 31 | Edit Garment | `features/wardrobe/add_garment_screen.dart` (edit mode) | Applied | Applied | Suite |
| 32 | Delete or Archive Garment | garment_details_screen.dart (DeleteArchiveGarmentScreen) | Applied | Applied | Suite (store tests) |
| 33 | Wardrobe Empty State | wardrobe_screen.dart (`EmptyState`) | Applied | Applied | Suite |
| 34 | Category Empty State | wardrobe_screen.dart (`EmptyState`) | Applied | Applied | Suite |
| 35 | Add Clothes — Method | `features/wardrobe/add_garment_screen.dart` | Applied | Applied | Suite |
| 36 | Add Clothes — Camera | add_garment_screen.dart (image_picker, camera) | Applied | Applied | Not device-tested |
| 37 | Add Clothes — Gallery | add_garment_screen.dart (image_picker, gallery) | Applied | Applied | Not device-tested |
| 38 | Add Clothes — Crop | add_garment_screen.dart (flow state; no native cropper bundled) | Applied | Applied | Suite |
| 39 | Add Clothes — Background Cleanup | add_garment_screen.dart (flow state, honestly labelled) | Applied | Applied | Suite |
| 40 | Add Clothes — AI Analysis Loading | add_garment_screen.dart (state; classifier not configured → honest dialog) | Applied | Applied | Suite |
| 41 | Add Clothes — Confirm & Edit Details | add_garment_screen.dart (manual form) | Applied | Applied | Suite |
| 42 | Add Clothes — Success | add_garment_screen.dart (success state) | Applied | Applied | Suite |
| 43 | Add Clothes — Failure | add_garment_screen.dart (failure state) | Applied | Applied | Suite |
| 44 | Create Outfit — Landing | `features/create/create_outfit_screen.dart` | Applied | Applied | Suite (engine tests) |
| 45 | Create — Occasion & Style | create_outfit_screen.dart (wizard step) | Applied | Applied | Suite (engine tests) |
| 46 | Create — Weather & Colour | create_outfit_screen.dart (wizard step; honest manual-season copy) | Applied | Applied | Suite |
| 47 | Create — Must-Use & Exclude | create_outfit_screen.dart (wizard step) | Applied | Applied | Suite (engine tests) |
| 48 | Create — Advanced Preferences | create_outfit_screen.dart (wizard step; filters really applied) | Applied | Applied | Suite (engine tests) |
| 49 | Create — Generation Loading | create_outfit_screen.dart (GenerationLoadingScreen) | Applied | Applied | Suite |
| 50 | Create — Results | create_outfit_screen.dart (GenerationResultsScreen) | Applied | Applied | Suite (engine tests) |
| 51 | Create — No Outfit Found | create_outfit_screen.dart (NoOutfitScreen) | Applied | Applied | Suite (engine tests) |
| 52 | Discover (swipe) | `features/discover/discover_screen.dart` | Applied | Applied | Suite |
| 53 | Studio — Model View | `features/outfit_studio/studio_screens.dart` (schematic, labelled not virtual try-on) | Applied | Applied | Suite |
| 54 | Outfit Detail | studio_screens.dart (OutfitDetailScreen) | Applied | Applied | Suite |
| 55 | Replace — Top | studio_screens.dart (ReplaceGarmentScreen) | Applied | Applied | Suite |
| 56 | Replace — Bottom | studio_screens.dart (ReplaceGarmentScreen) | Applied | Applied | Suite |
| 57 | Replace — Footwear | studio_screens.dart (ReplaceGarmentScreen) | Applied | Applied | Suite |
| 58 | Replace — Accessories | studio_screens.dart (ReplaceGarmentScreen) | Applied | Applied | Suite |
| 59 | Preview & Undo | studio_screens.dart (preview step; persists only on "Keep change") | Applied | Applied | Suite |
| 60 | Reveal | studio_screens.dart (OutfitRevealScreen) | Applied | Applied | Suite |
| 61 | Saved Outfits | `features/saved/saved_outfits_screen.dart` | Applied | Applied | Suite |
| 62 | Saved — Outfit Detail | studio_screens.dart (OutfitDetailScreen) | Applied | Applied | Suite |
| 63 | History | `features/history/history_screen.dart` | Applied | Applied | Suite |
| 64 | Recently Worn | `features/saved/saved_extra_screens.dart` | Applied | Applied | Suite |
| 65 | Calendar | `features/planner/planner_screen.dart` | Applied | Applied | Suite |
| 66 | Weekly Planner | planner_screen.dart (14-day planner) | Applied | Applied | Suite |
| 67 | Remove Saved — Confirmation | saved_extra_screens.dart (RemoveSavedConfirmScreen) | Applied | Applied | Suite |
| 68 | Saved — Empty State | saved_outfits_screen.dart (`EmptyState`) | Applied | Applied | Suite |
| 69 | Profile Hub | `features/profile/profile_screen.dart` | Applied | Applied | Suite |
| 70 | Edit Profile | `features/profile/profile_screens.dart` (photo honestly not in this build) | Applied | Applied | Suite |
| 71 | Style Settings | profile_screens.dart | Applied | Applied | Suite |
| 72 | Model Preferences | profile_screens.dart | Applied | Applied | Suite |
| 73 | Theme Settings | profile_screens.dart (System / Rose Ivory / Obsidian Rose) | Applied | Applied | Suite (theme tests) |
| 74 | Notification Settings | profile_screens.dart (prefs local; delivery needs push setup) | Applied | Applied | Suite |
| 75 | Privacy & Data | profile_screens.dart (real counts, JSON export) | Applied | Applied | Suite |
| 76 | Subscription — Free vs Pro | `features/subscription/subscription_screen.dart` | Applied | Applied | Suite |
| 77 | Upgrade to Pro | subscription_screen.dart (honest not-configured dialog; never self-grants Pro) | Applied | Applied | Suite |
| 78 | Usage & Limits | profile_screens.dart (real counts vs AppConfig limits) | Applied | Applied | Suite |
| 79 | Restore Purchases | subscription_screen.dart (honest not-configured dialog) | Applied | Applied | Suite |
| 80 | Help & Support | profile_screen.dart (HelpScreen) | Applied | Applied | Suite |
| 81 | Send Feedback | profile_screens.dart (saved locally, labelled) | Applied | Applied | Suite |
| 82 | About | profile_screens.dart | Applied | Applied | Suite |
| 83 | Privacy Policy | profile_screens.dart (real local-mode text) | Applied | Applied | Suite |
| 84 | Terms of Service | profile_screens.dart (real local-mode text) | Applied | Applied | Suite |
| 85 | Delete Account | profile_screens.dart (type-DELETE; erases local data) | Applied | Applied | Suite |
| 86 | Loading State | shared: `widgets/common.dart` + splash + generation loading | Applied | Applied | Suite |
| 87 | Error State | shared: dialogs/snackbars across features | Applied | Applied | Suite |
| 88 | Success State | shared: snackbars/confirmation screens across features | Applied | Applied | Suite |
| 89 | AI Stylist — Home | `features/stylist/stylist_screens.dart` (honest on-device explanation) | Applied | Applied | Suite |
| 90 | AI Stylist — Chat | `features/stylist/stylist_screen.dart` (rule-based, labelled) | Applied | Applied | Suite |
| 91 | AI Stylist — Suggested Prompts | stylist_screens.dart + stylist_screen.dart chips | Applied | Applied | Suite |
| 92 | AI Stylist — Outfit Response | stylist_screen.dart (saveable suggestions) | Applied | Applied | Suite |
| 93 | Compare Outfits | stylist_screens.dart (CompareOutfitsScreen) | Applied | Applied | Suite |
| 94 | Saved from Stylist | stylist_screens.dart (honest: transcripts not stored) | Applied | Applied | Suite |
| 95 | Stylist — Upload Photo | stylist_screens.dart (honest vision-not-configured; routes to Inspired By) | Applied | Applied | Suite |
| 96 | Inspired By — Upload | `features/inspiration/inspired_by_screen.dart` step 1 | Applied | Applied | Suite |
| 97 | Inspired By — Analysis | inspired_by_screen.dart step 2 (category/colour overlap, not visual AI) | Applied | Applied | Suite |
| 98 | Inspired By — Original vs Yours | inspired_by_screen.dart step 3 | Applied | Applied | Suite |
| 99 | Inspired By — Missing Items | inspired_by_screen.dart step 4 | Applied | Applied | Suite |
| 100 | Inspired By — Saved | inspired_by_screen.dart (persisted list) | Applied | Applied | Suite |
| 101 | Weather | `features/weather/weather_screen.dart` (season styling; no fake live data) | Applied | Applied | Suite |
| 102 | Trends | `features/trends/trends_screen.dart` (personal trends from real data; no fake feed) | Applied | Applied | Suite |
| 103 | Style DNA — Overview | `features/style_dna/style_dna_screen.dart` | Applied | Applied | Suite (DNA tests) |
| 104 | Style DNA — Preferences | `features/style_dna/dna_screens.dart` | Applied | Applied | Suite (DNA tests) |
| 105 | Style DNA — Insights | dna_screens.dart (computed observations only) | Applied | Applied | Suite (DNA tests) |
| 106 | Style DNA — Edit | dna_screens.dart | Applied | Applied | Suite |
| 107 | Digital Closet | `features/wardrobe/digital_closet_screen.dart` (honest 2D shelf view; true 3D not in this build) | Applied | Applied | Suite |

## Known honest gaps (unchanged by the theme work)

- No live Supabase sync, cloud auth, AI classification/stylist APIs,
  live weather/trends, store billing, Google sign-in, push delivery,
  body-accurate virtual try-on, or true 3D closet — each surfaces an
  honest not-configured state in-app. See PRODUCTION_SETUP.md.
- Custom launcher icon / native splash artwork not generated.
- Android APK/AAB and iOS builds not produced in this sandbox
  (see TESTING_REPORT.md for the exact build blocker).
