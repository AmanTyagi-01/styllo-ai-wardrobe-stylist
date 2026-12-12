// Run with: flutter test (package:test is re-exported via flutter_test in the app pubspec)
import 'package:test/test.dart';

import 'package:swipewardrobe/core/data/local_store.dart';
import 'package:swipewardrobe/core/models/garment.dart';
import 'package:swipewardrobe/core/models/outfit.dart';
import 'package:swipewardrobe/core/models/user_preferences.dart';

Garment _garment(String id, String name) {
  final stamp = DateTime.utc(2026, 1, 1);
  return Garment(
    id: id,
    name: name,
    category: GarmentCategory.tops,
    primaryColor: 'ivory',
    createdAt: stamp,
    updatedAt: stamp,
  );
}

void main() {
  group('InMemoryLocalStore', () {
    test('read returns null for missing keys and round-trips writes',
        () async {
      final store = InMemoryLocalStore();
      expect(await store.read('k'), isNull);
      await store.write('k', 'v');
      expect(await store.read('k'), 'v');
      await store.delete('k');
      expect(await store.read('k'), isNull);
    });
  });

  group('WardrobeRepository', () {
    test('garments round-trip through a fresh repository instance',
        () async {
      final store = InMemoryLocalStore();
      final repo = WardrobeRepository(store);
      await repo.saveGarment(_garment('g1', 'Ivory Blouse'));
      await repo.saveGarment(_garment('g2', 'Camel Sweater'));

      // A new repository over the same store sees the same data,
      // proving it was actually persisted as JSON.
      final reloaded = await WardrobeRepository(store).loadGarments();
      expect(reloaded.map((g) => g.id), ['g1', 'g2']);
      expect(reloaded.first, _garment('g1', 'Ivory Blouse'));
    });

    test('saveGarment replaces an existing garment with the same id',
        () async {
      final repo = WardrobeRepository(InMemoryLocalStore());
      await repo.saveGarment(_garment('g1', 'Old Name'));
      await repo.saveGarment(_garment('g1', 'New Name'));
      final garments = await repo.loadGarments();
      expect(garments, hasLength(1));
      expect(garments.single.name, 'New Name');
    });

    test('empty store loads empty collections and default preferences',
        () async {
      final repo = WardrobeRepository(InMemoryLocalStore());
      expect(await repo.loadGarments(), isEmpty);
      expect(await repo.loadOutfits(), isEmpty);
      expect(await repo.loadSwipes(), isEmpty);
      expect(await repo.loadPreferences(), const UserPreferences());
    });

    test('preferences round-trip', () async {
      final store = InMemoryLocalStore();
      const prefs = UserPreferences(
        displayName: 'Tyagi',
        favoriteColors: ['ivory', 'camel'],
        themeMode: UserPreferences.themeDark,
        notificationsEnabled: false,
      );
      await WardrobeRepository(store).savePreferences(prefs);
      expect(await WardrobeRepository(store).loadPreferences(), prefs);
    });

    test('deleting a garment removes its id from stored outfits',
        () async {
      final repo = WardrobeRepository(InMemoryLocalStore());
      await repo.saveGarment(_garment('g1', 'Ivory Blouse'));
      await repo.saveGarment(_garment('g2', 'Camel Sweater'));
      await repo.saveOutfit(Outfit(
        id: 'o1',
        title: 'Test outfit',
        garmentIds: const ['g1', 'g2'],
        createdAt: DateTime.utc(2026, 1, 2),
      ));

      await repo.deleteGarment('g1');

      expect((await repo.loadGarments()).map((g) => g.id), ['g2']);
      final outfits = await repo.loadOutfits();
      expect(outfits.single.garmentIds, ['g2'],
          reason: 'no dangling garment reference may remain');
    });

    test('deleteOutfit removes only that outfit', () async {
      final repo = WardrobeRepository(InMemoryLocalStore());
      final stamp = DateTime.utc(2026, 1, 2);
      await repo.saveOutfit(Outfit(
          id: 'o1', title: 'One', garmentIds: const [], createdAt: stamp));
      await repo.saveOutfit(Outfit(
          id: 'o2', title: 'Two', garmentIds: const [], createdAt: stamp));
      await repo.deleteOutfit('o1');
      expect((await repo.loadOutfits()).map((o) => o.id), ['o2']);
    });

    test('recordSwipe appends to the swipe log in order', () async {
      final repo = WardrobeRepository(InMemoryLocalStore());
      final t1 = DateTime.utc(2026, 2, 1, 10);
      final t2 = DateTime.utc(2026, 2, 1, 11);
      await repo.recordSwipe('o1', SwipeDirection.right, timestamp: t1);
      await repo.recordSwipe('o2', SwipeDirection.left, timestamp: t2);

      final swipes = await repo.loadSwipes();
      expect(swipes, hasLength(2));
      expect(swipes[0],
          SwipeRecord(outfitId: 'o1', direction: SwipeDirection.right, timestamp: t1));
      expect(swipes[1],
          SwipeRecord(outfitId: 'o2', direction: SwipeDirection.left, timestamp: t2));
    });
  });
}
