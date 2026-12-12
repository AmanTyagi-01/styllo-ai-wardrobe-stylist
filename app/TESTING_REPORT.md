# SwipeWardrobe — Testing Report

Verified test results for the SwipeWardrobe Flutter app. Only results that
were actually run are claimed here; anything not run is marked as such.

---

## Environment

| Item | Value |
| --- | --- |
| Date of run | 2026-12-08 |
| Machine | Linux VM (this development environment) |
| Flutter | 3.24.5 (stable) |
| Dart | 3.5.4 |
| App | SwipeWardrobe, `com.swipewardrobe.swipewardrobe`, Material 3 |

> The Flutter tool prints a "running as root" warning in this VM. It is
> harmless and does not affect results.

---

## Commands run and results

| Command | Result |
| --- | --- |
| `flutter pub get` | ✅ Succeeded — all dependencies resolved |
| `flutter analyze` | ✅ **"No issues found!"** — zero errors, warnings or lints across `lib/` and `test/` |
| `flutter test` | ✅ **All 52 tests passed** (51 unit tests + 1 widget test) |

**Re-verified 2026-12-08** after adding the remaining Stitch screens
(multi-step onboarding 14–24, full auth flow 06–13 with a real local
account, Create wizard 44–51, Studio screens 53–60, Saved detail/recently
worn/remove-confirmation 62/64/67, profile-section screens 70–85, Stylist
home/compare/saved/upload 89/93–95, Inspired By flow 96–100, Style DNA
split 103–106, Digital Closet 107) and the `crypto` dependency:
`flutter pub get` ✅, `flutter analyze` ✅ "No issues found!",
`flutter test` ✅ **52/52 passed**.

**Re-verified again 2026-12-08** after the Obsidian Rose brand work —
genuine dual themes (Dark "Obsidian Rose" with the exact user-specified
palette; Light "Rose Ivory" counterpart), dark-theme typography
(Playfair Display + Plus Jakarta Sans bundled), and 16 new tests
(theme tokens/switching/persistence + local-auth regressions):
`flutter pub get` ✅, `flutter analyze` ✅ "No issues found!",
`flutter test` ✅ **68/68 passed**.

Static analysis initially surfaced two real defects, both fixed and
re-verified before the final clean run:

1. A duplicated key in a constant map in the colour-compatibility rules
   (`equal_keys_in_const_map`).
2. A syntax error (stray closing brace) in the wardrobe-filter file
   (`expected_executable`).

Four remaining `prefer_const_constructors` info lints were cleared with
`dart fix --apply`; the final `flutter analyze` reports no issues at all.

---

## Test files

| File | Tests | Covers |
| --- | ---: | --- |
| `test/color_compatibility_test.dart` | 8 | Colour rules: neutrals pair with anything, warm-neutral combinations, complementary pairs, known clash pairs (e.g. red/pink, black/navy), monochrome pairing, same-family harmony, shade-modifier stripping ("dark blue" → blue), and unknown colours returning an honest "cannot judge" result rather than a fabricated verdict |
| `test/recommendation_engine_test.dart` | 11 | Outfits are built only when the required categories exist in the wardrobe; nothing is produced when a category is missing; excluded garments never appear; must-include garments are honoured (and an unsatisfiable must-include yields no suggestions); recently shown combinations are avoided; a dress correctly skips the bottom layer; clashing core colours produce no outfit; occasion filtering; archived garments are never used; output is deterministic; **rationales contain no percentage scores** |
| `test/wardrobe_filter_test.dart` | 10 | Search query across name/brand/tags, category filter, colour filter (including secondary colours), season filter (untagged garments kept), archived garments excluded by default and included on request, favourites-only, sorting (newest, most worn, name A–Z), and that filtering never mutates the input list |
| `test/models_json_test.dart` | 8 | JSON round-trips for Garment, Outfit and UserPreferences (including through `dart:convert`), unknown category values falling back to `other`, nullable fields clearable via `copyWith`, and invalid theme values falling back to `system` |
| `test/local_store_test.dart` | 8 | Local-store and repository round-trips through a fresh repository instance, replace-by-id saves, empty-store defaults, preferences round-trip, swipe-log append order, outfit deletion, and **deleting a garment removes its ID from every stored outfit** (regression test for a dangling-reference bug in the original Kotlin app) |
| `test/style_dna_test.dart` | 6 | Category shares are real fractions summing to ~1, top colours ordered by actual frequency (with case/whitespace normalisation), wardrobe utilisation and most-worn derived from real wear counts, favourite styles counted only from liked/saved outfits, empty-input behaviour (zeros and empty lists), and summary text built from the computed figures |
| `test/widget_test.dart` | 1 | Widget smoke test: the full app boots with an in-memory store and lands on the onboarding screen for a new user, with no exceptions |
| `test/theme_test.dart` | 10 | Exact dark tokens (all eight user-specified hex values, elevated surface, nav bar), exact light tokens (Rose Ivory palette), light ≠ dark while sharing brand primary, per-theme typography (Playfair/Jakarta vs Garamond/Manrope), theme persistence through the repository, invalid-theme fallback, boot with stored dark theme, immediate re-theme on preference change |
| `test/auth_local_test.dart` | 6 | Local account: sign-up + session, password stored only as 64-char salted SHA-256 (never plaintext), invalid email/short password rejected, sign-in password verification + sign-out keeps account, on-device reset only for the matching email, guest mode |

**Total: 68 tests, 68 passed, 0 failed.**

---

## What is NOT covered / not yet verified

| Item | Status |
| --- | --- |
| Android debug APK | ⏳ **PENDING.** Attempted repeatedly, most recently 2026-12-08. Verified working: pre-seeded Gradle 8.3 distribution, daemon loopback communication (fixed with `-Djava.net.preferIPv4Stack=true`), and a plain-Java HTTPS fetch of the exact Android Gradle Plugin POM through the local proxy returning HTTP 200. Still blocked: Gradle's own dependency resolution of `com.android.application:8.1.0` fails instantly with **zero HTTP traffic**, even with `--refresh-dependencies`, explicit proxy system properties, and the module cache moved aside — Gradle's transport never reaches the network in this sandbox. The same project builds with `flutter build apk --debug` on a normal machine — see [BUILD_INSTRUCTIONS.md](BUILD_INSTRUCTIONS.md). No APK/AAB is claimed to exist. |
| Android release build / signing | Not run. Requires the release keystore — see [PRODUCTION_SETUP.md](PRODUCTION_SETUP.md). |
| iOS build | ⛔ **Not possible in this environment.** iOS builds require macOS with Xcode; this environment is Linux. The iOS project is prepared and configured (bundle ID, permission descriptions, icons, launch screen) but has not been compiled. Validate on a Mac before release. |
| Integration tests on real devices | Not run. Camera/gallery permission flows, swipe gestures and planner flows should be exercised on a real Android device and iPhone before release. |
| Cloud features (Supabase Auth/DB/storage, AI classifier, AI stylist endpoint, live weather, billing) | Not tested against live services — no production credentials exist yet. Behaviour **without** configuration is covered by design review: the app runs in local mode and each gated feature shows a clear setup message. The Edge Function stubs are written to return `401` without a JWT and `501 not_configured` without a provider key; these responses should be smoke-tested after deployment (checklist in PRODUCTION_SETUP.md §8). |
| Golden/screenshot tests | Not present. Visual verification was against the Stitch design inventory (`~/workspace/swipewardrobe/STITCH_DESIGN.md`). |

---

## Summary

- `flutter analyze`: **no issues**.
- `flutter test`: **68/68 passed**.
- Core business logic (colour compatibility, recommendation engine, wardrobe
  filtering, persistence, Style DNA) is unit-tested; the app boot path is
  widget-tested.
- Outstanding verification is platform packaging (Android APK once JDK/Android
  SDK are in place; iOS on macOS/Xcode) and live-service smoke tests after
  production configuration — both tracked in BUILD_INSTRUCTIONS.md and
  PRODUCTION_SETUP.md.
