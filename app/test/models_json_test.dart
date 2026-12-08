// Run with: flutter test (package:test is re-exported via flutter_test in the app pubspec)
import 'dart:convert';

import 'package:test/test.dart';

import 'package:swipewardrobe/core/models/garment.dart';
import 'package:swipewardrobe/core/models/outfit.dart';
import 'package:swipewardrobe/core/models/user_preferences.dart';

void main() {
  group('Garment JSON', () {
    test('round-trips through JSON without losing data', () {
      final garment = Garment(
        id: 'g1',
        name: 'Heavy Black Hoodie',
        category: GarmentCategory.tops,
        primaryColor: 'black',
        secondaryColors: <String>['grey'],
        pattern: 'solid',
        material: 'cotton fleece',
        seasons: <String>['winter', 'autumn'],
        occasions: <String>['casual'],
        styleTags: <String>['streetwear'],
        brand: 'Example Brand',
        imagePath: '/photos/hoodie.jpg',
        notes: 'Slightly oversized',
        wearCount: 7,
        isFavorite: true,
        isArchived: false,
        createdAt: DateTime.utc(2026, 1, 2, 3, 4, 5),
        updatedAt: DateTime.utc(2026, 2, 3, 4, 5, 6),
      );

      final decoded = Garment.fromJson(
        jsonDecode(jsonEncode(garment.toJson())) as Map<String, Object?>,
      );
      expect(decoded, equals(garment));
      expect(decoded.hashCode, garment.hashCode);
    });

    test('unknown category names fall back to other', () {
      final decoded = Garment.fromJson(<String, Object?>{
        'id': 'g2',
        'name': 'Mystery Item',
        'category': 'hovercraft',
        'primaryColor': 'clear',
        'createdAt': '2026-01-01T00:00:00.000Z',
        'updatedAt': '2026-01-01T00:00:00.000Z',
      });
      expect(decoded.category, GarmentCategory.other);
    });

    test('copyWith can clear the nullable imagePath', () {
      final garment = Garment(
        id: 'g3',
        name: 'Tee',
        category: GarmentCategory.tshirts,
        primaryColor: 'white',
        imagePath: '/photos/tee.jpg',
        createdAt: DateTime.utc(2026, 1, 1),
        updatedAt: DateTime.utc(2026, 1, 1),
      );
      expect(garment.copyWith().imagePath, '/photos/tee.jpg');
      expect(garment.copyWith(imagePath: null).imagePath, isNull);
      expect(garment.copyWith(name: 'V-Neck Tee').name, 'V-Neck Tee');
    });
  });

  group('Outfit JSON', () {
    test('round-trips through JSON, including a worn date', () {
      final outfit = Outfit(
        id: 'o1',
        title: 'Ivory tee with beige trousers',
        garmentIds: <String>['g1', 'g2', 'g3'],
        occasion: 'casual',
        style: 'minimal',
        rationale: 'Ivory and beige are both warm neutrals.',
        isLiked: true,
        isSaved: true,
        isWorn: true,
        wornDate: DateTime.utc(2026, 3, 4),
        createdAt: DateTime.utc(2026, 3, 1, 9, 30),
      );

      final decoded = Outfit.fromJson(
        jsonDecode(jsonEncode(outfit.toJson())) as Map<String, Object?>,
      );
      expect(decoded, equals(outfit));
      expect(decoded.wornDate, DateTime.utc(2026, 3, 4));
    });

    test('an unworn outfit round-trips with a null worn date', () {
      final outfit = Outfit(
        id: 'o2',
        title: 'Draft outfit',
        garmentIds: <String>['g1'],
        createdAt: DateTime.utc(2026, 3, 1),
      );
      final decoded = Outfit.fromJson(
        jsonDecode(jsonEncode(outfit.toJson())) as Map<String, Object?>,
      );
      expect(decoded, equals(outfit));
      expect(decoded.wornDate, isNull);
      expect(decoded.isLiked, isFalse);
    });

    test('copyWith can clear the worn date', () {
      final outfit = Outfit(
        id: 'o3',
        title: 'Worn outfit',
        garmentIds: <String>['g1'],
        isWorn: true,
        wornDate: DateTime.utc(2026, 3, 4),
        createdAt: DateTime.utc(2026, 3, 1),
      );
      expect(outfit.copyWith().wornDate, DateTime.utc(2026, 3, 4));
      expect(outfit.copyWith(wornDate: null).wornDate, isNull);
    });
  });

  group('UserPreferences JSON', () {
    test('round-trips through JSON without losing data', () {
      const prefs = UserPreferences(
        displayName: 'Tyagi',
        preferredStyles: <String>['minimal', 'streetwear'],
        favoriteColors: <String>['black', 'ivory'],
        preferredFit: 'relaxed',
        themeMode: UserPreferences.themeDark,
        notificationsEnabled: false,
        isPro: true,
      );

      final decoded = UserPreferences.fromJson(
        jsonDecode(jsonEncode(prefs.toJson())) as Map<String, Object?>,
      );
      expect(decoded, equals(prefs));
      expect(decoded.themeMode, 'dark');
    });

    test('defaults are sane and an invalid theme falls back to system', () {
      const defaults = UserPreferences();
      expect(defaults.themeMode, UserPreferences.themeSystem);
      expect(defaults.notificationsEnabled, isTrue);
      expect(defaults.isPro, isFalse);

      final decoded = UserPreferences.fromJson(<String, Object?>{
        'themeMode': 'rainbow',
      });
      expect(decoded.themeMode, UserPreferences.themeSystem);
    });
  });
}
