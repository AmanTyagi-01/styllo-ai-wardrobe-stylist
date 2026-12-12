/// OPTIONAL SAMPLE CONTENT — not user data.
///
/// [sampleWardrobe] returns a small starter wardrobe of invented
/// garments. It exists for exactly one purpose: on first run the app
/// may *offer* it so a new user can explore Discover, the outfit
/// engine and Style DNA before photographing their own clothes.
///
/// Rules the app must follow when using this file:
/// * Never present these garments as the user's real wardrobe.
/// * Always label them as sample content in the UI.
/// * Always let the user clear every sample garment in one tap
///   (sample ids all start with [sampleGarmentIdPrefix], so they are
///   trivial to find and remove).
/// * `imagePath` is null for every sample garment — no fake or
///   hot-linked image URLs are ever invented for them.
///
/// Pure Dart — no third-party imports.
library;

import '../models/garment.dart';

/// Id prefix shared by every sample garment.
const String sampleGarmentIdPrefix = 'sample-';

/// Whether [garment] came from [sampleWardrobe].
bool isSampleGarment(Garment garment) =>
    garment.id.startsWith(sampleGarmentIdPrefix);

/// The optional sample starter wardrobe: 18 invented garments in the
/// app's warm-luxury palette (ivory, cream, beige, camel, sand,
/// charcoal, brown).
///
/// Timestamps are fixed so the data is deterministic in tests.
List<Garment> sampleWardrobe() {
  final stamp = DateTime.utc(2026, 1, 1);

  Garment item(
    String id,
    String name,
    GarmentCategory category,
    String color, {
    List<String> secondaryColors = const <String>[],
    String pattern = 'solid',
    String material = '',
    List<String> seasons = const <String>[],
    List<String> occasions = const <String>[],
    List<String> styleTags = const <String>[],
  }) {
    return Garment(
      id: '$sampleGarmentIdPrefix$id',
      name: name,
      category: category,
      primaryColor: color,
      secondaryColors: secondaryColors,
      pattern: pattern,
      material: material,
      seasons: seasons,
      occasions: occasions,
      styleTags: styleTags,
      imagePath: null,
      createdAt: stamp,
      updatedAt: stamp,
    );
  }

  return <Garment>[
    // -- Tops ------------------------------------------------------------------
    item('01', 'Ivory Silk Blouse', GarmentCategory.tops, 'ivory',
        material: 'silk',
        seasons: ['spring', 'summer', 'autumn'],
        occasions: ['office', 'dinner'],
        styleTags: ['minimal', 'elegant']),
    item('02', 'Cream Ribbed Knit Top', GarmentCategory.tops, 'cream',
        material: 'knit cotton',
        seasons: ['autumn', 'winter'],
        occasions: ['casual'],
        styleTags: ['minimal', 'cosy']),
    item('03', 'Camel Fine-Gauge Sweater', GarmentCategory.tops, 'camel',
        material: 'wool blend',
        seasons: ['autumn', 'winter'],
        occasions: ['casual', 'office'],
        styleTags: ['classic']),
    item('04', 'Charcoal Roll-Neck Top', GarmentCategory.tops, 'charcoal',
        material: 'merino wool',
        seasons: ['winter'],
        occasions: ['office', 'dinner'],
        styleTags: ['minimal', 'elegant']),

    // -- T-shirts ---------------------------------------------------------------
    item('05', 'Ivory Heavyweight Tee', GarmentCategory.tshirts, 'ivory',
        material: 'cotton',
        seasons: ['spring', 'summer'],
        occasions: ['casual'],
        styleTags: ['minimal', 'streetwear']),
    item('06', 'Sand Washed Tee', GarmentCategory.tshirts, 'sand',
        material: 'cotton',
        seasons: ['spring', 'summer'],
        occasions: ['casual'],
        styleTags: ['streetwear']),
    item('07', 'Charcoal Boxy Tee', GarmentCategory.tshirts, 'charcoal',
        material: 'cotton',
        seasons: ['spring', 'summer', 'autumn'],
        occasions: ['casual'],
        styleTags: ['streetwear']),

    // -- Trousers ---------------------------------------------------------------
    item('08', 'Beige Pleated Trousers', GarmentCategory.trousers, 'beige',
        material: 'wool blend',
        seasons: ['spring', 'autumn'],
        occasions: ['office', 'dinner'],
        styleTags: ['classic', 'elegant']),
    item('09', 'Cream Wide-Leg Trousers', GarmentCategory.trousers, 'cream',
        material: 'linen blend',
        seasons: ['spring', 'summer'],
        occasions: ['casual', 'office'],
        styleTags: ['minimal']),
    item('10', 'Charcoal Tailored Trousers', GarmentCategory.trousers,
        'charcoal',
        material: 'wool',
        seasons: ['autumn', 'winter'],
        occasions: ['office', 'formal'],
        styleTags: ['classic', 'elegant']),

    // -- Jeans ------------------------------------------------------------------
    item('11', 'Stone-Wash Straight Jeans', GarmentCategory.jeans, 'sand',
        material: 'denim',
        seasons: ['spring', 'autumn'],
        occasions: ['casual'],
        styleTags: ['streetwear']),
    item('12', 'Charcoal Slim Jeans', GarmentCategory.jeans, 'charcoal',
        material: 'denim',
        seasons: ['autumn', 'winter'],
        occasions: ['casual'],
        styleTags: ['minimal']),

    // -- Jackets ----------------------------------------------------------------
    item('13', 'Camel Wool Overcoat', GarmentCategory.jackets, 'camel',
        material: 'wool',
        seasons: ['winter'],
        occasions: ['office', 'dinner', 'formal'],
        styleTags: ['classic', 'elegant']),
    item('14', 'Brown Suede Jacket', GarmentCategory.jackets, 'brown',
        material: 'suede',
        seasons: ['autumn', 'spring'],
        occasions: ['casual', 'dinner'],
        styleTags: ['classic']),

    // -- Footwear ---------------------------------------------------------------
    item('15', 'Ivory Low-Top Sneakers', GarmentCategory.footwear, 'ivory',
        material: 'leather',
        seasons: ['spring', 'summer', 'autumn'],
        occasions: ['casual'],
        styleTags: ['minimal', 'streetwear']),
    item('16', 'Brown Leather Loafers', GarmentCategory.footwear, 'brown',
        material: 'leather',
        seasons: ['spring', 'autumn'],
        occasions: ['office', 'dinner'],
        styleTags: ['classic', 'elegant']),

    // -- Accessories ------------------------------------------------------------
    item('17', 'Beige Wool Scarf', GarmentCategory.accessories, 'beige',
        material: 'wool',
        seasons: ['autumn', 'winter'],
        occasions: ['casual', 'office'],
        styleTags: ['cosy']),
    item('18', 'Brown Leather Belt', GarmentCategory.accessories, 'brown',
        material: 'leather',
        seasons: ['spring', 'summer', 'autumn', 'winter'],
        occasions: ['casual', 'office'],
        styleTags: ['classic']),
  ];
}
