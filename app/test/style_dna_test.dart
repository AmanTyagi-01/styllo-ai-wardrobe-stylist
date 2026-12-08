// Run with: flutter test (package:test is re-exported via flutter_test in the app pubspec)
import 'package:test/test.dart';

import 'package:swipewardrobe/core/logic/style_dna.dart';
import 'package:swipewardrobe/core/models/garment.dart';
import 'package:swipewardrobe/core/models/outfit.dart';

Garment _garment(
  String id,
  GarmentCategory category,
  String color, {
  int wearCount = 0,
}) {
  final stamp = DateTime.utc(2026, 1, 1);
  return Garment(
    id: id,
    name: 'Garment $id',
    category: category,
    primaryColor: color,
    wearCount: wearCount,
    createdAt: stamp,
    updatedAt: stamp,
  );
}

Outfit _outfit(
  String id, {
  String style = '',
  bool isLiked = false,
  bool isSaved = false,
}) {
  return Outfit(
    id: id,
    title: 'Outfit $id',
    garmentIds: const [],
    style: style,
    isLiked: isLiked,
    isSaved: isSaved,
    createdAt: DateTime.utc(2026, 1, 2),
  );
}

void main() {
  group('StyleDnaStats', () {
    test('category shares are real fractions that sum to ~1', () {
      final stats = StyleDnaStats.compute(
        [
          _garment('1', GarmentCategory.tops, 'ivory'),
          _garment('2', GarmentCategory.tops, 'camel'),
          _garment('3', GarmentCategory.trousers, 'beige'),
          _garment('4', GarmentCategory.footwear, 'brown'),
        ],
        const [],
      );

      expect(stats.totalGarments, 4);
      final totalShare =
          stats.categoryShares.fold<double>(0, (sum, s) => sum + s.share);
      expect(totalShare, closeTo(1.0, 1e-9));
      // Sorted by count descending: tops (2) first with share 0.5.
      expect(stats.categoryShares.first.category, GarmentCategory.tops);
      expect(stats.categoryShares.first.count, 2);
      expect(stats.categoryShares.first.share, 0.5);
    });

    test('top colors are ordered by real frequency', () {
      final stats = StyleDnaStats.compute(
        [
          _garment('1', GarmentCategory.tops, 'Ivory'),
          _garment('2', GarmentCategory.tshirts, 'ivory'),
          _garment('3', GarmentCategory.trousers, 'beige'),
          _garment('4', GarmentCategory.jeans, ' IVORY '),
          _garment('5', GarmentCategory.footwear, 'beige'),
        ],
        const [],
      );

      // Case/whitespace variants are normalised before counting.
      expect(stats.topColors.first.color, 'ivory');
      expect(stats.topColors.first.count, 3);
      expect(stats.topColors[1].color, 'beige');
      expect(stats.topColors[1].count, 2);
    });

    test('utilization and most-worn come from real wear counts', () {
      final stats = StyleDnaStats.compute(
        [
          _garment('1', GarmentCategory.tops, 'ivory', wearCount: 5),
          _garment('2', GarmentCategory.tops, 'camel', wearCount: 2),
          _garment('3', GarmentCategory.trousers, 'beige'),
          _garment('4', GarmentCategory.footwear, 'brown'),
        ],
        const [],
      );

      expect(stats.wardrobeUtilization, 0.5);
      expect(stats.mostWornGarments.map((g) => g.id), ['1', '2']);
    });

    test('favorite styles count only liked or saved outfits', () {
      final stats = StyleDnaStats.compute(
        const [],
        [
          _outfit('o1', style: 'minimal', isLiked: true),
          _outfit('o2', style: 'minimal', isSaved: true),
          _outfit('o3', style: 'streetwear', isSaved: true),
          _outfit('o4', style: 'streetwear'), // neither liked nor saved
          _outfit('o5', style: '', isLiked: true), // empty style ignored
        ],
      );

      expect(stats.favoriteStyles.first.style, 'minimal');
      expect(stats.favoriteStyles.first.count, 2);
      expect(
        stats.favoriteStyles.singleWhere((s) => s.style == 'streetwear').count,
        1,
      );
    });

    test('empty inputs yield zeros, empty lists and an honest summary', () {
      final stats = StyleDnaStats.compute(const [], const []);

      expect(stats.totalGarments, 0);
      expect(stats.categoryShares, isEmpty);
      expect(stats.topColors, isEmpty);
      expect(stats.mostWornGarments, isEmpty);
      expect(stats.favoriteStyles, isEmpty);
      expect(stats.wardrobeUtilization, 0);
      expect(stats.summary(), contains('empty'));
    });

    test('summary reports the real headline numbers', () {
      final stats = StyleDnaStats.compute(
        [
          _garment('1', GarmentCategory.tops, 'ivory', wearCount: 1),
          _garment('2', GarmentCategory.tops, 'ivory'),
        ],
        const [],
      );
      final text = stats.summary();
      expect(text, contains('2 pieces'));
      expect(text, contains('Ivory'));
      expect(text, contains('50%'));
    });
  });
}
