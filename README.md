# Styllo AI — Your Personal Digital Wardrobe

**Don't Search Your Wardrobe. Swipe Your Style.**

Styllo AI is a Flutter-based digital wardrobe and personal outfit-styling application for Android and iOS. It helps users digitise the clothes they already own, discover outfit combinations, organise their wardrobe, save favourite looks, plan outfits, and understand their personal style.

Instead of recommending random clothes, Styllo AI focuses on building outfits from the user's actual wardrobe using garment categories, occasions, seasons, colour compatibility, and personal preferences.

The application is designed around a local-first experience, with optional cloud and external-service integrations intended for future or configured deployments.

---

## Project Overview

| Detail | Information |
|---|---|
| Product name | Styllo AI |
| Flutter project/package | SwipeWardrobe |
| Application ID | `com.swipewardrobe.swipewardrobe` |
| Framework | Flutter |
| Programming language | Dart |
| UI framework | Material Design |
| Dart SDK constraint | `^3.5.4` |
| Platforms | Android; iOS support depends on platform configuration |
| Local persistence | Shared Preferences |
| Architecture | Feature-based, layered architecture |
| Repository | [GitHub – Styllo AI](https://github.com/AmanTyagi-01/styllo-ai-wardrobe-stylist) |

## Features

The application contains a collection of wardrobe management, outfit discovery, styling, and personalisation features.

### 1. Onboarding

- Welcome and introduction screens.
- User profile setup.
- Style preference selection.
- Favourite colour and outfit preferences.
- Occasion and inspiration preferences.
- Wardrobe setup and completion flow.

### 2. Authentication and Profile

- Local sign-up and sign-in flows.
- Guest mode.
- Local session management.
- Profile and preference management.
- Sign-out functionality.

**Important:** The currently inspected account implementation is device-local. It stores a password hash, but it is not a production-grade salted password-storage or cloud authentication system. Cloud authentication requires a separately implemented and configured service.

### 3. Home Dashboard

- Personal wardrobe overview.
- Outfit suggestions.
- Quick access to important features.
- Daily outfit discovery.
- Wardrobe-related information.

### 4. Digital Wardrobe

Organise clothes in one digital space.

- Add clothing items.
- View wardrobe collections.
- Browse clothing categories.
- Search and filter garments.
- View garment details.
- Edit clothing information.
- Delete or archive garments.
- Track active and archived clothing items.

### 5. Add Clothes

- Select garment images from the gallery.
- Capture images using the camera where supported.
- Enter garment information manually.
- Select clothing categories.
- Add colour and other garment details.

AI-based garment recognition requires a configured classifier service. Manual garment entry is available without that service.

### 6. Create Outfit

Generate outfit combinations using clothes already present in the wardrobe.

- Select an occasion.
- Choose style preferences.
- Apply season preferences.
- Select garments that must be included.
- Exclude unwanted garments.
- Apply colour compatibility rules.
- View outfit suggestions.
- Handle situations where no suitable combination is found.

### 7. Discover

Discover outfit combinations through an interactive swipe experience.

- Swipe right to like an outfit.
- Swipe left to skip an outfit.
- Save favourite combinations.
- Review outfit suggestions.
- Track swipe interactions.

### 8. Outfit Studio

Customise outfit combinations.

- View selected outfit pieces.
- Replace individual garments.
- Modify outfit combinations.
- Add or remove clothing items.
- View actual garment photos.
- Save modified outfits.

The current implementation uses actual garment images. It does not provide a fully functional virtual try-on or realistic 3D clothing simulation.

### 9. Saved Outfits

- Save favourite outfit combinations.
- Browse saved outfits.
- View outfit details.
- Search saved combinations.
- Remove outfits from the saved collection.

### 10. Outfit History

- View previously created outfits.
- Track outfits marked as worn.
- Review outfit history.
- Identify frequently worn garments.

### 11. Outfit Planner

- Plan future outfit combinations.
- Organise outfit choices.
- View calendar-based planning screens.
- Track planned and worn outfits.

### 12. Personal Stylist

An in-app styling assistant that provides occasion-aware outfit responses.

- Suggested prompts.
- Occasion-based styling responses.
- Outfit-related guidance.
- Local styling logic.

The inspected implementation includes an on-device, rule-based response system. A live cloud AI stylist requires a configured and working AI endpoint.

### 13. Inspired By

Use a reference image as inspiration for an outfit.

- Select an inspiration image.
- Choose preferred colours or categories.
- Explore matching wardrobe combinations.
- Identify clothing items that may be missing.
- Save suitable outfit combinations.

### 14. Weather Styling

- Season-based styling suggestions.
- Weather-related styling screens.
- Location and season preferences.

Live weather information requires a configured weather service. The application should not present invented temperatures as live weather data.

### 15. Trends

- Personal styling and trend-related screens.
- Wardrobe-based style information.
- Trend discovery interface.

Live external trend feeds require a configured data source.

### 16. Style DNA

Understand your wardrobe through statistics calculated from actual wardrobe data.

- Clothing category distribution.
- Most common wardrobe colours.
- Most-worn garments.
- Wardrobe utilisation.
- Outfit and clothing patterns.

Style DNA statistics are calculated from the user's stored garments and outfits rather than invented analytics.

### 17. Profile and Settings

- Edit profile information.
- Manage style preferences.
- Change application theme.
- Configure notification preferences.
- Access privacy and data screens.
- View help and support information.
- Access application information.

### 18. Subscription

- Free and Pro plan screens.
- Subscription information.
- Upgrade and restore-purchase entry points.

Actual purchases require configured store products and billing integration. The interface alone does not mean purchases are active.

---

## Recommendation Engine

One of the central components of Styllo AI is its rule-based outfit recommendation engine.

It generates combinations using garments that already exist in the user's wardrobe.

### How it works

The recommendation engine considers:

1. **Clothing categories:** Builds combinations such as top + bottom + footwear or dress + footwear.
2. **Occasion:** Filters garments according to the selected occasion.
3. **Season:** Considers available season information.
4. **Colour compatibility:** Checks whether clothing colours work together.
5. **Required garments:** Includes pieces that the user specifically wants in an outfit.
6. **Previously shown combinations:** Helps avoid repeating suggestions.
7. **Outfit explanations:** Provides readable reasons for the suggested combination.

### Colour Compatibility

The colour compatibility system uses transparent rules, including:

- Monochromatic combinations.
- Neutral colour combinations.
- Complementary colours.
- Similar colour families.
- Explicitly defined colour clashes.
- Honest handling of unknown colours.

The application explains why a combination is considered compatible or incompatible.

**Note:** The current recommendation and colour compatibility systems are deterministic rule-based systems, not machine-learning models. They do not generate fake AI confidence scores.

---

## Design System — Obsidian Rose

Styllo AI follows an Obsidian Rose visual identity with two theme variations.

Theme settings are managed centrally rather than requiring individual screens to define their own colour palettes.

### Dark Theme — Obsidian Rose

- Obsidian Black: `#09090B`
- Charcoal: `#151416`
- Dark Plum: `#211015`
- Elevated Surface: `#2B1820`
- Deep Burgundy: `#501E2B`
- Rose Gold: `#C58D83`
- Warm Ivory: `#F5EEE9`
- Muted Taupe: `#A99B98`

Typography:
- Playfair Display
- Plus Jakarta Sans

### Light Theme — Rose Ivory

- Warm Ivory: `#F5EEE9`
- Secondary Surface: `#EDE3DD`
- Card Surface: `#FFFAF7`
- Deep Burgundy: `#501E2B`
- Rose Accent: `#A96F67`
- Rose Gold: `#C58D83`
- Primary Text: `#24191B`
- Secondary Text: `#746665`

Typography:
- EB Garamond
- Manrope

---

## Technology Stack

| Component | Technology |
|---|---|
| Mobile development | Flutter |
| Programming language | Dart |
| User interface | Material Design |
| State management | ChangeNotifier |
| Local storage | Shared Preferences |
| Image selection | Image Picker |
| Password hashing utility | Dart Crypto / SHA-256 |
| JSON handling | Dart Convert |
| Unit and widget testing | Flutter Test |
| Code analysis | Flutter Lints |
| Version control | Git and GitHub |

### Main Dependencies

| Package | Purpose |
|---|---|
| `shared_preferences` | On-device preferences and data persistence |
| `image_picker` | Camera and gallery image selection |
| `crypto` | SHA-256 hashing utility |
| `cupertino_icons` | Cupertino icon collection |

---

## Project Architecture

Styllo AI follows a feature-based and layered Flutter architecture.

The application separates user interface screens, business logic, application state, data models, and persistence.

### Project Structure

```text
styllo-ai-wardrobe-stylist/
│
├── app/
│   ├── android/
│   ├── assets/
│   │
│   ├── lib/
│   │   ├── core/
│   │   │   ├── data/
│   │   │   │   ├── local_store.dart
│   │   │   │   └── sample_wardrobe.dart
│   │   │   │
│   │   │   ├── logic/
│   │   │   │   ├── color_compatibility.dart
│   │   │   │   ├── recommendation_engine.dart
│   │   │   │   ├── style_dna.dart
│   │   │   │   └── wardrobe_filter.dart
│   │   │   │
│   │   │   └── models/
│   │   │
│   │   ├── features/
│   │   │   ├── auth/
│   │   │   ├── create/
│   │   │   ├── discover/
│   │   │   ├── history/
│   │   │   ├── home/
│   │   │   ├── inspiration/
│   │   │   ├── onboarding/
│   │   │   ├── outfit_studio/
│   │   │   ├── planner/
│   │   │   ├── profile/
│   │   │   ├── saved/
│   │   │   ├── shell/
│   │   │   ├── splash/
│   │   │   ├── style_dna/
│   │   │   ├── stylist/
│   │   │   ├── subscription/
│   │   │   ├── trends/
│   │   │   ├── wardrobe/
│   │   │   └── weather/
│   │   │
│   │   ├── state/
│   │   │   └── app_state.dart
│   │   │
│   │   ├── theme/
│   │   ├── widgets/
│   │   └── main.dart
│   │
│   ├── test/
│   └── pubspec.yaml
│
├── backend/
├── docs/
├── tools/
│
├── .env.example
├── .gitignore
└── README.md
```

### Application Data Flow

```text
          User Interface
                |
                v
          AppState
       (ChangeNotifier)
                |
                v
      WardrobeRepository
                |
          LocalStore
                |
                v
       Shared Preferences

                |
                v
      Recommendation Engine
                |
                v
       Outfit Suggestions
```

### Key Architecture Decisions

**Single source of truth**

`AppState` manages the application's garments, outfits, preferences, and application state.

**Repository-based persistence**

`WardrobeRepository` manages reading, updating, and saving wardrobe data through a storage abstraction.

**Separation of business logic**

Recommendation, colour compatibility, wardrobe filtering, and Style DNA calculations are maintained separately from the UI.

**Testable storage**

The `LocalStore` abstraction supports device-backed persistence and an in-memory implementation for tests and previews.

**Data consistency**

Deleting a garment also removes its reference from stored outfit combinations, helping prevent invalid garment references.

---

## Data Storage

The application is designed around local-first data management.

The repository stores the following collections:

- Garments.
- Outfits.
- User preferences.
- Swipe records.

Data is serialised into JSON and stored using versioned storage keys.

The current application uses Shared Preferences as its local persistence dependency.

Local data is intended to remain available across normal application restarts. Clearing application data or uninstalling the app may remove locally stored information.

---

## Getting Started

### Prerequisites

Install the following tools:

- Flutter SDK.
- Dart SDK.
- Android Studio.
- Visual Studio Code (optional).
- Android SDK and platform tools.
- Android emulator or physical Android device.

Verify your Flutter installation:

```bash
flutter doctor
```

### 1. Clone the Repository

```bash
git clone https://github.com/AmanTyagi-01/styllo-ai-wardrobe-stylist.git
```

### 2. Open the Project

```bash
cd styllo-ai-wardrobe-stylist/app
```

### 3. Install Dependencies

```bash
flutter pub get
```

### 4. Run Code Analysis

```bash
flutter analyze
```

### 5. Run Tests

```bash
flutter test
```

### 6. Run the Application

```bash
flutter run
```

The application can run in local mode without requiring cloud-service credentials for its local wardrobe and recommendation functionality.

---

## Build Instructions

### Android Debug APK

From the `app` directory:

```bash
flutter build apk --debug
```

Generated APK:

```text
build/app/outputs/flutter-apk/app-debug.apk
```

### Android Release APK

```bash
flutter build apk --release
```

### Android App Bundle

```bash
flutter build appbundle --release
```

### iOS Build

On a Mac with the required Xcode and iOS development configuration:

```bash
flutter build ios --release
```

iOS builds require appropriate signing, provisioning, and platform configuration.

---

## Testing and Code Quality

The project includes automated tests for application logic and UI behaviour.

Run the complete test suite:

```bash
flutter test
```

Run static analysis:

```bash
flutter analyze
```

Build a debug APK to verify Android compilation:

```bash
flutter build apk --debug
```

Previously verified development results:

- Flutter test suite: 68 tests passed.
- Flutter analysis: no errors; informational deprecation notices were reported.
- Android debug APK: build succeeded.

These results describe a previous verified development run and should be rechecked after significant code changes.

---

## Configuration and External Services

Styllo AI is designed to support external services for advanced features.

However, an interface or configuration placeholder does not mean that a service is already connected and operational.

Potential integrations include:

| Service | Intended functionality | Without configuration |
|---|---|---|
| Supabase | Cloud authentication, database and image storage | Local application mode |
| AI classifier | Automatic garment recognition | Manual garment entry |
| AI stylist | Cloud-powered styling responses | Local rule-based stylist |
| Weather API | Live weather information | Season-based styling |
| Billing provider | Pro subscriptions and purchases | Subscription information without real purchases |

Configuration must be completed and verified before these services are advertised as active.

### Security Guidelines

- Do not commit `.env` files containing real secrets.
- Keep private provider keys on the backend.
- Never include service-role keys in a mobile application.
- Use secure authentication and password-storage practices before production deployment.
- Verify backend permissions and database security policies.
- Use platform signing credentials securely.

---

## Local Mode — No Fake Functionality

Styllo AI is designed to provide useful local functionality even when external services are unavailable.

The local-first application includes:

- Wardrobe management.
- Garment organisation.
- Outfit creation.
- Rule-based outfit recommendations.
- Colour compatibility.
- Discover interactions.
- Saved outfits.
- Outfit history.
- Wardrobe analytics.

External features such as cloud authentication, live AI, weather data, trend feeds, and real subscription purchases require their respective integrations.

The application should clearly communicate when an external service is unavailable rather than displaying fabricated results.

A sample wardrobe may be provided for first-run exploration. Sample garments should remain identifiable as sample content and should not be confused with the user's real wardrobe.

---

## Future Development

Potential areas for continued development include:

- Production-ready cloud authentication.
- Secure cloud wardrobe synchronisation.
- AI-powered garment recognition.
- Cloud-based personal stylist.
- Live weather integration.
- Improved outfit personalisation.
- Real subscription and billing integration.
- Advanced wardrobe analytics.
- Enhanced image processing.
- Production release preparation for Android and iOS.

---

## Contributing

Contributions, suggestions, and bug reports are welcome.

To contribute:

1. Fork the repository.
2. Create a new feature branch.
3. Make your changes.
4. Run `flutter analyze`.
5. Run `flutter test`.
6. Submit a pull request.

Please keep changes consistent with the existing architecture and avoid introducing unverified external-service behaviour.

---

## License

A project license has not yet been specified. Add a suitable `LICENSE` file before distributing the project under an open-source license.

---

## Author

**Aman Tyagi**

GitHub: [AmanTyagi-01](https://github.com/AmanTyagi-01)

Project: [Styllo AI — Wardrobe Stylist](https://github.com/AmanTyagi-01/styllo-ai-wardrobe-stylist)

---

**Styllo AI — Don't Search Your Wardrobe. Swipe Your Style.**