# SwipeWardrobe — Build Instructions

How to build, run and verify SwipeWardrobe from a clean checkout.

| | |
| --- | --- |
| Application ID / bundle ID | `com.swipewardrobe.swipewardrobe` |
| Flutter | 3.24.5 (stable) |
| Dart | 3.5.4 |
| UI | Material 3 |

---

## 1. Prerequisites

| Tool | Version / notes |
| --- | --- |
| Flutter SDK | **3.24.5** — the version this project was verified with. Other versions may work but are not verified. |
| JDK | **17** — required by the Android Gradle toolchain. |
| Android SDK | Command-line tools + platform + build-tools; needed for Android builds and for `flutter doctor` to pass Android checks. |
| Android Studio | Optional; convenient for SDK management and emulators. |
| Xcode | **macOS only** — required to build, sign and submit the iOS app. iOS cannot be built on Linux or Windows. |
| Git | Any recent version. |

After installing, run:

```bash
flutter doctor -v
```

and resolve anything it flags for the platforms you intend to build.

---

## 2. Get the code and dependencies

```bash
cd ~/workspace/swipewardrobe/app
flutter pub get
```

Dependencies are intentionally small and stable: `shared_preferences`
(on-device persistence), `image_picker` (camera/gallery), `cupertino_icons`,
plus `flutter_test` / `test` for tests. No API keys or secrets are required to
build.

---

## 3. Verify before you run

These are the exact commands used for the verified results in
[TESTING_REPORT.md](TESTING_REPORT.md):

```bash
flutter pub get     # resolve dependencies
flutter analyze     # expected: "No issues found!"
flutter test        # expected: all tests passed (52 tests)
```

Do not ship a build for which `flutter analyze` or `flutter test` fail.

---

## 4. Run the app

### Local mode (no configuration)

```bash
flutter run
```

The app runs fully on-device: wardrobe, outfit builder, Discover, planner,
history and Style DNA all work. Features that need a cloud service show a
clear setup message instead of failing silently.

### With production configuration

Pass public configuration at build/run time with `--dart-define`. Never put
private provider keys in the app — they belong in Supabase Edge Function
secrets (see [PRODUCTION_SETUP.md](PRODUCTION_SETUP.md)).

```bash
flutter run \
  --dart-define=SUPABASE_URL=https://<project-ref>.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=<anon-key> \
  --dart-define=AI_CLASSIFIER_ENDPOINT=https://<project-ref>.supabase.co/functions/v1/classify-garment \
  --dart-define=AI_STYLIST_ENDPOINT=https://<project-ref>.supabase.co/functions/v1/ai-stylist \
  --dart-define=WEATHER_API_KEY=<public-weather-key-if-your-provider-allows> \
  --dart-define=PRO_PRODUCT_ID=<store-product-id>
```

| Define | Purpose |
| --- | --- |
| `SUPABASE_URL`, `SUPABASE_ANON_KEY` | Supabase Auth, database, storage, Google sign-in |
| `AI_CLASSIFIER_ENDPOINT` | Secure backend endpoint for AI garment recognition |
| `AI_STYLIST_ENDPOINT` | Secure backend endpoint for the AI stylist |
| `WEATHER_API_KEY` | Live weather provider |
| `PRO_PRODUCT_ID` | Store product used for the Pro subscription |

---

## 5. Android builds

### Debug APK

```bash
flutter build apk --debug
# output: build/app/outputs/flutter-apk/app-debug.apk
```

### Release APK / Play Store bundle

Release signing must be configured first (keystore + `key.properties`) — see
*Signing* in [PRODUCTION_SETUP.md](PRODUCTION_SETUP.md). **Do not distribute a
release build signed with the debug key.**

```bash
flutter build apk --release
# output: build/app/outputs/flutter-apk/app-release.apk

flutter build appbundle --release
# output: build/app/outputs/bundle/release/app-release.aab  (Play Store upload)
```

Add the `--dart-define=...` values from §4 to release commands for a
production-configured build.

### Current build status

The Android project is complete (application ID, permissions for
camera/photos/network, icon and splash configuration, release build
configuration). In the original Linux development sandbox the toolchain
(JDK 17, Android SDK, Gradle) was installed; repeated build attempts
(2026-12-08) fixed the wrapper-download and daemon-loopback
interceptions, and a plain-Java fetch of the Android Gradle Plugin POM
through the sandbox proxy returned HTTP 200 — but Gradle's own plugin
resolution still fails instantly with no network traffic, so no APK/AAB
was produced there. On a normal machine with the prerequisites in §1,
the commands above build the APK/AAB. See [TESTING_REPORT.md](TESTING_REPORT.md)
for the verified test status.

---

## 6. iOS builds (macOS only)

iOS builds require a Mac with Xcode. The iOS project in `ios/` is prepared
and configured (bundle ID `com.swipewardrobe.swipewardrobe`, camera and
photo-library usage descriptions, launch screen, app icons), but it has
**not** been compiled in the Linux development environment — that is not
possible without macOS/Xcode.

On a Mac:

```bash
flutter pub get
cd ios && pod install && cd ..
flutter build ios --release        # or open ios/Runner.xcworkspace in Xcode
```

Signing (development team, provisioning profiles, certificates) is handled in
Xcode / App Store Connect — see [PRODUCTION_SETUP.md](PRODUCTION_SETUP.md).
Archive and upload via Xcode Organizer or:

```bash
flutter build ipa --release        # produces an .ipa for App Store Connect
```

---

## 7. Troubleshooting

| Symptom | Fix |
| --- | --- |
| `flutter: command not found` | Add the Flutter SDK `bin/` directory to your `PATH`. |
| "Woah! You appear to be trying to run flutter as root." | **Harmless warning** when running as root (e.g. in a VM/container). The tool still works. |
| Download/extract of the Flutter SDK fails or the archive is truncated | Check free space on `/tmp`. On this development VM `/tmp` is small (512 MB) and a ~660 MB SDK archive does not fit — download and extract the SDK to a directory on the main disk instead (e.g. `~/sdks/flutter`). |
| Android build fails with Java/Gradle errors | Confirm JDK **17** is the active `java` (`java -version`) and that `flutter doctor` finds the Android SDK; accept licences with `flutter doctor --android-licenses`. |
| iOS build attempted on Linux/Windows | Not supported by Apple tooling. Use a Mac with Xcode (§6). |
| App shows "not configured" messages for sign-in / AI / weather / Pro | Expected in local mode. Supply the `--dart-define` values (§4) after completing [PRODUCTION_SETUP.md](PRODUCTION_SETUP.md). |
| Camera or gallery does nothing | Check the app has been granted camera/photo permissions; on iOS also confirm the usage-description strings are present in `ios/Runner/Info.plist`. |
| Stale build artefacts after changing configuration | Run `flutter clean && flutter pub get` and rebuild. |
