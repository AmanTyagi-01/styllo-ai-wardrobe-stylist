/// Central application state for SwipeWardrobe.
///
/// [AppState] is the single source of truth the UI listens to. It owns
/// the loaded garments, outfits and preferences, delegates all
/// persistence to [WardrobeRepository], and delegates outfit building
/// to the rule-based [RecommendationEngine]. Every mutation persists
/// first and then reloads + notifies, so the UI can never drift from
/// what is stored on the device.
library;

import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';

import '../core/data/local_store.dart';
import '../core/data/sample_wardrobe.dart';
import '../core/logic/recommendation_engine.dart';
import '../core/models/garment.dart';
import '../core/models/outfit.dart';
import '../core/models/user_preferences.dart';

/// Builds a persistable [Outfit] from an engine [OutfitSuggestion].
///
/// The title is assembled from the actual garment names; the rationale
/// is the engine's plain-language explanation. No scores are invented.
Outfit outfitFromSuggestion(
  OutfitSuggestion suggestion, {
  String occasion = '',
  String style = '',
}) {
  final title = suggestion.garments.isEmpty
      ? 'Curated outfit'
      : suggestion.garments.map((g) => g.name).join(' + ');
  return Outfit(
    id: 'outfit-${DateTime.now().microsecondsSinceEpoch}',
    title: title,
    garmentIds: suggestion.garmentIds,
    occasion: occasion,
    style: style,
    rationale: suggestion.rationale,
    createdAt: DateTime.now(),
  );
}

/// Observable app state backed by a [WardrobeRepository].
class AppState extends ChangeNotifier {
  AppState(this.repository);

  /// Persistence layer for garments, outfits, preferences and swipes.
  final WardrobeRepository repository;

  /// True once [init] has loaded the stored data.
  bool isReady = false;

  /// All garments, including archived ones.
  List<Garment> garments = <Garment>[];

  /// Garments the user can actually wear and see in normal views.
  List<Garment> get activeGarments =>
      garments.where((g) => !g.isArchived).toList();

  /// All stored outfits.
  List<Outfit> outfits = <Outfit>[];

  /// Outfits the user saved to their collection.
  List<Outfit> get savedOutfits =>
      outfits.where((o) => o.isSaved).toList();

  /// Outfits the user has actually worn.
  List<Outfit> get wornOutfits => outfits.where((o) => o.isWorn).toList();

  /// Outfits the user liked (swiped right / hearted).
  List<Outfit> get likedOutfits =>
      outfits.where((o) => o.isLiked).toList();

  /// The user's profile and preferences.
  UserPreferences preferences = const UserPreferences();

  /// True while any of the built-in sample garments are present.
  /// Sample content is always labelled as such in the UI and can be
  /// removed in one tap via [clearSampleData].
  bool get usingSampleData => garments.any(isSampleGarment);

  /// True once the user has finished onboarding (or already has data).
  bool get hasOnboarded =>
      preferences.displayName.isNotEmpty || garments.isNotEmpty;

  // ---------------------------------------------------------------------------
  // Lifecycle
  // ---------------------------------------------------------------------------

  /// Loads garments, outfits and preferences from the repository.
  Future<void> init() async {
    garments = await repository.loadGarments();
    outfits = await repository.loadOutfits();
    preferences = await repository.loadPreferences();
    isReady = true;
    notifyListeners();
  }

  /// Reloads every collection from the repository and notifies.
  Future<void> _reload() async {
    garments = await repository.loadGarments();
    outfits = await repository.loadOutfits();
    preferences = await repository.loadPreferences();
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // Onboarding & sample data
  // ---------------------------------------------------------------------------

  /// Records the user's name at the end of onboarding.
  Future<void> completeOnboarding(String name) async {
    await updatePreferences(preferences.copyWith(displayName: name));
  }

  // ---------------------------------------------------------------------------
  // Local account (Stitch screens 07–13)
  //
  // A real on-device account: the password is stored only as a salted
  // SHA-256 hash, sign-in verifies against it, and the session persists.
  // Cloud accounts via Supabase replace this once configured — sign-in
  // is never faked.
  // ---------------------------------------------------------------------------

  /// True when a local account exists on this device.
  bool get hasAccount => preferences.email.isNotEmpty;

  static String _hashPassword(String email, String password) => sha256
      .convert(utf8.encode('${email.toLowerCase()}::swipewardrobe::$password'))
      .toString();

  /// Creates a local account and starts a session.
  /// Returns false for an invalid email or a password under 6 chars.
  Future<bool> signUpLocal({
    required String name,
    required String email,
    required String password,
  }) async {
    final cleanEmail = email.trim().toLowerCase();
    if (!cleanEmail.contains('@') || password.length < 6) return false;
    await updatePreferences(preferences.copyWith(
      displayName:
          name.trim().isEmpty ? preferences.displayName : name.trim(),
      email: cleanEmail,
      passwordHash: _hashPassword(cleanEmail, password),
      signedIn: true,
      isGuest: false,
    ));
    return true;
  }

  /// Verifies credentials against the stored hash and starts a
  /// session. Returns false when the account does not exist or the
  /// password does not match.
  Future<bool> signInLocal(String email, String password) async {
    final cleanEmail = email.trim().toLowerCase();
    if (!hasAccount || cleanEmail != preferences.email) return false;
    if (_hashPassword(cleanEmail, password) != preferences.passwordHash) {
      return false;
    }
    await updatePreferences(
        preferences.copyWith(signedIn: true, isGuest: false));
    return true;
  }

  /// Ends the current session. The account and data stay on the device.
  Future<void> signOut() async {
    await updatePreferences(preferences.copyWith(signedIn: false));
  }

  /// Marks the session as a guest session (no account, local mode).
  Future<void> continueAsGuest() async {
    await updatePreferences(preferences.copyWith(isGuest: true));
  }

  /// Resets the local account password (this device only — there is
  /// no email server in local mode, so the reset flow is honest about
  /// happening on-device). Returns false when the email does not
  /// match the account or the password is too short.
  Future<bool> resetLocalPassword(String email, String newPassword) async {
    final cleanEmail = email.trim().toLowerCase();
    if (!hasAccount || cleanEmail != preferences.email) return false;
    if (newPassword.length < 6) return false;
    await updatePreferences(preferences.copyWith(
      passwordHash: _hashPassword(cleanEmail, newPassword),
      signedIn: true,
      isGuest: false,
    ));
    return true;
  }

  /// Adds the optional sample starter wardrobe (only garments that are
  /// not already present), so the user can explore the app before
  /// photographing their own clothes.
  Future<void> loadSampleWardrobe() async {
    final existingIds = garments.map((g) => g.id).toSet();
    for (final garment in sampleWardrobe()) {
      if (!existingIds.contains(garment.id)) {
        await repository.saveGarment(garment);
      }
    }
    await _reload();
  }

  /// Removes every sample garment in one go.
  Future<void> clearSampleData() async {
    for (final garment in garments.where(isSampleGarment).toList()) {
      await repository.deleteGarment(garment.id);
    }
    await _reload();
  }

  // ---------------------------------------------------------------------------
  // Garments
  // ---------------------------------------------------------------------------

  /// Persists a new garment and refreshes state.
  Future<void> addGarment(Garment garment) async {
    await repository.saveGarment(garment);
    await _reload();
  }

  /// Persists an edited garment and refreshes state.
  Future<void> updateGarment(Garment garment) async {
    await repository.saveGarment(garment);
    await _reload();
  }

  /// Deletes a garment (the repository also removes its id from any
  /// outfits that referenced it).
  Future<void> deleteGarment(String id) async {
    await repository.deleteGarment(id);
    await _reload();
  }

  /// Flips the favourite flag on a garment.
  Future<void> toggleGarmentFavorite(String id) async {
    final garment = garmentById(id);
    if (garment == null) return;
    await repository.saveGarment(garment.copyWith(
      isFavorite: !garment.isFavorite,
      updatedAt: DateTime.now(),
    ));
    await _reload();
  }

  // ---------------------------------------------------------------------------
  // Outfits
  // ---------------------------------------------------------------------------

  /// Persists an outfit (insert or replace) and refreshes state.
  Future<void> saveOutfit(Outfit outfit) async {
    await repository.saveOutfit(outfit);
    await _reload();
  }

  /// Deletes an outfit.
  Future<void> deleteOutfit(String id) async {
    await repository.deleteOutfit(id);
    await _reload();
  }

  /// Updates any combination of the liked / disliked / saved flags on
  /// an outfit, leaving the others untouched.
  Future<void> setOutfitFlags(
    String id, {
    bool? liked,
    bool? disliked,
    bool? saved,
  }) async {
    final outfit = _outfitById(id);
    if (outfit == null) return;
    await repository.saveOutfit(outfit.copyWith(
      isLiked: liked ?? outfit.isLiked,
      isDisliked: disliked ?? outfit.isDisliked,
      isSaved: saved ?? outfit.isSaved,
    ));
    await _reload();
  }

  /// Marks an outfit as worn today and increments the wear count of
  /// every garment in it.
  Future<void> markOutfitWorn(String id) async {
    final outfit = _outfitById(id);
    if (outfit == null) return;
    final now = DateTime.now();
    await repository.saveOutfit(outfit.copyWith(isWorn: true, wornDate: now));
    for (final garmentId in outfit.garmentIds) {
      final garment = garmentById(garmentId);
      if (garment != null) {
        await repository.saveGarment(garment.copyWith(
          wearCount: garment.wearCount + 1,
          updatedAt: now,
        ));
      }
    }
    await _reload();
  }

  /// Appends a Discover swipe to the persistent swipe log.
  Future<void> recordSwipe(
    String outfitId,
    SwipeDirection direction, {
    String? outfitTitle,
  }) async {
    await repository.recordSwipe(outfitId, direction);
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // Recommendations
  // ---------------------------------------------------------------------------

  /// Outfit suggestions built from the user's actual (non-archived)
  /// garments. Combinations identical to already-stored outfits are
  /// passed as `recentlyShown` so the deck does not immediately repeat
  /// itself.
  List<OutfitSuggestion> suggestions({
    String? occasion,
    String? season,
    Set<String> excludedIds = const <String>{},
    Set<String> mustIncludeIds = const <String>{},
    int? seed,
    int limit = 10,
  }) {
    final recentlyShown =
        outfits.map((o) => o.garmentIds.toSet()).toSet();
    return const RecommendationEngine().recommend(
      activeGarments,
      occasion: occasion,
      season: season,
      excludedGarmentIds: excludedIds,
      mustIncludeIds: mustIncludeIds,
      recentlyShown: recentlyShown,
      limit: limit,
      seed: seed,
    );
  }

  // ---------------------------------------------------------------------------
  // Lookups
  // ---------------------------------------------------------------------------

  /// The garment with [id], or null when it no longer exists.
  Garment? garmentById(String id) {
    for (final garment in garments) {
      if (garment.id == id) return garment;
    }
    return null;
  }

  Outfit? _outfitById(String id) {
    for (final outfit in outfits) {
      if (outfit.id == id) return outfit;
    }
    return null;
  }

  // ---------------------------------------------------------------------------
  // Preferences & data management
  // ---------------------------------------------------------------------------

  /// Replaces and persists the user's preferences.
  Future<void> updatePreferences(UserPreferences p) async {
    preferences = p;
    await repository.savePreferences(p);
    notifyListeners();
  }

  /// Permanently deletes all locally stored garments and outfits and
  /// resets preferences to defaults.
  Future<void> eraseAllLocalData() async {
    for (final garment in List<Garment>.of(garments)) {
      await repository.deleteGarment(garment.id);
    }
    for (final outfit in List<Outfit>.of(outfits)) {
      await repository.deleteOutfit(outfit.id);
    }
    await repository.savePreferences(const UserPreferences());
    await _reload();
  }
}
