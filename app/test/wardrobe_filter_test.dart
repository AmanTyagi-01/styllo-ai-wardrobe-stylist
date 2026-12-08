// Run with: flutter test (package:test is re-exported via flutter_test in the app pubspec)
import 'package:test/test.dart';

import 'package:swipewardrobe/core/logic/wardrobe_filter.dart';
import 'package:swipewardrobe/core/models/garment.dart';

Garment _garment(
  String id,
  String name,
  GarmentCategory category,
  String color, {
  List<String> seasons = const <String>[],
  List<String> occasions = const <String>[],
  List<String> styleTags = const <String>[],
  String brand = '',
  int wearCount = 0,
  bool isFavorite = false,
  bool isArchived = false,
  DateTime? createdAt,
}) {
  final stamp = createdAt ?? DateTime.utc(2026, 1, 1);
  return Garment(
    id: id,
    name: name,
    category: category,
    primaryColor: color,
    seasons: seasons,
    occasions: occasions,
    styleTags: styleTags,
    brand: brand,
    wearCount: wearCount,
    isFavorite: isFavorite,
    isArchived: isArchived,
    createdAt: stamp,
    updatedAt: stamp,
  );
}

List<Garment> _wardrobe() => <Garment>[
      _garment('1', 'Ivory Tee', GarmentCategory.tshirts, 'ivory',
          seasons: <String>['summer'], brand: 'Uniqlo', wearCount: 3),
      _garment('2', 'Black Hoodie', GarmentCategory.tops, 'black',
          seasons: <String>['winter'],
          styleTags: <String>['streetwear'],
          wearCount: 9,
          isFavorite: true),
      _garment('3', 'Beige Trousers', GarmentCategory.trousers, 'beige',
          seasons: <String>['summer', 'spring'], wearCount: 1),
      _garment('4', 'Old Coat', GarmentCategory.coats, 'brown',
          seasons: <String>['winter'], isArchived: true),
    ];

void main() {
  group('filterGarments', () {
    test('filters by search query across name, brand and tags', () {
      final byName = filterGarments(_wardrobe(), query: 'hoodie');
      expect(byName.map((g) => g.id), <String>['2']);

      final byBrand = filterGarments(_wardrobe(), query: 'UNIQLO');
      expect(byBrand.map((g) => g.id), <String>['1']);

      final byTag = filterGarments(_wardrobe(), query: 'streetwear');
      expect(byTag.map((g) => g.id), <String>['2']);
    });

    test('filters by category', () {
      final result =
          filterGarments(_wardrobe(), category: GarmentCategory.trousers);
      expect(result.map((g) => g.id), <String>['3']);
    });

    test('filters by colour, including secondary colours', () {
      final wardrobe = <Garment>[
        _garment('9', 'Striped Shirt', GarmentCategory.shirts, 'white'),
      ];
      final withSecondary = wardrobe.first
          .copyWith(secondaryColors: <String>['navy blue']);
      final result = filterGarments(
        <Garment>[withSecondary],
        color: 'blue',
      );
      expect(result, hasLength(1));
    });

    test('filters by season and keeps untagged garments', () {
      final summer = filterGarments(_wardrobe(), season: 'summer');
      expect(summer.map((g) => g.id), containsAll(<String>['1', '3']));
      expect(summer.map((g) => g.id), isNot(contains('2')));
    });

    test('archived garments are excluded by default', () {
      final result = filterGarments(_wardrobe());
      expect(result.map((g) => g.id), isNot(contains('4')));
      expect(result, hasLength(3));
    });

    test('archived garments are included when requested', () {
      final result = filterGarments(_wardrobe(), includeArchived: true);
      expect(result.map((g) => g.id), contains('4'));
      expect(result, hasLength(4));
    });

    test('favoritesOnly keeps only favourites', () {
      final result = filterGarments(_wardrobe(), favoritesOnly: true);
      expect(result.map((g) => g.id), <String>['2']);
    });

    test('sorts by name A-Z', () {
      final result =
          filterGarments(_wardrobe(), sort: WardrobeSort.nameAZ);
      expect(
        result.map((g) => g.name),
        <String>['Beige Trousers', 'Black Hoodie', 'Ivory Tee'],
      );
    });

    test('sorts by most worn', () {
      final result =
          filterGarments(_wardrobe(), sort: WardrobeSort.mostWorn);
      expect(result.first.id, '2');
      expect(result.map((g) => g.wearCount), <int>[9, 3, 1]);
    });

    test('does not mutate the input list', () {
      final wardrobe = _wardrobe();
      final originalOrder = wardrobe.map((g) => g.id).toList();
      filterGarments(wardrobe, sort: WardrobeSort.nameAZ);
      expect(wardrobe.map((g) => g.id), originalOrder);
    });
  });
}
