// Run with: flutter test (package:test is re-exported via flutter_test in the app pubspec)
import 'package:test/test.dart';

import 'package:swipewardrobe/core/logic/recommendation_engine.dart';
import 'package:swipewardrobe/core/models/garment.dart';

Garment _garment(
  String id,
  String name,
  GarmentCategory category,
  String color, {
  List<String> occasions = const <String>[],
  List<String> seasons = const <String>[],
  bool isArchived = false,
}) {
  final now = DateTime.utc(2026, 1, 1);
  return Garment(
    id: id,
    name: name,
    category: category,
    primaryColor: color,
    occasions: occasions,
    seasons: seasons,
    isArchived: isArchived,
    createdAt: now,
    updatedAt: now,
  );
}

/// A minimal wardrobe with exactly one valid combination:
/// ivory tee + beige trousers + white sneakers.
List<Garment> _basicWardrobe() => <Garment>[
      _garment('top1', 'Ivory Tee', GarmentCategory.tshirts, 'ivory'),
      _garment('bottom1', 'Beige Trousers', GarmentCategory.trousers, 'beige'),
      _garment('shoe1', 'White Sneakers', GarmentCategory.footwear, 'white'),
    ];

void main() {
  const engine = RecommendationEngine();

  group('RecommendationEngine', () {
    test('builds an outfit when top, bottom and footwear exist', () {
      final suggestions = engine.recommend(_basicWardrobe());
      expect(suggestions, hasLength(1));
      final outfit = suggestions.single;
      expect(outfit.garmentIds, containsAll(<String>['top1', 'bottom1', 'shoe1']));
      expect(outfit.topLayer?.id, 'top1');
      expect(outfit.bottom?.id, 'bottom1');
      expect(outfit.footwear?.id, 'shoe1');
      // The rationale explains the actual colour rule that matched.
      expect(outfit.rationale, contains('warm neutrals'));
      // No fabricated percentage score anywhere.
      expect(outfit.rationale, isNot(contains('%')));
    });

    test('returns nothing when a required category is missing', () {
      final noShoes = _basicWardrobe()
          .where((g) => g.category != GarmentCategory.footwear)
          .toList();
      expect(engine.recommend(noShoes), isEmpty);

      final noBottom = _basicWardrobe()
          .where((g) => g.category != GarmentCategory.trousers)
          .toList();
      expect(engine.recommend(noBottom), isEmpty);
    });

    test('respects excluded garment ids', () {
      final suggestions = engine.recommend(
        _basicWardrobe(),
        excludedGarmentIds: <String>{'bottom1'},
      );
      expect(suggestions, isEmpty);
    });

    test('honours must-include garment ids', () {
      final wardrobe = <Garment>[
        ..._basicWardrobe(),
        _garment('shoe2', 'Black Boots', GarmentCategory.footwear, 'black'),
      ];
      final suggestions = engine.recommend(
        wardrobe,
        mustIncludeIds: <String>{'shoe2'},
      );
      expect(suggestions, isNotEmpty);
      for (final suggestion in suggestions) {
        expect(suggestion.garmentIds, contains('shoe2'));
        expect(suggestion.garmentIds, isNot(contains('shoe1')));
      }
    });

    test('a must-include id that does not exist yields no suggestions', () {
      final suggestions = engine.recommend(
        _basicWardrobe(),
        mustIncludeIds: <String>{'missing'},
      );
      expect(suggestions, isEmpty);
    });

    test('avoids combinations that were recently shown', () {
      final suggestions = engine.recommend(
        _basicWardrobe(),
        recentlyShown: <Set<String>>{
          <String>{'top1', 'bottom1', 'shoe1'},
        },
      );
      expect(suggestions, isEmpty);
    });

    test('a dress skips the bottom layer entirely', () {
      final wardrobe = <Garment>[
        _garment('dress1', 'Black Dress', GarmentCategory.dresses, 'black'),
        _garment('shoe1', 'White Sneakers', GarmentCategory.footwear, 'white'),
      ];
      final suggestions = engine.recommend(wardrobe);
      expect(suggestions, hasLength(1));
      final outfit = suggestions.single;
      expect(outfit.bottom, isNull);
      expect(outfit.garmentIds, containsAll(<String>['dress1', 'shoe1']));
      expect(
        outfit.garments.any((g) => g.category == GarmentCategory.trousers),
        isFalse,
      );
    });

    test('clashing core colours produce no outfit', () {
      final wardrobe = <Garment>[
        _garment('top1', 'Red Top', GarmentCategory.tops, 'red'),
        _garment('bottom1', 'Pink Skirt', GarmentCategory.skirts, 'pink'),
        _garment('shoe1', 'White Sneakers', GarmentCategory.footwear, 'white'),
      ];
      expect(engine.recommend(wardrobe), isEmpty);
    });

    test('occasion filtering excludes garments tagged for other occasions',
        () {
      final wardrobe = <Garment>[
        _garment('top1', 'Silk Shirt', GarmentCategory.shirts, 'white',
            occasions: <String>['formal']),
        _garment('bottom1', 'Beige Trousers', GarmentCategory.trousers, 'beige'),
        _garment('shoe1', 'White Sneakers', GarmentCategory.footwear, 'white'),
      ];
      expect(engine.recommend(wardrobe, occasion: 'beach'), isEmpty);
      expect(engine.recommend(wardrobe, occasion: 'formal'), hasLength(1));
    });

    test('archived garments are never used', () {
      final wardrobe = <Garment>[
        _garment('top1', 'Ivory Tee', GarmentCategory.tshirts, 'ivory',
            isArchived: true),
        _garment('bottom1', 'Beige Trousers', GarmentCategory.trousers, 'beige'),
        _garment('shoe1', 'White Sneakers', GarmentCategory.footwear, 'white'),
      ];
      expect(engine.recommend(wardrobe), isEmpty);
    });

    test('output is deterministic across calls', () {
      final wardrobe = <Garment>[
        ..._basicWardrobe(),
        _garment('top2', 'Black Hoodie', GarmentCategory.tops, 'black'),
        _garment('bottom2', 'Grey Jeans', GarmentCategory.jeans, 'grey'),
      ];
      final first = engine.recommend(wardrobe).map((s) => s.garmentIds.join(','));
      final second = engine.recommend(wardrobe).map((s) => s.garmentIds.join(','));
      expect(first, equals(second));
    });
  });
}
