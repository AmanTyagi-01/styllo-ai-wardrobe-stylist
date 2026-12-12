# SwipeWardrobe — Kotlin-to-Flutter Migration Specification

**Source inspected:** `~/workspace/swipewardrobe/original_kotlin`  
**Source application:** Styllo — AI Wardrobe & Personal Stylist  
**Target application:** SwipeWardrobe  
**Tagline in source:** “Don't search your wardrobe. Swipe your style.”

This document describes what the supplied Android/Kotlin project actually does, which behaviours should be preserved in Flutter, and which values or claims are demonstrations, constants, or incomplete integrations that must not be presented as real production data.

> **Important interpretation rule:** A label in the Kotlin UI is not proof that the named service exists. In particular, the source contains no working Gemini client, weather provider, image-recognition pipeline, authentication system, billing system, or remote backend, despite several labels and README statements referring to AI or live services.

---

## 1. Executive migration summary

The Kotlin project is a single-activity Jetpack Compose application using:

- One `MainActivity` and a Compose `Scaffold`.
- Five in-memory tabs: **Today, Closet, Create, Stylist, DNA**.
- One `AndroidViewModel`, `StylloViewModel`.
- One repository, `StylloRepository`.
- A local Room database named `styllo_atelier.db` with three entities:
  - `wardrobe_items`
  - `outfits`
  - `user_profiles`
- A deterministic local outfit generator, `StylingRecommendationEngine`.
- Procedural Canvas artwork instead of garment photographs.
- A seeded demonstration wardrobe of **42 items** and five generated outfits.

### Genuinely implemented locally

The following are real local behaviours and should be preserved conceptually in Flutter:

1. Reactive wardrobe, outfit, saved-outfit, worn-history, profile, and wardrobe-count streams.
2. Wardrobe persistence in a local relational database.
3. Wardrobe search and category filtering.
4. Add, favourite, and delete wardrobe items.
5. Outfit generation from wardrobe records, with exclusions and archived items respected at the first filtering step.
6. Swipe/button feedback that records like or dislike.
7. Save/unsave outfits.
8. Mark an outfit worn and increment the wear counts of its component garments.
9. Persist a garment swap in an outfit.
10. Persist a local Pro/Standard flag and tier label.
11. Draggable swipe-card mechanics with rotation and threshold handling.
12. A garment-swap interface for Upperwear, Bottomwear, Footwear, and Accessories.

### Not genuinely implemented

The following are labels, constants, canned responses, unused dependencies, or documentation claims rather than working production features:

1. Gemini or any other external AI service.
2. AI garment recognition.
3. A conversational AI backend.
4. Live or location-derived weather.
5. Learning from swipe history or a real Style DNA model.
6. A measured harmony/confidence score.
7. Anti-repeat logic.
8. Weather-aware recommendation logic.
9. Must-include garment enforcement.
10. Authentication, user accounts, cloud synchronisation, or multi-user isolation.
11. Camera, gallery, upload, image storage, or image display from `imageUrl`.
12. Real subscription purchase, restore, entitlement verification, or billing.
13. A saved-outfits screen, outfit-detail screen, calendar/planner, trends feed, inspiration workflow, notifications, help desk, or account management.
14. Real human-model or garment photography.

---

## 2. Source project and build inventory

### 2.1 Project identity conflicts to resolve during migration

| Item | Source value | Migration note |
|---|---|---|
| Root project | `Styllo` | Target brand is SwipeWardrobe. |
| `metadata.json` name | `Styllo` | Do not copy as the production app name. |
| Android `app_name` | `Styllo` | Replace with SwipeWardrobe. |
| Top-bar brand | `SWIPEWARDROBE` | This already matches the target brand. |
| Gradle namespace | `com.example` | Do not use as the production namespace/application ID. |
| Android `applicationId` | `com.aistudio.styllo.wrdst` | Replace with the approved SwipeWardrobe ID. |
| Database file | `styllo_atelier.db` | A new Flutter database name/version should be chosen deliberately. |
| Demo profile | Aman / `aman@example.com` | Test fixture only; never a default real user. |

### 2.2 Build configuration

Source files:

- `build.gradle.kts`
- `settings.gradle.kts`
- `app/build.gradle.kts`
- `gradle/libs.versions.toml`
- `gradle.properties`
- `gradle/wrapper/gradle-wrapper.properties`

Observed configuration:

| Setting | Value |
|---|---|
| Gradle wrapper | 9.3.1 |
| Android Gradle Plugin | 9.1.1 |
| Kotlin | 2.2.10 |
| Compose BOM | 2024.09.00 |
| Compile SDK | 36, with DSL expressing minor API level 1 |
| Target SDK | 36 |
| Minimum SDK | 24 |
| Java source/target compatibility | 11 |
| Version code / name | `1` / `1.0` |
| Room | 2.7.0 |
| Lifecycle/ViewModel Compose | 2.8.7 |
| Navigation Compose dependency | 2.8.9, although the app uses manual tab state rather than a NavHost |
| Coil Compose dependency | 2.7.0, unused by production Kotlin code |
| Retrofit / Moshi / OkHttp dependencies | Present, unused by production Kotlin code |
| Firebase BOM | 34.17.0 |
| Firebase AI and App Check dependencies | Present, unused by production Kotlin code |
| Firebase Auth/Firestore dependencies | Commented out |
| Google Services plugin | Declared `apply false` at root and commented out in the app module |
| Secrets Gradle Plugin | 2.0.1; configured for `.env` / `.env.example` |
| Unit-test resources | Android resources included |

Build/security observations:

1. Release signing expects `KEYSTORE_PATH`, `STORE_PASSWORD`, and `KEY_PASSWORD`, or defaults to `my-upload-key.jks` in the project root. No keystore is included.
2. A `debugConfig` signing block points at `debug.keystore`, but the `debug` build type does not explicitly assign that signing config.
3. Release minification is disabled (`isMinifyEnabled = false`), even though a generic `proguard-rules.pro` is supplied.
4. No `google-services.json` is present.
5. No CI configuration is present.
6. The manifest allows backup and references essentially empty/sample backup and data-extraction rules. This should not be copied into a production privacy configuration without review.

### 2.3 Android manifest

`app/src/main/AndroidManifest.xml` declares:

- `INTERNET`
- `ACCESS_NETWORK_STATE`
- One exported launcher activity, `.MainActivity`
- `allowBackup="true"`
- Launcher and round-launcher icons
- RTL support
- `Theme.MyApplication`, a `android:Theme.DeviceDefault.NoActionBar` style

No camera, media, location, notification, billing, or other runtime permission is declared. No production code performs network access.

### 2.4 Test inventory and condition

| Test file | What it tests | Migration assessment |
|---|---|---|
| `ExampleUnitTest.kt` | Asserts `2 + 2 == 4` | Placeholder only; no application logic coverage. |
| `ExampleRobolectricTest.kt` | Expects `R.string.app_name` to equal “My Application” | Inconsistent with `strings.xml`, where the value is “Styllo”; likely stale/failing. |
| `ExampleInstrumentedTest.kt` | Checks the target package name | Minimal template test only. |
| `GreetingScreenshotTest.kt` | Roborazzi screenshot test | Stale: imports `MyApplicationTheme` and calls `Greeting(...)`, neither of which exists in current production source. Do not migrate this test as-is. |
| `app/src/test/screenshots/greeting.png` | Stored screenshot artefact | Not a reliable design or runtime asset. |

There are no tests for the recommendation engine, repository, DAOs, filtering, swipe behaviour, garment swapping, or wear-count updates. Flutter tests must be newly written rather than ported from these template tests.

---

## 3. Application shell and navigation

Primary files:

- `app/src/main/java/com/example/MainActivity.kt`
- `app/src/main/java/com/example/ui/components/StylloNavBars.kt`
- `app/src/main/java/com/example/ui/StylloViewModel.kt`

### 3.1 Root activity

`MainActivity`:

1. Enables edge-to-edge display.
2. Installs `StylloTheme`.
3. Renders `StylloApp`.
4. Uses the default `viewModel()` provider for `StylloViewModel`.

`StylloApp`:

- Uses a Material 3 `Scaffold`.
- Sets the scaffold container colour to `StylloBackground`.
- Sets scaffold window insets to zero on all sides.
- Places `StylloTopBar` at the top and `StylloBottomBar` at the bottom.
- Switches screens using `Crossfade` keyed by `currentTab`.
- Has no navigation back stack, route arguments, deep links, or per-tab saved navigation state.

### 3.2 Top app bar

`StylloTopBar` contains:

| Element | Behaviour / data |
|---|---|
| Circular surface with Checkroom icon | Static brand mark. |
| `SWIPEWARDROBE` text | Serif, bold, letter-spaced. |
| `subtitle` parameter, default `Curated` | Accepted but **not rendered or otherwise used**. |
| VIP badge | Displays `userProfile.vipTier`, or `VIP Studio` if the profile has not loaded/exists. |
| AutoAwesome icon in VIP badge | Decorative. |
| Circular avatar with letter `A` | Hardcoded initial; clicking selects the DNA tab. Test tag: `profile_avatar_button`. |

There is no separate profile route. The avatar is a shortcut to the combined Stylist/DNA screen.

### 3.3 Bottom navigation

Tabs are defined by `AppTab` in this order:

| Enum | Label | Icon | Screen |
|---|---|---|---|
| `TODAY` | Today | Checkroom | `TodayScreen` |
| `CLOSET` | Closet | GridView | `ClosetScreen` |
| `CREATE` | Create | AutoAwesome | `CreateOutfitScreen` |
| `STYLIST` | Stylist | Forum | `SwipeDeckScreen` |
| `DNA` | DNA | Person | `StylistDnaScreen` |

Behaviour:

- Labels are rendered uppercase.
- The selected icon and label use the champagne primary colour.
- A 3 dp active dot appears below the selected label.
- Create receives a translucent circular background behind its icon, including when it is not selected.
- Every tab is a simple state replacement; there is no stack to pop.
- Test tag pattern: `nav_<lowercase enum name>`.

### 3.4 Global feedback toast

The ViewModel owns a nullable `toastMessage`, but only `TodayScreen` renders it.

Consequences:

- Actions initiated from Closet, Create, Stylist, or DNA can set a toast that is not visible until the user returns to Today.
- The Today banner displays a check icon, one line of ellipsised text, and a close button.
- The close button calls `clearToast()`.
- There is no automatic timeout in the inspected code.

Flutter should use a proper app-level snackbar/toast mechanism rather than reproducing this screen-local limitation.

---

## 4. ViewModel state and every user action

Primary file: `app/src/main/java/com/example/ui/StylloViewModel.kt`

`StylloViewModel` is an `AndroidViewModel`; it constructs `StylloRepository(application)` directly. Repository streams are converted with `stateIn(viewModelScope, SharingStarted.Lazily, initialValue)`.

### 4.1 State inventory

| State | Type / source | Initial value | Persistence |
|---|---|---|---|
| `allWardrobeItems` | Repository/Room flow | Empty list | Room, unarchived items only |
| `allOutfits` | Repository/Room flow | Empty list | Room |
| `savedOutfits` | Repository/Room flow | Empty list | Room query; exposed but not consumed by a screen |
| `wornHistory` | Repository/Room flow | Empty list | Room |
| `userProfile` | Repository/Room flow | `null` | Room |
| `wardrobeCount` | Repository/Room flow | **42** | Room count after flow starts; the initial 42 is hardcoded |
| `currentTab` | `MutableStateFlow<AppTab>` | `TODAY` | Memory only |
| `toastMessage` | `MutableStateFlow<String?>` | `null` | Memory only |
| `homeOccasion` | `MutableStateFlow<String>` | `Casual` | Memory only |
| `currentDeckIndex` | `MutableStateFlow<Int>` | `0` | Memory only |
| `searchQuery` | `MutableStateFlow<String>` | Empty | Memory only |
| `selectedCategory` | `MutableStateFlow<String>` | `All` | Memory only |
| `filteredWardrobeItems` | Derived combined flow | Empty list | Derived from Room list + query + category |
| `createOccasion` | `MutableStateFlow<String>` | `Casual` | Memory only |
| `selectedVibes` | `MutableStateFlow<Set<String>>` | `{Streetwear, Clean Minimal}` | Memory only |
| `weatherSync` | `MutableStateFlow<Boolean>` | `true` | Memory only |
| `antiRepeat` | `MutableStateFlow<Boolean>` | `true` | Memory only |
| `mustIncludeLock` | `MutableStateFlow<String?>` | `Heavy Black Hoodie` | Memory only; **not passed into generation criteria** |
| `isGenerating` | `MutableStateFlow<Boolean>` | `false` | Memory only |
| `swapSheetCategory` | `MutableStateFlow<String?>` | `null` | Memory only |
| `showAddItemDialog` | `MutableStateFlow<Boolean>` | `false` | Memory only |

Screen-local state not held by the ViewModel:

- Closet item-card overflow-menu visibility.
- Add-garment dialog field values.
- Swipe-card drag offset and coroutine scope.
- DNA chat input and message list.

### 4.2 Filtering derivation

`filteredWardrobeItems` combines `allWardrobeItems`, `searchQuery`, and `selectedCategory`.

An item is retained when:

1. The selected category is `All`, or the item category equals it case-insensitively; **and**
2. The query is empty, or the query appears case-insensitively in at least one of:
   - `name`
   - `primaryColour`
   - `material`
   - `styleTags`

The search does **not** inspect subcategory, secondary colours, pattern, fit, season, formality, or category text.

### 4.3 Action inventory

| ViewModel action | Exact behaviour | Side effects / notes |
|---|---|---|
| `selectTab(tab)` | Replaces `currentTab`. | No back-stack entry. |
| `showToast(message)` | Sets `toastMessage`. | Used directly by several screens for purely local feedback. |
| `clearToast()` | Sets toast to `null`. | Called by Today’s close icon. |
| `setHomeOccasion(occasion)` | Sets `homeOccasion`. | Shows `Switched recommendation context to: <occasion>`. It does not regenerate or filter outfits. |
| `nextOutfit()` | Advances deck index modulo outfit count. | No-op if there are no outfits. |
| `previousOutfit()` | Moves deck index backwards modulo outfit count. | Used as “Undo”, but it does **not** undo like, dislike, save, or worn state. |
| `onSwipeRight(outfit)` | Records like, then saves outfit, shows capsule toast, advances deck. | Save call passes `currentVal = false`, so it writes `isSaved = true`. It does not first check whether the outfit was already saved. |
| `onSwipeLeft(outfit)` | Records dislike, shows pass toast, advances deck. | Does not unsave an already saved outfit. |
| `toggleBookmark(outfit)` | Toggles saved state using the supplied snapshot’s `isSaved`. | Toast differs for save versus removal. |
| `wearCurrentOutfit(outfit)` | Marks outfit worn in repository. | Repository also increments component wear counts. Toast contains the hardcoded name “Aman”. |
| `setSearchQuery(query)` | Replaces search query. | Filtering is reactive. |
| `selectCategory(category)` | Replaces selected category. | Filtering is reactive. |
| `toggleItemFavorite(item)` | Writes the negation of the item snapshot’s `favourite`. | No toast. |
| `deleteItem(item)` | Deletes the Room wardrobe row. | No confirmation in the ViewModel; toast says `Garment removed from catalog`. Existing outfits keep copied IDs/names and can become dangling references. |
| `selectCreateOccasion(occasion)` | Replaces Create occasion. | Single-select. |
| `toggleVibe(vibe)` | Adds/removes a vibe. | Removal is blocked when it would leave fewer than one selected vibe. |
| `toggleWeatherSync()` | Inverts `weatherSync`. | The flag is passed to the engine, but the engine ignores it. |
| `toggleAntiRepeat()` | Inverts `antiRepeat`. | The flag is passed to the engine, but the engine ignores it. |
| `generateOutfitsFromCriteria()` | Sets `isGenerating = true`; builds criteria from occasion, vibes, weather flag, anti-repeat flag; asks repository to generate; sets `isGenerating = false`; resets deck index to 0; sets tab state to `CREATE`; shows success toast. | It does not pass `mustIncludeLock` or excluded IDs. The Create screen separately navigates to Stylist immediately on click, so navigation can occur before generation finishes. |
| `openSwapSheet(category)` | Sets `swapSheetCategory`. | Opens the Swipe screen’s swap overlay. |
| `closeSwapSheet()` | Sets swap category to `null`. | Used by close icon, successful swap, and Keep Changes. |
| `applyGarmentSwap(outfit, category, newItem)` | Calls repository swap, closes sheet, shows toast including the new score. | The swap is persisted as soon as a candidate is tapped. |
| `openAddItemDialog()` | Sets add-dialog visibility to true. | Used by Add Item and Custom category chip. |
| `closeAddItemDialog()` | Sets add-dialog visibility to false. | Used by Cancel, dismiss, and successful add. |
| `addNewGarment(...)` | Builds a `WardrobeItem` with a new UUID and calls repository insert; closes dialog and toasts. | Only name, category, subcategory, colour, style, material, and fit are accepted. Image, pattern, season, formality, and secondary colours use model defaults. |
| `toggleSubscription()` | Calls repository toggle, then reads the currently emitted profile to choose the toast wording. | This is only a local DB flag toggle; no purchase flow exists. The profile flow may still contain the pre-toggle value when the toast is selected. |

---

## 5. Screen-by-screen specification

## 5.1 Today screen

Primary file: `app/src/main/java/com/example/ui/screens/TodayScreen.kt`

### Observed state

- `homeOccasion`
- `allOutfits`
- `currentDeckIndex`
- `toastMessage`
- `allWardrobeItems`

The displayed outfit is:

```text
allOutfits[currentDeckIndex] if present, otherwise allOutfits.firstOrNull()
```

### Layout and elements, top to bottom

1. **Toast banner** — described in §3.4.
2. **Greeting row**
   - Text: `Good morning, Aman 👋` — hardcoded name and greeting period.
   - Pill with AutoAwesome icon and `VIP Studio` — hardcoded on this screen, not read from the profile.
3. **Headline**
   - `What are you wearing today?`
   - Serif, 28 sp, semibold.
4. **Weather pill**
   - Cloud icon.
   - Fixed text: `22°C • Partly Sunny • Mild Breeze — Perfect for breathable layers`.
   - Not clickable and not bound to `UserProfile.locationWeather` or `Outfit.climateNote`.
5. **Occasion chips**
   - `Casual`, `College`, `Office`, `Party`, `Wedding`, `Date`, `Travel`, `Festival`, `Gym`.
   - Horizontally scrollable.
   - Selecting a chip only updates `homeOccasion` and creates a toast; it does not generate a new outfit or filter the current list.
   - Test tag: `chip_occasion_<lowercase occasion>`.
6. **Section header**
   - AutoAwesome icon and `Today's Curated Fit`.
   - Right label is hardcoded `LOOK 01 OF 05`, regardless of deck index or outfit count.
7. **Hero outfit card**
   - Rounded 24 dp card.
   - Visual area aspect ratio approximately 0.85.
   - `EditorialHeroArt` procedural silhouette with a dark gradient scrim.
   - Top-left match badge:
     - Emerald dot.
     - `currentFit.harmonyScore`, or fallback `96`.
     - `%` and `Match` text.
   - Top-right bookmark button:
     - Filled bookmark when saved, outline otherwise.
     - Calls `toggleBookmark(currentFit)`.
   - Bottom title:
     - `currentFit.title`, or fallback `Clean Minimalist`.
   - Fixed tag: `BREATHABLE COTTONS`.
   - Horizontally scrollable garment tags with coloured dots:
     - Upperwear name or `White Relaxed Tee`
     - Bottomwear name or `Beige Pleated Trousers`
     - Footwear name or `Minimal Leather Lows`
     - Accessory name or `Leather Watch`
   - Test tag: `hero_curated_fit_card`.
8. **Hero action bar**
   - **Wear This** — Checkroom icon; calls `wearCurrentOutfit(currentFit)`; test tag `button_wear_this`.
   - **Try Another** — Cached/refresh icon; calls `nextOutfit()`; test tag `button_try_another`.
   - **Customize** — Tune icon; navigates to Create; test tag `button_customize_fit`.
9. **Climate Forecast Note card**
   - Thermostat icon.
   - Header: `CLIMATE FORECAST NOTE` and `Optimal Choice`.
   - Heading: `Gentle sun with 18km/h breeze`.
   - Body is a fixed paragraph about 22°C, a 240 GSM cotton crewneck, and pleated linen-blend trousers.
   - None of this copy is generated from the current outfit or a weather service.
10. **Style DNA preview**
    - Heading: `Your Style DNA`.
    - Subtitle: `Curated for your profile preferences`.
    - `Explore` plus chevron navigates to DNA.
    - Two clickable cards, both navigating to DNA:
      - **Modern Street** / `Charcoal Layering`, Upperwear/Onyx procedural art, hardcoded `90% Fit`.
      - **Soft Structured** / `Neutral Monotones`, Bottomwear/Sand procedural art, hardcoded `84% Fit`.
11. **Recent Wardrobe Additions**
    - Heading with Checkroom icon.
    - `View All (<live wardrobe count>)` navigates to Closet.
    - Displays only `wardrobeItems.take(3)` from the DAO’s newest-first list.
    - Each mini-card contains:
      - Procedural art based on category and primary colour.
      - First four characters of the category as a badge.
      - Item name.
      - `<wearCount>x worn`, highlighted when wear count is greater than 10.
    - Clicking any mini-card navigates to Closet generally; it does not select or open that garment.

### Empty-state behaviour

There is no dedicated empty state. With no outfits, fallback strings/art are shown and Wear/Bookmark safely do nothing because `currentFit` is null. With no wardrobe items, the recent-items row is simply empty.

---

## 5.2 Closet / digital wardrobe screen

Primary file: `app/src/main/java/com/example/ui/screens/ClosetScreen.kt`

### Observed state

- `filteredWardrobeItems`
- `allWardrobeItems`
- `searchQuery`
- `selectedCategory`
- `showAddItemDialog`

The root is a two-column `LazyVerticalGrid`. Header and utility rows span both columns.

### Layout and elements, top to bottom

1. **Utilisation ribbon**
   - Insights icon.
   - Fixed text: `78% Wardrobe Utilized • 3 unworn ready for restyling`.
   - Chevron icon.
   - The ribbon has no click handler.
2. **Collection header**
   - `My Wardrobe`, serif and bold.
   - Live badge: `<allItems.size> PIECES`.
   - Fixed subtitle: `Autumn / Winter Atelier Catalog`.
   - **ADD ITEM** button with AddAPhoto icon; opens the add-garment dialog. Test tag: `button_add_item`.
3. **Search and filter row**
   - Search field placeholder: `Search clothes, fabrics, tones...`.
   - Search icon.
   - Clear button appears when the query is non-empty.
   - Test tag: `input_wardrobe_search`.
   - Tune button does not open filters; it only calls `showToast("Filter presets active: Autumn/Winter")`. Test tag: `button_filter_tune`.
4. **Category filter track**
   - Chips show category name and live count:
     - All
     - Upperwear
     - Bottomwear
     - Outerwear
     - Footwear
     - Accessories
   - Selecting a chip updates `selectedCategory`.
   - Test tag pattern: `cat_chip_<lowercase category>`.
   - A separate **Custom** chip with a plus icon opens the add-garment dialog rather than filtering a Custom category.
5. **Garment grid**
   - Two cards per row, keyed by item ID.
   - Uses the filtered list.
6. **Restyle prompt**
   - Flare icon in a circular tinted background.
   - Heading: `Ready to Restyle?`
   - Copy: `Generate 5 new outfits from your unworn pieces`.
   - **Curate** button navigates to Create. Test tag: `button_restyle_curate`.
   - It does not set unworn-only criteria or generate outfits itself.

### Wardrobe item card

`WardrobeItemCard` displays:

- Procedural `GarmentThumbnailArt` based on category and primary colour.
- Visual aspect ratio approximately 0.78.
- Top-left primary-colour badge with a champagne dot.
- Top-right favourite button:
  - Filled heart if `favourite == true`, outline otherwise.
  - Calls `toggleItemFavorite`.
- Bottom-left wear badge with refresh icon and `<wearCount>x`.
- Category in uppercase.
- Overflow menu (`MoreVert`) with a single **Delete** item.
  - Delete executes immediately; there is no confirmation dialog.
- Item name, serif/medium, one line with ellipsis.
- Style tags.
- Material chip displaying only `material.take(10)`—the first ten characters, without an added ellipsis.
- Test tag: `wardrobe_card_<item id>`.

There is no garment-detail navigation, edit action, archive action, image display, brand field, notes field, or multi-select behaviour.

### Add-garment dialog

`AddGarmentDialog` is an `AlertDialog` titled **AI Clothing Analysis**.

Introductory copy claims:

> “Smart Vision will auto-classify garment tags, color tones and silhouette:”

Actual behaviour is entirely manual. There is no camera, gallery picker, uploaded image, network call, or classifier.

Local field defaults:

| Field | Default | Editable in dialog? |
|---|---:|---|
| Name | Empty | Yes |
| Category | `Upperwear` | Yes, free text |
| Colour / “Tone” | `Onyx` | Yes, free text |
| Style | `Streetwear` | Yes, free text |
| Material / “Fabric” | `Organic Cotton` | Yes, free text |
| Fit | `Relaxed` | **No visible field**; local state only |
| Subcategory | Not a field | Always submitted as `Atelier Piece` |

Buttons:

- **Confirm & Catalog**
  - If name is blank, substitutes `New Curated Garment`.
  - Calls `addNewGarment` with subcategory fixed to `Atelier Piece`.
  - Test tag: `button_confirm_add_garment`.
- **Cancel** — closes without saving.
- Clicking outside / dismiss request closes without saving.

No validation is performed for category, colour, style, material, duplicates, or unsupported values.

### Empty-state behaviour

There is no empty or no-results state. If the filter matches nothing, the grid simply contains the header sections and restyle prompt.

---

## 5.3 Create Outfit screen

Primary file: `app/src/main/java/com/example/ui/screens/CreateOutfitScreen.kt`

### Observed state

- `createOccasion`
- `selectedVibes`
- `weatherSync`
- `antiRepeat`
- `isGenerating`
- `wardrobeCount`

### Layout and elements, top to bottom

1. **Progress header**
   - `STEP 1 OF 2`
   - `CURATION CRITERIA`
   - Linear progress fixed at 50%.
   - There is no actual second form step; generation proceeds to the swipe deck.
2. **Title and explanation**
   - `Create an Outfit`
   - Copy says AI will craft looks from the user’s `<wardrobeCount>` wardrobe items.
   - `wardrobeCount` is a live Room count after loading, but its ViewModel initial value is hardcoded to 42.
3. **Select Occasion grid**
   - Two-column card grid.
   - Single-select.
   - Selected cards receive a champagne-tinted background, border, and check badge.
   - Options and descriptions:

| Occasion | Description |
|---|---|
| Casual | Weekend coffee & daytime chill |
| Wedding | Celebration & evening formal |
| Campus | Lectures, studio & movement |
| Office | Modern business casual |
| Night Out | Dinner, drinks & twilight |
| Date Night | Romantic & dialed-in |
| Travel | Effortless airport transit |
| Activewear | Mobility & morning wellness |
| Festival | Bold curated streetwear |
| Custom | Specify custom dress code |

   - `Custom` displays an edit icon but does not open a text field or custom-dress-code editor.
   - Test tag pattern: `create_occasion_<lowercase occasion>`.
4. **Aesthetic Mood**
   - Horizontally scrollable multi-select chips:
     - Streetwear
     - Clean Minimal
     - Smart Casual
     - Luxury Classic
     - Vintage 90s
     - Relaxed Cozy
   - At least one vibe must remain selected.
   - Test tag pattern: `vibe_chip_<lowercase vibe with underscores>`.
5. **Recommended Palette**
   - Fixed text: `Champagne Gold, Charcoal Slate, Heather Grey`.
   - Four fixed colour swatches.
   - Not calculated from the wardrobe and not interactive.
6. **Fine-tune Constraints**
   - **Must Include (Garment Lock)**
     - Lock icon.
     - Displays `Heavyweight Oversized Hoodie`.
     - The ViewModel lock state is `Heavy Black Hoodie`; these strings do not match.
     - **Change** only shows `Selected item locked into recommendations`.
     - No garment picker opens.
     - The lock is not included in `GenerationCriteria` by `generateOutfitsFromCriteria()`.
   - **Local Weather Sync**
     - Cloud icon.
     - Fixed status: `22°C Mild & Breezy • Active`.
     - Switch toggles `weatherSync`.
     - The engine ignores the flag and always writes the same climate note.
   - **Anti-Repeat Memory**
     - History icon.
     - Copy: `Skip fits worn within 14 days`.
     - Switch toggles `antiRepeat`.
     - The engine receives but ignores the flag; no worn history is supplied to it.
7. **Wardrobe status card**
   - Fixed green circle containing `37`.
   - Fixed heading: `37 Eligible Items Found`.
   - Fixed subtext: `5 items excluded due to temperature & locks`.
   - These numbers do not update from the wardrobe and are inconsistent with the dynamic header count.
8. **Generate CTA**
   - Button text: `GENERATE AI LOOKS`, with AutoAwesome icon.
   - Shows a circular progress indicator when `isGenerating` is true.
   - On click:
     1. Calls `viewModel.generateOutfitsFromCriteria()`.
     2. Immediately calls `onNavigateToDeck()`, switching to Stylist.
   - Because generation is launched asynchronously in the ViewModel, navigation is not awaited.
   - Test tag: `button_generate_ai_looks`.

### Missing controls relative to the engine API

The engine criteria type supports `mustIncludeItemId` and `excludedItemIds`, but the Create UI/ViewModel flow provides:

- No functional must-include picker.
- No exclusion picker at all.
- No preferred-colour picker.
- No season selector.
- No garment-availability selector beyond the wardrobe itself.

---

## 5.4 Swipe Deck / Stylist screen

Primary file: `app/src/main/java/com/example/ui/screens/SwipeDeckScreen.kt`

Despite the tab name **Stylist**, this is the Discover/swipe interface. The conversational stylist is located on the DNA screen.

### Observed state

- `allOutfits`
- `currentDeckIndex`
- `allWardrobeItems`
- `swapSheetCategory`

The displayed outfit is `allOutfits[currentIndex]`, falling back to the first outfit.

### Header

1. Heading: `Discover Your Style`.
2. Fixed label: `CURATION 08/24`.
3. Subtitle: `Swipe through looks crafted exclusively from your wardrobe.`
4. Filter-pill carousel:
   - Dynamic pill: `<occasion> • <style> • 42 items`
     - Occasion fallback: `Wedding`
     - Style fallback: `Trendy`
     - `42 items` is fixed, not the live wardrobe count.
   - Static pill: `Tuned by AI` with filter icon.
   - Static pill: `Warm tones` with Tune icon.
   - None of the pills opens a filter interface.

### Deck presentation

- Three visual layers create a stacked-card effect:
  - Rear blank layer at 88% width, 90% scale, 20 dp vertical offset.
  - Middle blank layer at 94% width, 95% scale, 10 dp vertical offset.
  - Interactive front card at full width.
- The rear layers are coloured boxes only; they do not render the next outfits.
- Front-card aspect ratio: 0.72.
- Front card uses `EditorialHeroArt`, not an outfit or garment image.
- Test tag: `interactive_swipe_card`.

### Gesture behaviour

The front card uses `detectDragGestures` with an `Animatable` horizontal offset.

- Horizontal drag updates `offsetX`.
- Rotation is `offsetX * 0.04` degrees.
- At an offset greater than 40 px, a rotated `SAVED TO LOOKBOOK` stamp appears.
- At an offset less than -40 px, a rotated `NEXT LOOK` stamp appears.
- On release:
  - `offsetX > 250` px: calls `onSwipeRight(currentOutfit)`, then snaps offset to zero.
  - `offsetX < -250` px: calls `onSwipeLeft(currentOutfit)`, then snaps offset to zero.
  - Otherwise: animates back to zero over 300 ms.
- Thresholds are raw pixels, not density-independent dp values.

### Front-card content

1. **Top badges**
   - Harmony badge:
     - Emerald dot.
     - `currentOutfit.harmonyScore`, or fallback `94`.
     - `HARMONY` label.
   - Look badge:
     - `LOOK <currentIndex + 1> • <uppercase occasion>`.
     - Occasion fallback: `WEDDING`.
2. **AI style note pill**
   - Psychology icon.
   - Fixed text: `Tailored neutrals from your saved preferences`.
   - Not generated from preferences.
3. **Title block**
   - Outfit title, or fallback `Tailored Silk & Pleat`.
   - Fixed subtitle: `Smart Evening Reception • 4 Closet Items`, for every outfit.
4. **Swap Rack affordance**
   - Opens the swap sheet for `Upperwear`, regardless of which garment the user intended to change.
5. **Four garment trigger tags**
   - Upperwear name or `Black Silk Shirt`.
   - Bottomwear name or `Beige Pleated Trousers`.
   - Footwear name or `Brown Leather Loafers`.
   - Accessory name or `Subtle Gold Chrono`.
   - Each tag opens the swap sheet for its category.
   - Test tag pattern: `tag_swap_<lowercase category>`.
6. **Stylist rationale callout**
   - Displays `currentOutfit.stylistRationale`, or a fixed fallback about black silk and ivory pleats.
   - Maximum two lines with ellipsis.

### Bottom action controls

| Control | Icon | Behaviour | Test tag |
|---|---|---|---|
| Undo | Undo | Calls `previousOutfit()` only; does not reverse database feedback/save state. | `btn_undo_swipe` |
| Pass | Close | Calls `onSwipeLeft(currentOutfit)`. | `btn_pass_swipe` |
| Remix | AutoFixHigh | Shows `Remixing variant silhouettes with current palette ✨`, then advances to next outfit. It does not generate a variant. | `btn_remix_swipe` |
| Bookmark | Star | Calls `toggleBookmark(currentOutfit)`. The icon does not change between saved and unsaved states. | `btn_bookmark_swipe` |
| Love | Favourite heart | Calls `onSwipeRight(currentOutfit)`. | `btn_love_swipe` |

There is no Wear This button, outfit-detail route, share action, or full-screen garment viewer on this screen.

### Garment Swap Studio overlay

The swap UI is an `AnimatedVisibility` overlay aligned to the bottom of the screen. It slides/fades in and out. It is not a Material modal bottom sheet and has no separate scrim behaviour in the inspected code.

Elements:

1. Drag-handle visual.
2. Header:
   - `ITEM SWAP STUDIO • <CATEGORY>`
   - `Change <Category>`
   - Close icon calling `closeSwapSheet()`.
3. Fixed explanatory copy claiming that “Smart AI recalculates ensemble cohesion in real time.”
4. Horizontally scrollable candidate rack.
5. Bottom row:
   - `Tap piece to instant-preview`
   - **Keep Changes** button, which only closes the sheet because tapping a candidate has already persisted the swap.

Candidate selection logic:

```kotlin
val candidates = allWardrobeItems.filter {
    it.category.equals(category, true) ||
    it.category.equals("Upperwear", true)
}
```

This is a functional defect: **Upperwear is included for every swap category**. For Bottomwear, Footwear, and Accessories, the rack can therefore offer upperwear items and then the repository will place the selected item into the requested slot.

Additional candidate behaviour:

- Only the first six filtered candidates are shown.
- Candidate order follows the wardrobe flow’s newest-first order.
- Each card displays:
  - Procedural garment art.
  - A fabricated match percentage calculated as `96 - (index * 3)`, clamped to 84–98.
  - Candidate name.
  - `<primaryColour> • <styleTags>`.
- Tapping a candidate immediately calls `applyGarmentSwap` and closes the sheet.
- Test tag: `swap_candidate_<candidate id>`.

Categories supported by the UI are Upperwear, Bottomwear, Footwear, and Accessories. There is no Outerwear swap slot even though Outerwear is a wardrobe category.

### Empty-state behaviour

There is no dedicated empty state. Fallback outfit text allows the card shell to render when the outfit list is empty, while outfit-dependent actions safely do nothing.

---

## 5.5 Stylist DNA / profile / chat screen

Primary file: `app/src/main/java/com/example/ui/screens/StylistDnaScreen.kt`

This one screen combines profile summary, subscription toggle, Style DNA, a canned chat interface, and wear history. It is not separate Profile, Stylist, DNA, Settings, and History screens.

### Observed state

From the ViewModel:

- `userProfile`
- `wornHistory`

Local to the composable:

- `chatInput`
- `messages`, a `SnapshotStateList<ChatMessage>`

`ChatMessage` is a screen-file data class with `text` and `isFromUser`.

### Profile header

- Heading: `Aman's Style DNA` — hardcoded.
- Subtitle: `Atelier Member • Paris / New Delhi Curation` — hardcoded.
- Circular avatar with hardcoded `A`.
- The profile’s actual display name and email are not used.

### VIP / subscription card

- WorkspacePremium icon.
- Tier text from `userProfile.vipTier`, or `VIP Studio` fallback.
- Fixed `ACTIVE` badge, shown regardless of whether the profile is Pro or Standard.
- Fixed benefits copy: `Unlimited AI look generations & climate sync`.
- **Manage** button calls `toggleSubscription()`.
  - If the local profile is Pro, repository changes it to non-Pro / `Atelier Standard`.
  - If non-Pro, repository changes it to Pro / `VIP Studio`.
  - No plan comparison, price, payment sheet, confirmation, restore-purchase action, or billing integration exists.
- Test tag: `button_manage_vip`.

### Style Archetype Affinity

A card contains four `StyleAffinityBar` rows:

| Label | Percentage | Data source |
|---|---:|---|
| Modern Streetwear | 90 | Hardcoded in screen |
| Soft Structured / Casual | 84 | Hardcoded in screen |
| Clean Minimalist | 72 | Hardcoded in screen |
| Formal / Tailored Evening | 38 | Hardcoded in screen |

These values duplicate the seeded `UserProfile` scores numerically, but the screen does not read those fields. Editing the profile would not update the bars.

Each bar displays `<percent>% Fit` and a linear progress indicator.

### Palette and fit cards

**Tone Palette card**

- ColorLens icon.
- Fixed text: `Onyx, Ivory, Sand, Slate`.
- Four fixed colour swatches:
  - `#131315`
  - `#EFECE5`
  - `#D4C5B0`
  - `#5A6069`

**Fit Drape card**

- Straighten icon.
- Fixed text: `Relaxed, Oversized`.
- Fixed chips: `240 GSM` and `Pleated`.

Neither card reads `favoriteColors` or `preferredFit`, and neither is editable.

### Wardrobe utilisation card

- Circular badge with fixed `78%`.
- Heading: `Wardrobe Utilization Rate`.
- Fixed body: `33 of 42 pieces worn in current 30-day rotation cycle. 9 pieces eligible for novel combinations.`
- It does not derive values from wardrobe items, wear counts, `totalPieces`, or `wardrobeUtilization`.

### AI Stylist consultation

The chat begins with three preloaded messages:

1. Assistant greeting addressed to Aman.
2. A preloaded user question asking what jacket to pair with Beige Pleated Trousers.
3. A preloaded assistant answer recommending the Washed Charcoal Boxy Jacket or Minimal Black Bomber.

Quick-prompt chips:

| Prompt | Deterministic local reply strategy |
|---|---|
| `Style the Beige Pleated Trousers` | Recommends Crisp White Tee or Off-White Mock Neck with Chalk Low Sneakers. |
| `Rooftop date outfit recommendation` | Recommends Black Silk Shirt, an ivory tank, Beige Pleated Trousers, and “Italian Leather Loafers” at 22°C. The seed item is named Brown Leather Loafers. |
| `How to layer Black Silk Shirt` | Recommends layering it over Washed Grey Boxy Tee with Obsidian Wide Leg Chinos. |

Free-form send behaviour:

- Blank input is ignored.
- Non-blank input is appended as a user message.
- The same canned assistant response is appended for every question.
- That response references a 42-piece wardrobe, 22°C breeze, Heavy Black Hoodie, and pleated trousers, regardless of the actual wardrobe or question.
- There is no loading state, error state, conversation persistence, server call, or AI model.
- Test tags: `input_stylist_chat`, `button_send_chat`.

Because the chat list is held in `remember`, it is screen-local and should be treated as ephemeral.

### Wear history

If `wornHistory` is non-empty, the screen displays up to four outfits:

- CheckCircle icon.
- Outfit title.
- `<upperwearName> • <bottomwearName>`.
- Fixed right-side text: `Worn Today`, regardless of `wornDate`.

The history comes from outfits where `isWorn = 1`, ordered by `wornDate DESC`.

If there is no worn history, the entire section is omitted rather than showing an empty state.

### Features absent from this screen

- No use of the exposed `savedOutfits` stream.
- No saved-outfit list.
- No profile editing.
- No email display.
- No theme selection.
- No notification settings.
- No privacy, terms, help, feedback, logout, or account deletion.
- No preference editing.

---

## 6. Database specification

Primary files:

- `app/src/main/java/com/example/data/local/StylloDatabase.kt`
- `app/src/main/java/com/example/data/local/WardrobeDao.kt`
- `app/src/main/java/com/example/data/local/OutfitDao.kt`
- `app/src/main/java/com/example/data/local/UserDao.kt`
- `app/src/main/java/com/example/data/model/*.kt`

### 6.1 Room configuration

```text
Database class: StylloDatabase
Database version: 1
exportSchema: false
Database file: styllo_atelier.db
Entities: WardrobeItem, Outfit, UserProfile
Migration strategy: fallbackToDestructiveMigration()
```

There are:

- No foreign keys.
- No secondary indices.
- No unique constraints other than primary keys.
- No Room relations.
- No explicit transactions in repository operations.
- No multi-user query isolation beyond storing a `userId` string; most queries do not filter by `userId`.

The Flutter/backend design should add ownership constraints and relationships rather than reproducing these omissions.

### 6.2 `wardrobe_items`

Entity: `WardrobeItem`

| Column | Kotlin type | Default / notes |
|---|---|---|
| `id` | `String` | Primary key; random UUID by default |
| `userId` | `String` | `default_user` |
| `name` | `String` | Required by constructor |
| `category` | `String` | Required; source values include Upperwear, Bottomwear, Outerwear, Footwear, Accessories, Custom |
| `subcategory` | `String` | Empty string |
| `imageUrl` | `String` | Empty string |
| `thumbnailUrl` | `String` | Empty string |
| `primaryColour` | `String` | `Onyx` |
| `secondaryColours` | `String` | Empty string; comma-separated concept, not a related table |
| `pattern` | `String` | `Solid` |
| `fit` | `String` | `Relaxed`; comments list Oversized, Tailored, Relaxed, Slim |
| `styleTags` | `String` | `Casual`; free-form/comma-separated concept |
| `season` | `String` | `All Season` |
| `formality` | `String` | `Casual`; comments list Casual, Smart Casual, Formal |
| `material` | `String` | `Cotton` |
| `wearCount` | `Int` | `0` |
| `favourite` | `Boolean` | `false`; Room stores Boolean as an integer |
| `archived` | `Boolean` | `false`; Room stores Boolean as an integer |
| `createdAt` | `Long` | Current epoch milliseconds at construction |
| `updatedAt` | `Long` | Current epoch milliseconds at construction |

Important behaviour: most DAO reads exclude archived items, but ordinary `@Update` calls do not automatically refresh `updatedAt`. Only `incrementWearCount` explicitly sets it.

### 6.3 `outfits`

Entity: `Outfit`

| Column | Kotlin type | Default / notes |
|---|---|---|
| `id` | `String` | Primary key; random UUID by default |
| `userId` | `String` | `default_user` |
| `title` | `String` | Required |
| `occasion` | `String` | Required; comments list Casual, Wedding, Campus, Office, Night Out, Date Night, Travel, Activewear, Festival, Custom |
| `style` | `String` | Required; comments list Streetwear, Clean Minimal, Smart Casual, Luxury Classic, Vintage 90s, Relaxed Cozy |
| `harmonyScore` | `Int` | `94` |
| `stylistRationale` | `String` | Empty string |
| `climateNote` | `String` | Empty string |
| `heroImageUrl` | `String` | Empty string; unused by the UI |
| `upperwearId` | `String` | Empty string |
| `upperwearName` | `String` | Empty string; denormalised snapshot |
| `bottomwearId` | `String` | Empty string |
| `bottomwearName` | `String` | Empty string; denormalised snapshot |
| `footwearId` | `String` | Empty string |
| `footwearName` | `String` | Empty string; denormalised snapshot |
| `accessoryId` | `String` | Empty string |
| `accessoryName` | `String` | Empty string; denormalised snapshot |
| `isLiked` | `Boolean` | `false` |
| `isDisliked` | `Boolean` | `false` |
| `isSaved` | `Boolean` | `false` |
| `isWorn` | `Boolean` | `false` |
| `wornDate` | `Long?` | `null` |
| `createdAt` | `Long` | Current epoch milliseconds at construction |

The outfit does not support:

- Outerwear slot.
- Bag slot.
- More than one accessory.
- Arbitrary garment lists.
- A separate subtitle field.
- A scheduled/planned date distinct from `wornDate`.
- A swipe timestamp or swipe-history event table.
- A rejection reason.
- A generation-criteria snapshot.

### 6.4 `user_profiles`

Entity: `UserProfile`

| Column | Kotlin type | Seeded/default value |
|---|---|---|
| `userId` | `String` | Primary key; `default_user` |
| `displayName` | `String` | `Aman` |
| `email` | `String` | `aman@example.com` |
| `vipTier` | `String` | `VIP Studio` |
| `isPro` | `Boolean` | `true` |
| `streetwearScore` | `Int` | `90` |
| `casualScore` | `Int` | `84` |
| `minimalScore` | `Int` | `72` |
| `formalScore` | `Int` | `38` |
| `favoriteColors` | `String` | `Onyx Black, Ivory White, Sand Beige, Slate Grey` |
| `preferredFit` | `String` | `Relaxed, Oversized` |
| `locationWeather` | `String` | `22°C • Partly Sunny • Mild Breeze` |
| `totalPieces` | `Int` | `42` |
| `wardrobeUtilization` | `Int` | `78` |

Only `vipTier` is materially consumed by the UI. The other profile fields are stored demonstration values or duplicate values hardcoded elsewhere.

`totalPieces` and `wardrobeUtilization` are not recalculated when garments are added, deleted, worn, or archived.

### 6.5 DAO query specification

#### WardrobeDao

| Method | Query / behaviour |
|---|---|
| `getAllItems()` | Flow of unarchived items, `ORDER BY createdAt DESC`. |
| `getItemsByCategory(category)` | Flow of unarchived items in one category, newest first. Not used by the repository/UI flow inspected. |
| `getItemById(id)` | Suspended lookup by ID, limit 1. |
| `getFavoriteItems()` | Flow of favourite, unarchived items. Not used by a screen. |
| `getItemsCount()` | Flow count of unarchived items. |
| `getAllItemsSync()` | Suspended list of unarchived items, with **no explicit order**. |
| `insertItem(item)` | Insert or replace. |
| `insertAll(items)` | Insert or replace list. |
| `updateItem(item)` | Room update. |
| `deleteItem(item)` | Room delete. |
| `updateFavorite(id, isFavorite)` | Updates `favourite` only. |
| `incrementWearCount(id, timestamp)` | Increments `wearCount` and sets `updatedAt`. |

#### OutfitDao

| Method | Query / behaviour |
|---|---|
| `getAllOutfits()` | Flow of all outfits, `ORDER BY createdAt DESC`. |
| `getSavedOutfits()` | Flow where `isSaved = 1`, newest first. |
| `getWornHistory()` | Flow where `isWorn = 1`, `ORDER BY wornDate DESC`. |
| `getOutfitById(id)` | Suspended lookup by ID, limit 1. |
| `getAllOutfitsSync()` | Suspended list of all outfits, newest first. |
| `insertOutfit(outfit)` | Insert or replace. |
| `insertAll(outfits)` | Insert or replace list. |
| `updateOutfit(outfit)` | Room update. |
| `deleteOutfit(outfit)` | Room delete. |
| `updateSaved(id, isSaved)` | Updates saved flag only. |
| `recordLike(id, isLiked = true)` | Sets liked value and clears disliked. |
| `recordDislike(id, isDisliked = true)` | Sets disliked value and clears liked. |
| `markAsWorn(id, timestamp)` | Sets `isWorn = 1` and `wornDate`. |
| `clearUnsavedOutfits()` | Deletes outfits where `isSaved = 0 AND isWorn = 0`, including liked/disliked unsaved outfits. |

#### UserDao

| Method | Query / behaviour |
|---|---|
| `getProfile(userId = "default_user")` | Flow of one profile or null. |
| `getProfileSync(userId = "default_user")` | Suspended profile lookup. |
| `insertProfile(profile)` | Insert or replace. |
| `updateProfile(profile)` | Room update. |
| `updateSubscription(userId, isPro, tier)` | Updates only `isPro` and `vipTier`. |

---

## 7. Repository specification

Primary file: `app/src/main/java/com/example/data/repository/StylloRepository.kt`

### 7.1 Construction and exposed flows

The repository:

1. Builds the Room database from the supplied Android `Context`.
2. Obtains all three DAOs.
3. Exposes:
   - `allWardrobeItems`
   - `allOutfits`
   - `savedOutfits`
   - `wornHistory`
   - `userProfile`
   - `wardrobeCount`
4. Launches `seedInitialDataIfEmpty()` from `init` in an unscoped `CoroutineScope(Dispatchers.IO)`.

The seed operation is not awaited by callers. A sufficiently early generation request could interact with a still-seeding or empty database; the UI flows are reactive, but generation uses synchronous DAO reads.

### 7.2 Seed trigger

`seedInitialDataIfEmpty()`:

1. Calls `wardrobeDao.getAllItemsSync().size`.
2. Despite the method name, that query returns only **unarchived** items.
3. If the size is zero:
   - Inserts the demo profile.
   - Builds and inserts 42 seed wardrobe items.
   - Generates five outfits from those items.
   - Inserts those outfits.

Consequence: if a real user archived every item, a later repository construction could seed the demo wardrobe again. This behaviour must not be transferred uncritically to production.

### 7.3 Repository operations

| Operation | Behaviour |
|---|---|
| `addWardrobeItem` | Delegates to `insertItem`. |
| `updateWardrobeItem` | Delegates to Room update; no screen currently exposes editing. |
| `deleteWardrobeItem` | Delegates to Room delete; no cascade or outfit cleanup. |
| `toggleFavoriteItem(id, currentVal)` | Writes `!currentVal`. |
| `toggleSaveOutfit(id, currentVal)` | Writes `!currentVal`. |
| `recordOutfitFeedback(id, liked)` | Calls like or dislike DAO update. |
| `markOutfitWorn(outfit)` | Marks outfit worn, then increments wear count for each non-empty upperwear, bottomwear, footwear, and accessory ID. No explicit transaction wraps the multiple writes. |
| `generateNewOutfits(criteria)` | Reads unarchived wardrobe synchronously, calls the engine, deletes unsaved/unworn outfits, inserts generated outfits, returns them. |
| `swapOutfitGarment(outfit, category, newItem)` | Recalculates score/rationale, copies the outfit with the selected ID/name in one slot, updates Room, returns the updated outfit. |
| `toggleSubscriptionTier()` | Loads the default profile; if absent, returns. Otherwise toggles `isPro` and maps it to `VIP Studio` or `Atelier Standard`. |

### 7.4 Swap category mapping defect

Repository mapping is based on `category.lowercase()`:

- `upperwear` → upperwear slot
- `bottomwear` → bottomwear slot
- `footwear` → footwear slot
- **Every other value** → accessory slot

Therefore an unexpected category, a typo, or Outerwear would be written into the accessory slot. Combined with the swap sheet’s candidate-filter defect, this needs explicit correction and tests in Flutter.

---

## 8. Recommendation engine — exact logic

Primary file: `app/src/main/java/com/example/engine/StylingRecommendationEngine.kt`

The engine is a Kotlin `object` with two functions: `generateOutfits` and `recalculateHarmonyScore`.

### 8.1 Generation criteria

```kotlin
GenerationCriteria(
    occasion: String = "Casual",
    vibes: List<String> = ["Streetwear", "Clean Minimal"],
    mustIncludeItemId: String? = null,
    excludedItemIds: Set<String> = emptySet(),
    weatherSync: Boolean = true,
    antiRepeat: Boolean = true,
    currentTemperatureC: Int = 22
)
```

### 8.2 `generateOutfits` step by step

1. Start with the supplied wardrobe list.
2. Remove:
   - Items whose ID is in `excludedItemIds`.
   - Items where `archived == true`.
3. If no items remain, return an empty list.
4. Partition the remaining items case-insensitively into:
   - Upperwear
   - Bottomwear
   - Footwear
   - Accessories
5. Ignore Outerwear and Custom items for slot selection unless a fallback is triggered.
6. Build fallback lists:
   - If Upperwear is empty, use all available items as upperwear candidates.
   - If Bottomwear is empty, use all available items as bottomwear candidates.
   - If Footwear is empty, use all available items as footwear candidates.
   - If Accessories is empty, use an empty accessory list.
7. Use a fixed list of five combination descriptors. Each descriptor contains:
   - A title.
   - A second string that appears to be a subtitle/context.
   - A fixed score.
   - A fixed rationale.
8. For each index `i` from 0 to 4, select:
   - Upperwear: `safeUppers[i % safeUppers.size]`
   - Bottomwear: `safeBottoms[(i + 1) % safeBottoms.size]`
   - Footwear: `safeFootwear[(i + 2) % safeFootwear.size]`
   - Accessory: `safeAccessories[i % max(safeAccessories.size, 1)]`, using a nullable lookup
9. If a fallback list somehow yields no item for upper/bottom/footwear, use the first or last available item as an additional safeguard.
10. Create an `Outfit` with:
    - Random UUID.
    - `occasion = criteria.occasion`.
    - `style = criteria.vibes.firstOrNull() ?: "Clean Minimal"`.
    - Fixed score and rationale from the descriptor for that index.
    - Fixed climate note: `22°C • Partly Sunny • Mild Breeze — Perfect for breathable layers`.
    - Selected garment IDs and names.
    - Accessory name fallback `Subtle Chrono` if no accessory exists; accessory ID remains empty in that case.
    - `createdAt = now - (i * 1000)`, causing index 0 to sort first in newest-first queries.
11. Return exactly five outfits unless the initial available list was empty.

### 8.3 Fixed generation descriptors

| Index | Title | Unused second string | Fixed score | Fixed rationale theme |
|---:|---|---|---:|---|
| 0 | Tailored Silk & Pleat | Smart Evening Reception | 94 | Black silk against ivory pleats |
| 1 | Clean Minimalist | Midday Everyday Aesthetic | 96 | 240 GSM cotton crewneck and pleated linen-blend trousers |
| 2 | Modern Streetwear Layer | Urban Street Architecture | 92 | Oversized/washed utility cargo and monochrome drape |
| 3 | Monochrome Studio Focus | Atelier Workwear & Gallery | 89 | Tonal ivory and chalk |
| 4 | Casual Campus Edge | Daytime Comfort & Velocity | 91 | Breathable cotton and utility trousers |

The second string is never assigned to the generated `Outfit`; the model has no subtitle field. The Swipe UI instead hardcodes `Smart Evening Reception • 4 Closet Items` for every outfit.

The fixed titles and rationales are not checked against the garments actually selected. They can therefore describe silk, pleats, cotton, cargo, ivory, or chalk when the selected items are entirely different.

### 8.4 Criteria and attributes actually used

| Input / attribute | Used in generation? | How |
|---|---|---|
| Excluded IDs | Yes | Removed before partitioning. |
| Archived flag | Yes | Removed before partitioning. |
| Category | Yes | Used to partition four slot lists. |
| Occasion | Stored only | Copied to every generated outfit; does not change selection or score. |
| First vibe | Stored only | Copied as `style`; does not change selection or score. |
| Additional vibes | No | Ignored. |
| Must-include ID | **No** | Never referenced after criteria construction. |
| Weather-sync flag | **No** | Ignored. |
| Anti-repeat flag | **No** | Ignored. |
| Current temperature | **No** | Ignored. |
| Primary colour | No during initial generation | Only used by swap recalculation. |
| Secondary colours | No | Ignored. |
| Pattern | No | Ignored. |
| Fit | No | Ignored. |
| Style tags | No during initial generation | Only used by swap recalculation. |
| Season | No | Ignored. |
| Formality | No | Ignored. |
| Material | No | Ignored. |
| Wear count | No | Ignored. |
| Favourite flag | No | Ignored. |
| User profile/preferences | No | Not passed to the engine. |
| Saved/liked/disliked history | No | Not passed to the engine. |
| Worn history | No | Not passed to the engine. |

### 8.5 Fallback hazards

Because missing Upperwear, Bottomwear, or Footwear categories fall back to **all available items**:

- The same garment can be selected for more than one slot.
- An accessory, coat, or unrelated category can become the “footwear”.
- Bottomwear can become “upperwear”.
- The generator can return five outfits even when the wardrobe lacks a minimally valid outfit.

Flutter should return an explicit insufficient-wardrobe result or generate only valid combinations instead of reproducing this fallback silently.

### 8.6 `recalculateHarmonyScore` step by step

Inputs:

- Current outfit.
- Swapped category string.
- New wardrobe item.

Algorithm:

1. Start with `currentOutfit.harmonyScore`.
2. Add a colour bonus based on an exact lowercase match of `newItem.primaryColour`:
   - `onyx`, `silk black`, `ivory`, `chalk` → +2
   - `sand`, `slate` → +1
   - Anything else → +0
3. Add +3 if `newItem.styleTags` contains the outfit’s `style` as a case-insensitive substring.
4. Clamp the result to **82–99**.
5. Return the score and a generated sentence:

```text
Swapped to <new item name>. Recalculated silhouette balance preserves tonal integrity with <score>% harmonic cohesion.
```

Unused or absent logic:

- The `swappedCategory` parameter is not used inside this function.
- No climate penalty exists in code, despite the README formula mentioning one.
- No comparison is made with the removed garment.
- No check is made for season, formality, pattern, fit, material, colour combinations among all garments, or category validity.
- Repeated swaps can keep increasing the score until the 99 ceiling because each recalculation starts from the already adjusted score.

### 8.7 Initial seeded outfit mismatch example

The repository seeds outfits by passing the ordered 42-item seed list to the engine with:

- Occasion: `Casual`
- Vibes: `[Clean Minimal, Streetwear]`

Because the engine uses only the first vibe, all five seed outfits receive style `Clean Minimal`.

The cyclic selection produces combinations whose fixed titles/rationales often do not describe the selected clothes. For example:

| Index | Fixed title/score | Actually selected garments |
|---:|---|---|
| 0 | Tailored Silk & Pleat / 94 | Heavy Black Hoodie; Grey Utility Cargo; Retro Runner Sneakers; Subtle Gold Chrono |
| 1 | Clean Minimalist / 96 | Crisp White Tee; Obsidian Wide Leg Chinos; Onyx Chelsea Boots; Black Minimalist Cap |
| 2 | Modern Streetwear Layer / 92 | Black Silk Shirt; Faded Blue Relaxed Denim; Chalk Minimal Slides; Matte Silver Cuff |
| 3 | Monochrome Studio Focus / 89 | White Poplin Dress Shirt; Washed Olive Field Pants; Suede Desert Boots; Subtle Gold Chrono |
| 4 | Casual Campus Edge / 91 | Charcoal Cuban Collar; Charcoal Tailored Shorts; Chalk Low Sneakers; Black Minimalist Cap |

This demonstrates why titles, rationales, and scores must be regenerated from actual garment attributes in Flutter rather than copied as authoritative outfit data.

---

## 9. Seed data summary

Primary method: `createSeedWardrobeItems()` in `StylloRepository.kt`.

### 9.1 Seeded profile

The repository inserts this profile before the wardrobe:

| Field | Seeded value |
|---|---|
| User ID | `default_user` |
| Display name | Aman |
| Email | `aman@example.com` |
| VIP tier | VIP Studio |
| Pro | `true` |
| Streetwear score | 90 |
| Casual score | 84 |
| Minimal score | 72 |
| Formal score | 38 |
| Favourite colours | Onyx Black, Ivory White, Sand Beige, Slate Grey |
| Preferred fit | Relaxed, Oversized |
| Location/weather | 22°C • Partly Sunny • Mild Breeze |
| Total pieces | 42 |
| Wardrobe utilisation | 78 |

This is demonstration data. It must not become a newly registered user’s profile, subscription state, weather, or Style DNA.

### 9.2 Wardrobe counts and wear totals

| Category | Count | Seed wear-count range | Sum of seed wear counts | Favourite in category |
|---|---:|---:|---:|---|
| Upperwear | 16 | 3–22 | 159 | Heavy Black Hoodie |
| Bottomwear | 12 | 5–24 | 150 | Beige Pleated Trousers |
| Outerwear | 5 | 6–21 | 65 | Washed Charcoal Boxy Jacket |
| Footwear | 6 | 9–35 | 112 | Chalk Low Sneakers |
| Accessories | 3 | 19–28 | 69 | Subtle Gold Chrono |
| **Total** | **42** | **3–35** | **555** | **5 favourites** |

### 9.3 Seed item names by category

**Upperwear (16)**

Heavy Black Hoodie; Crisp White Tee; Black Silk Shirt; White Poplin Dress Shirt; Charcoal Cuban Collar; Champagne Knit Polo; Washed Grey Boxy Tee; Oatmeal Waffle Crewneck; Midnight Navy Overshirt; Textured Taupe Cardigan; Raw Umber Graphic Tee; Chambray Utility Workshirt; Olive Oversized Henley; Off-White Mock Neck; Striped Breton Longsleeve; Ashen Charcoal Turtleneck.

**Bottomwear (12)**

Beige Pleated Trousers; Grey Utility Cargo; Obsidian Wide Leg Chinos; Faded Blue Relaxed Denim; Washed Olive Field Pants; Charcoal Tailored Shorts; Cream Linen Drawstring Pants; Black Heavy Sweatpants; Raw Indigo Selvedge Jeans; Mocha Flannel Slacks; Slate Grey Track Pants; Khaki Pleated Bermudas.

**Outerwear (5)**

Washed Charcoal Boxy Jacket; Tailored Camel Overcoat; Minimal Black Bomber; Vintage Denim Trucker; Stone Windbreaker Parka.

**Footwear (6)**

Chalk Low Sneakers; Brown Leather Loafers; Retro Runner Sneakers; Onyx Chelsea Boots; Chalk Minimal Slides; Suede Desert Boots.

**Accessories (3)**

Subtle Gold Chrono; Black Minimalist Cap; Matte Silver Cuff.

### 9.4 Seed defaults and data-quality notes

Unless explicitly overridden in a seed constructor, every seed item receives:

- `userId = default_user`
- `imageUrl = ""`
- `thumbnailUrl = ""`
- `secondaryColours = ""`
- `pattern = Solid`
- `fit = Relaxed`
- `season = All Season`
- `formality = Casual`
- `archived = false`
- Generated UUID and insertion-time timestamps

Data inconsistencies to correct if the seed is retained as a clearly labelled fixture:

- `Midnight Navy Overshirt` has primary colour `Onyx`.
- `Olive Oversized Henley` has primary colour `Slate`.
- `Faded Blue Relaxed Denim` has primary colour `Slate`.
- `Washed Olive Field Pants` has primary colour `Slate`.
- `Brown Leather Loafers` has primary colour `Sand`.
- Several names imply patterns or fits that are not reflected in `pattern` or `fit`; for example, the Striped Breton Longsleeve still uses the default `Solid` pattern.
- The engine’s missing-accessory fallback name is `Subtle Chrono`, while the seed accessory is `Subtle Gold Chrono`.
- UI fallback names such as `White Relaxed Tee`, `Minimal Leather Lows`, and `Leather Watch` do not exactly match seed item names.

### 9.5 Recommended seed treatment in Flutter

- Do not seed a production user account automatically.
- If retained, place the 42 items in a test fixture or an explicitly labelled demo/sample mode.
- Do not retain the demo user’s Pro status, Style DNA percentages, utilisation, weather, or wear history as though they were measured user data.
- Regenerate sample outfit titles and explanations from the sample garments if demo outfits are shown.

---

## 10. Functional versus fake/incomplete matrix

| Area | Status | Evidence and migration instruction |
|---|---|---|
| Local wardrobe CRUD | **Partially functional** | Add, favourite, and delete are wired. Update exists in repository/DAO but no edit UI. Flutter should expose create/read/update/delete completely. |
| Wardrobe persistence | **Functional locally** | Room flows and writes. No cloud backup/sync. |
| Search/filter | **Functional, limited** | Four text fields plus one category filter. No colour/season/occasion filter UI despite available fields. |
| Outfit generation | **Functional but simplistic** | Uses real garment IDs/names after filtering, but cyclic selection and fixed copy/scores. Preserve the concept, redesign validity and explanations. |
| Colour compatibility | **Minimal** | Only a small exact-match bonus during swaps; no initial-generation colour analysis. Do not describe it as a complete colour engine. |
| Swipe gestures | **Functional** | Drag, rotation, overlays, and threshold actions work. |
| Swipe learning | **Not functional** | Like/dislike flags are stored but never supplied to generation or DNA calculations. |
| Undo swipe | **Mislabelled** | Only changes index; does not reverse the prior write. Flutter undo must restore prior interaction state. |
| Save outfit | **Functional flag, incomplete UX** | Saved flag persists, but no saved-outfits screen consumes `savedOutfits`. |
| Wear outfit | **Functional** | Outfit marked worn and component counts increment. |
| Wear history | **Functional, limited display** | DNA screen shows up to four worn outfits, but every row says “Worn Today”. |
| Garment swap | **Functional with defects** | Persists selected item, but candidate filtering and category mapping can put Upperwear into another slot. |
| Add garment | **Manual form only** | “AI Clothing Analysis” title and Smart Vision copy are not backed by image input or AI. |
| Garment images | **Not functional** | All seed URLs are blank; UI never loads `imageUrl`; Coil is unused; procedural art is always used. |
| Hero imagery | **Procedural placeholder** | `EditorialHeroArt` draws a generic silhouette. `styleType` is accepted but unused. It is not a model photograph or try-on. |
| Weather | **Fake/static** | Fixed 22°C text in profile, engine, Today, and Create. No location, API, or refresh. |
| AI recommendations | **Not external AI** | The engine is local and deterministic. No Gemini request exists. |
| AI Stylist chat | **Canned** | Preloaded conversation, keyword-based replies for three prompts, one generic reply for all other questions. |
| Style DNA | **Static demonstration** | Bars, palette, fit, and utilisation are hardcoded in the screen. Swipe data does not affect them. |
| Subscription | **Local toggle only** | Manage button instantly flips a Room Boolean and tier string. No billing or entitlement service. |
| Authentication | **Absent** | One `default_user`; no sign-in, sign-up, session, or account deletion. |
| Profile | **Demonstration only** | Demo profile is seeded; only tier is read. No profile editing. |
| Remote backend | **Absent** | No API client calls in production code. Firebase dependencies do not create a backend integration. |
| Gemini key | **Not used** | `.env.example` contains a commented placeholder; no code reads a Gemini key or calls Gemini. |
| Notifications | **Absent** | No notification permission, channel, scheduler, or service. |
| Analytics/telemetry | **Absent in code** | README language about swipe telemetry does not correspond to an analytics implementation or event table. |
| Saved collections naming | **Copy only** | Toasts refer to “Personal Capsule Collections” / “lookbook vault”, but there is no collections model or screen. |

---

## 11. Theme, visual system, and reusable assets

## 11.1 Colour palette

Primary file: `app/src/main/java/com/example/ui/theme/Color.kt`

| Token | Hex |
|---|---|
| Background / Surface / Surface Dim | `#131315` |
| Surface Bright | `#39393B` |
| Surface Lowest | `#0E0E10` |
| Surface Low | `#1B1B1D` |
| Surface Container | `#1F1F21` |
| Surface High | `#2A2A2C` |
| Surface Highest | `#353437` |
| On Surface | `#E4E2E4` |
| On Surface Variant | `#D0C5B8` |
| Outline | `#998F84` |
| Outline Variant | `#4D463C` |
| Primary — champagne | `#F1D5B0` |
| On Primary | `#3E2D14` |
| Primary Container | `#D4B996` |
| On Primary Container | `#5C492D` |
| Secondary — muted lavender/plum | `#D8BDE2` |
| On Secondary | `#3C2946` |
| Secondary Container | `#564260` |
| On Secondary Container | `#C9AFD3` |
| Tertiary — pale champagne | `#E8D6C1` |
| On Tertiary | `#392F20` |
| Tertiary Container | `#CCBBA7` |
| On Tertiary Container | `#564A3B` |
| Error | `#FFB4AB` |
| On Error | `#690005` |
| Error Container | `#93000A` |
| On Error Container | `#FFDAD6` |
| Emerald Match | `#34D399` |
| Warm Gold | `#DEC29F` |

The Kotlin theme is **dark-only**. It always installs `darkColorScheme`, sets dark status/navigation bar colours, and disables light system-bar appearance. The Flutter target requires light, dark, and system themes, so the source palette is a starting point for the dark theme—not a complete theme system.

### 11.2 Typography

Primary file: `app/src/main/java/com/example/ui/theme/Type.kt`

- The Material `Typography` object overrides only `bodyLarge`:
  - Default font family
  - Normal weight
  - 16 sp
  - 24 sp line height
  - 0.5 sp letter spacing
- Screens manually apply `FontFamily.Serif` to major headings and brand text.
- Other sizes and weights are specified inline throughout the screens.

Reusable direction:

- Editorial serif display headings.
- Clean sans-serif body and controls.
- Uppercase micro-labels with letter spacing for section headers, badges, and navigation.

The Flutter implementation should turn these repeated inline choices into named text styles rather than copying every screen-level override.

### 11.3 Procedural fashion art

Primary file: `app/src/main/java/com/example/ui/components/LocalFashionArt.kt`

#### `EditorialHeroArt`

- Draws a vertical dark gradient background.
- Adds a radial champagne glow.
- Draws a stylised high-fashion human silhouette using a single path.
- Adds a belt line and two trouser pleat lines.
- Accepts `styleType`, but does not use it; every outfit receives the same artwork.

Flutter reuse value:

- Suitable only as a branded empty/placeholder illustration or loading treatment.
- Can be recreated with `CustomPainter`.
- Must not be presented as a photograph of the user, a model wearing the selected garments, or virtual try-on.

#### `GarmentThumbnailArt`

Colour mapping:

| Primary colour input | Background direction | Accent direction |
|---|---|---|
| Onyx / Silk Black | Near-black | Dark grey |
| Ivory / Chalk | Dark grey-brown | Off-white |
| Sand / Champagne | Dark warm brown | Champagne primary |
| Slate | Blue-grey dark background | Muted slate |
| Other | Surface Container | Lavender secondary |

Category drawing:

- Upperwear: top/shirt silhouette.
- Bottomwear: trousers silhouette.
- Footwear: shoe silhouette plus sole.
- Outerwear: long jacket/coat silhouette plus centre line.
- Everything else, including Accessories and Custom: ring/circle motif intended to suggest a watch or accessory.

Flutter reuse value:

- Good fallback when a garment has no photo.
- The category/colour mapping can be ported to a Dart `CustomPainter`.
- It should be visually identified as a placeholder when used in place of a missing garment image.

### 11.4 Launcher icon

Reusable source files:

- `app/src/main/res/drawable/ic_launcher_background.xml`
- `app/src/main/res/drawable/ic_launcher_foreground.xml`
- `app/src/main/res/mipmap-anydpi-v26/ic_launcher.xml`
- `app/src/main/res/mipmap-anydpi-v26/ic_launcher_round.xml`
- Density-specific `ic_launcher.webp` and `ic_launcher_round.webp` files.

Design:

- Dark diagonal gradient background from `#1F1F22` through `#131315` to `#0B0B0C`.
- Champagne `#F1D5B0` line-art foreground.
- Foreground combines a hook-like top curve, a garment/body outline, a centre dot, and a horizontal crossbar.
- Adaptive icon also supplies the foreground as the monochrome layer.

These files are worth using as the design source for new Android/iOS icons. Android vector XML and WebP mipmaps are not drop-in Flutter assets; recreate or export the mark as platform icon PNGs and, if needed in UI, SVG/PDF/PNG.

### 11.5 Documentation screenshots and banner

Files:

- `docs/screenshots/banner.png` and `banner.svg`
- `docs/screenshots/screen_today.png` and `screen_today.svg`
- `docs/screenshots/screen_closet.png` and `screen_closet.svg`
- `docs/screenshots/screen_swipe.png` and `screen_swipe.svg`
- `docs/screenshots/screen_dna.png` and `screen_dna.svg`

Observed properties:

- The `.png` files are actually JPEG-encoded despite their extension.
- Banner raster: 1376 × 768.
- Screen raster files: 768 × 1376.
- SVGs contain editable text and simplified mockup layouts.

Reuse value:

- Useful as historical design/mockup references.
- The SVGs can inform layout, copy hierarchy, and iconography.
- They are not runtime garment assets and should not be treated as verified screenshots of the current Kotlin implementation.
- They contain the same demo profile, 42-piece count, weather, and percentage claims; do not reuse those values as real data.
- If used in Flutter documentation or marketing assets, rename/re-encode raster files honestly and update the branding/data.

### 11.6 Other resources

| Resource | Reuse assessment |
|---|---|
| `strings.xml` | Only `app_name = Styllo`; replace for SwipeWardrobe. |
| `themes.xml` | Minimal native theme; not needed by Flutter except as a reminder to configure native splash/status behaviour. |
| `colors.xml` | Contains default Android template purple/teal colours, not the Styllo palette. Do not migrate. |
| `backup_rules.xml` / `data_extraction_rules.xml` | Sample comments only; perform a fresh privacy review. |
| `proguard-rules.pro` | Generic comments only; no app-specific keep rules. |
| `.env.example` | Documents the intended Gemini-secret convention but contains no usable integration. Reuse the principle of secret injection, not the commented placeholder as configuration. |
| `metadata.json` | Identifies a desired server-side Gemini capability; it is not evidence of an implemented service. |
| README copy | Tagline, problem framing, feature concepts, and architecture intent are reusable. Performance, AI, weather, learning, and testing claims require verification before reuse. |
| Licence | README displays Apache 2.0 and the closing licence text, but no standalone `LICENSE` file was present in the inspected tree. Verify licensing before redistributing assets or code. |

### 11.7 Assets that do not exist

The source project contains:

- No `assets/` directory.
- No garment photographs.
- No human-model photographs.
- No brand font files.
- No Lottie/animation files.
- No product/brand image library.
- No weather icons beyond Material icons.
- No uploaded-user-image samples.

All seed `imageUrl` and `thumbnailUrl` values are empty. Any Flutter design requiring realistic garment/model imagery needs a separate, properly licensed asset source or user-provided images.

---

## 12. Behavioural defects and migration warnings

These should be treated as defects to fix, not behaviours to clone:

1. **Swap candidate contamination:** Upperwear appears in every swap category.
2. **Swap category fallback:** Any unrecognised category is written to the accessory slot.
3. **Undo is not undo:** It only changes the visible index and leaves DB feedback intact.
4. **Today occasion chips do not affect recommendations.**
5. **Create’s garment lock is decorative.**
6. **Weather and anti-repeat switches do not affect generation.**
7. **Fixed eligible-item count:** Create always says 37 eligible and five excluded.
8. **Fixed look count:** Today always says Look 01 of 05.
9. **Fixed wardrobe count in Swipe:** The header always says 42 items.
10. **Profile metrics are stale constants:** `totalPieces` and `wardrobeUtilization` do not update after CRUD or wearing.
11. **DNA metrics are duplicated constants:** The screen does not read the profile’s score fields.
12. **Wear date is misrepresented:** Every history row says “Worn Today”.
13. **Outfit copy mismatch:** Fixed titles/rationales can describe garments that were not selected.
14. **Invalid outfit fallback:** Missing core categories can cause the same or unrelated garment to fill multiple slots.
15. **Dangling outfit references:** Deleting a garment does not update/delete outfits that reference it.
16. **No garment editing UI:** Repository update capability is unreachable.
17. **No saved outfit UI:** Repository/ViewModel saved flow is unreachable.
18. **Toast locality:** Global messages are only rendered on Today.
19. **Generation/navigation race:** Create navigates to the deck immediately while generation continues asynchronously.
20. **Seed resurrection risk:** A wardrobe containing only archived items can trigger demo seeding again.
21. **No ownership enforcement:** `userId` is stored, but most DAO queries do not filter by it.
22. **Destructive migration fallback:** Room is configured to fall back to destructive migration.
23. **Stale tests:** The screenshot test does not compile against the named current symbols, and the Robolectric app-name expectation conflicts with resources.
24. **Brand/name inconsistency:** Styllo, SwipeWardrobe, `com.example`, and the AI Studio application ID coexist.
25. **Outerwear orphaning:** Outerwear can be catalogued and favourited but cannot occupy an outfit slot or be swapped.

---

## 13. Recommended Flutter mapping

| Kotlin source | Flutter migration treatment |
|---|---|
| `MainActivity` + `StylloApp` | Flutter app root with central router, app-level theme, authentication/route guards, and global feedback handling. |
| `AppTab` | Bottom-navigation destinations, expanded/reorganised according to the approved SwipeWardrobe information architecture rather than forced into the same five combined screens. |
| `StylloTopBar` | Shared app bar/brand header with dynamic user avatar and subscription state. |
| `StylloBottomBar` | Shared bottom navigation with selected-state styling and platform-safe insets. |
| `StylloViewModel` | Feature controllers/state providers; do not recreate one monolithic ViewModel for the entire production app. |
| Room entities | Dart models plus local database tables and remote Supabase tables with user ownership, relationships, and migrations. |
| Denormalised outfit garment names | Keep a display snapshot if desired, but also maintain valid garment IDs/references and handle deleted garments. |
| `StylloRepository` | Separate wardrobe, outfit, profile, interaction, and subscription repositories/services. |
| `StylingRecommendationEngine` concepts | Pure Dart recommendation service using actual garment attributes, valid category slots, exclusions, must-include items, user preferences, history, season, and weather when genuinely available. |
| Fixed harmony percentage | Do **not** carry forward as a factual score. If a ranking value is needed internally, keep it internal or explain it as a ranking, not AI confidence. |
| Fixed rationales | Generate explanations from selected garments’ actual colours, categories, style tags, season, and occasion. |
| `EditorialHeroArt` | Optional branded placeholder/empty-state art only. |
| `GarmentThumbnailArt` | Photo-missing fallback via `CustomPainter` or generated placeholder. |
| Seed wardrobe | Test fixture or opt-in sample wardrobe, clearly separated from a real user’s data. |
| Local subscription toggle | Replace with real billing/entitlement state; when billing is unconfigured, show an honest unavailable/configuration state rather than toggling Pro locally as a purchase. |
| Canned chat | Replace with a secure server-side AI endpoint; when unconfigured, disable or clearly mark the assistant unavailable instead of simulating replies. |
| Static weather | Replace with a configured weather provider and manual-location fallback; otherwise show unavailable, never fixed live-looking weather. |

---

## 14. Source file map

| Concern | Source files |
|---|---|
| App entry and shell | `app/src/main/java/com/example/MainActivity.kt` |
| Global state/actions | `app/src/main/java/com/example/ui/StylloViewModel.kt` |
| Repository and seed | `app/src/main/java/com/example/data/repository/StylloRepository.kt` |
| Recommendation logic | `app/src/main/java/com/example/engine/StylingRecommendationEngine.kt` |
| Wardrobe model | `app/src/main/java/com/example/data/model/WardrobeItem.kt` |
| Outfit model | `app/src/main/java/com/example/data/model/Outfit.kt` |
| Profile model | `app/src/main/java/com/example/data/model/UserProfile.kt` |
| Wardrobe persistence | `app/src/main/java/com/example/data/local/WardrobeDao.kt` |
| Outfit persistence | `app/src/main/java/com/example/data/local/OutfitDao.kt` |
| User persistence | `app/src/main/java/com/example/data/local/UserDao.kt` |
| Database definition | `app/src/main/java/com/example/data/local/StylloDatabase.kt` |
| Today UI | `app/src/main/java/com/example/ui/screens/TodayScreen.kt` |
| Closet UI | `app/src/main/java/com/example/ui/screens/ClosetScreen.kt` |
| Create UI | `app/src/main/java/com/example/ui/screens/CreateOutfitScreen.kt` |
| Swipe UI | `app/src/main/java/com/example/ui/screens/SwipeDeckScreen.kt` |
| Stylist/DNA/profile UI | `app/src/main/java/com/example/ui/screens/StylistDnaScreen.kt` |
| Procedural art | `app/src/main/java/com/example/ui/components/LocalFashionArt.kt` |
| Top/bottom bars | `app/src/main/java/com/example/ui/components/StylloNavBars.kt` |
| Colours | `app/src/main/java/com/example/ui/theme/Color.kt` |
| Theme | `app/src/main/java/com/example/ui/theme/Theme.kt` |
| Typography | `app/src/main/java/com/example/ui/theme/Type.kt` |
| Manifest | `app/src/main/AndroidManifest.xml` |
| Build configuration | `app/build.gradle.kts`, `build.gradle.kts`, `settings.gradle.kts`, `gradle/libs.versions.toml`, `gradle.properties`, `gradle/wrapper/gradle-wrapper.properties` |

---

## 15. Bottom line for implementation

Preserve the Kotlin app’s useful product skeleton—wardrobe catalogue, filtering, local persistence, outfit generation from owned garments, swipe feedback, saving, wearing, wear counts, and garment swapping.

Do **not** preserve as real functionality:

- Aman’s demo identity or Pro entitlement.
- The fixed 22°C weather.
- The 90/84/72/38 Style DNA as measured analytics.
- The 78% utilisation as a calculated result.
- Fixed harmony/match percentages.
- Fixed outfit titles and rationales that may not match selected garments.
- Canned AI Stylist answers.
- The manual form’s “AI Clothing Analysis” claim.
- The local subscription toggle as a purchase mechanism.
- Procedural silhouettes as garment/model imagery.

Those areas require real Flutter implementations, secure configured services, or explicit unavailable states.
