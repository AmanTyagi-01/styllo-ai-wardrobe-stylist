/// On-device persistence for SwipeWardrobe.
///
/// [LocalStore] is a minimal string key/value abstraction so the
/// repository below can run against real device storage in the app
/// (e.g. a file- or preferences-backed implementation) and against
/// [InMemoryLocalStore] in tests and previews.
///
/// [WardrobeRepository] stores the user's garments, outfits,
/// preferences and swipe log as JSON documents built from the models'
/// `toJson`/`fromJson`. Everything is asynchronous to match real
/// storage APIs.
///
/// Pure Dart — only `dart:async` and `dart:convert`.
library;

import 'dart:async';
import 'dart:convert';

import '../models/garment.dart';
import '../models/outfit.dart';
import '../models/user_preferences.dart';

/// Minimal asynchronous string key/value storage.
abstract interface class LocalStore {
  /// Returns the value stored under [key], or null when absent.
  Future<String?> read(String key);

  /// Stores [value] under [key], replacing any previous value.
  Future<void> write(String key, String value);

  /// Removes the value stored under [key], if any.
  Future<void> delete(String key);
}

/// A [LocalStore] backed by an in-memory map.
///
/// Intended for unit tests, widget previews and first-run demos.
/// Data is lost when the process ends — it must never be presented
/// to users as durable storage.
class InMemoryLocalStore implements LocalStore {
  InMemoryLocalStore([Map<String, String>? seed])
      : _data = Map<String, String>.of(seed ?? const <String, String>{});

  final Map<String, String> _data;

  @override
  Future<String?> read(String key) async => _data[key];

  @override
  Future<void> write(String key, String value) async {
    _data[key] = value;
  }

  @override
  Future<void> delete(String key) async {
    _data.remove(key);
  }
}

/// Direction of a Discover swipe.
enum SwipeDirection {
  /// Swiped left — the user passed on the outfit.
  left,

  /// Swiped right — the user liked the outfit.
  right;

  /// Parses a direction from its JSON name, defaulting to
  /// [SwipeDirection.left] for unrecognised values.
  static SwipeDirection fromName(String? name) =>
      name == right.name ? right : left;
}

/// One recorded swipe on an outfit in Discover.
class SwipeRecord {
  const SwipeRecord({
    required this.outfitId,
    required this.direction,
    required this.timestamp,
  });

  /// The outfit that was swiped on.
  final String outfitId;

  /// Whether the user liked ([SwipeDirection.right]) or passed
  /// ([SwipeDirection.left]).
  final SwipeDirection direction;

  /// When the swipe happened.
  final DateTime timestamp;

  Map<String, Object?> toJson() => <String, Object?>{
        'outfitId': outfitId,
        'direction': direction.name,
        'timestamp': timestamp.toIso8601String(),
      };

  factory SwipeRecord.fromJson(Map<String, Object?> json) {
    return SwipeRecord(
      outfitId: json['outfitId'] as String? ?? '',
      direction: SwipeDirection.fromName(json['direction'] as String?),
      timestamp: DateTime.tryParse(json['timestamp'] as String? ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SwipeRecord &&
          outfitId == other.outfitId &&
          direction == other.direction &&
          timestamp == other.timestamp;

  @override
  int get hashCode => Object.hash(outfitId, direction, timestamp);

  @override
  String toString() =>
      'SwipeRecord($outfitId, ${direction.name}, $timestamp)';
}

/// Persists the user's wardrobe data on top of a [LocalStore].
///
/// Each collection is stored as one JSON document under a fixed key.
/// The repository is deliberately simple and synchronous-looking: it
/// loads a collection, mutates it, and writes it back. That is the
/// right trade-off for a single-user on-device wardrobe.
class WardrobeRepository {
  WardrobeRepository(this._store);

  final LocalStore _store;

  /// Storage keys (versioned so a future format change can migrate).
  static const String garmentsKey = 'swipewardrobe.v1.garments';
  static const String outfitsKey = 'swipewardrobe.v1.outfits';
  static const String preferencesKey = 'swipewardrobe.v1.preferences';
  static const String swipesKey = 'swipewardrobe.v1.swipes';

  // ---------------------------------------------------------------------------
  // Garments
  // ---------------------------------------------------------------------------

  /// All stored garments, in the order they were first saved.
  /// Returns an empty list when nothing has been stored yet.
  Future<List<Garment>> loadGarments() async {
    final raw = await _store.read(garmentsKey);
    if (raw == null || raw.isEmpty) return <Garment>[];
    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .map((e) => Garment.fromJson((e as Map).cast<String, Object?>()))
        .toList();
  }

  /// Inserts [garment], or replaces the stored garment with the
  /// same id.
  Future<void> saveGarment(Garment garment) async {
    final garments = await loadGarments();
    final index = garments.indexWhere((g) => g.id == garment.id);
    if (index >= 0) {
      garments[index] = garment;
    } else {
      garments.add(garment);
    }
    await _writeGarments(garments);
  }

  /// Removes the garment with [garmentId].
  ///
  /// The id is also removed from every stored outfit's garment list.
  /// (The original Kotlin app left dangling garment ids inside
  /// outfits after a garment was deleted; this repository fixes
  /// that bug.)
  Future<void> deleteGarment(String garmentId) async {
    final garments = await loadGarments();
    garments.removeWhere((g) => g.id == garmentId);
    await _writeGarments(garments);

    final outfits = await loadOutfits();
    var outfitsChanged = false;
    for (var i = 0; i < outfits.length; i++) {
      final outfit = outfits[i];
      if (outfit.garmentIds.contains(garmentId)) {
        outfits[i] = outfit.copyWith(
          garmentIds:
              outfit.garmentIds.where((id) => id != garmentId).toList(),
        );
        outfitsChanged = true;
      }
    }
    if (outfitsChanged) await _writeOutfits(outfits);
  }

  // ---------------------------------------------------------------------------
  // Outfits
  // ---------------------------------------------------------------------------

  /// All stored outfits, in the order they were first saved.
  Future<List<Outfit>> loadOutfits() async {
    final raw = await _store.read(outfitsKey);
    if (raw == null || raw.isEmpty) return <Outfit>[];
    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .map((e) => Outfit.fromJson((e as Map).cast<String, Object?>()))
        .toList();
  }

  /// Inserts [outfit], or replaces the stored outfit with the
  /// same id.
  Future<void> saveOutfit(Outfit outfit) async {
    final outfits = await loadOutfits();
    final index = outfits.indexWhere((o) => o.id == outfit.id);
    if (index >= 0) {
      outfits[index] = outfit;
    } else {
      outfits.add(outfit);
    }
    await _writeOutfits(outfits);
  }

  /// Removes the outfit with [outfitId].
  Future<void> deleteOutfit(String outfitId) async {
    final outfits = await loadOutfits();
    outfits.removeWhere((o) => o.id == outfitId);
    await _writeOutfits(outfits);
  }

  // ---------------------------------------------------------------------------
  // Preferences
  // ---------------------------------------------------------------------------

  /// The stored preferences, or a default [UserPreferences] when the
  /// user has never saved any.
  Future<UserPreferences> loadPreferences() async {
    final raw = await _store.read(preferencesKey);
    if (raw == null || raw.isEmpty) return const UserPreferences();
    final decoded = jsonDecode(raw) as Map<dynamic, dynamic>;
    return UserPreferences.fromJson(decoded.cast<String, Object?>());
  }

  /// Replaces the stored preferences.
  Future<void> savePreferences(UserPreferences preferences) async {
    await _store.write(preferencesKey, jsonEncode(preferences.toJson()));
  }

  // ---------------------------------------------------------------------------
  // Swipe log
  // ---------------------------------------------------------------------------

  /// Every recorded swipe, oldest first.
  Future<List<SwipeRecord>> loadSwipes() async {
    final raw = await _store.read(swipesKey);
    if (raw == null || raw.isEmpty) return <SwipeRecord>[];
    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .map((e) => SwipeRecord.fromJson((e as Map).cast<String, Object?>()))
        .toList();
  }

  /// Appends a swipe on [outfitId] in [direction] to the log.
  ///
  /// [timestamp] defaults to now; tests can pass a fixed value.
  Future<void> recordSwipe(
    String outfitId,
    SwipeDirection direction, {
    DateTime? timestamp,
  }) async {
    final swipes = await loadSwipes();
    swipes.add(SwipeRecord(
      outfitId: outfitId,
      direction: direction,
      timestamp: timestamp ?? DateTime.now(),
    ));
    await _store.write(
      swipesKey,
      jsonEncode(swipes.map((s) => s.toJson()).toList()),
    );
  }

  // ---------------------------------------------------------------------------
  // Internals
  // ---------------------------------------------------------------------------

  Future<void> _writeGarments(List<Garment> garments) async {
    await _store.write(
      garmentsKey,
      jsonEncode(garments.map((g) => g.toJson()).toList()),
    );
  }

  Future<void> _writeOutfits(List<Outfit> outfits) async {
    await _store.write(
      outfitsKey,
      jsonEncode(outfits.map((o) => o.toJson()).toList()),
    );
  }
}
