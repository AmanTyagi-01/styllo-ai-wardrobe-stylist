/// Data model for a single item of clothing in the user's wardrobe.
///
/// Pure Dart — no Flutter or third-party imports — so this model can be
/// used (and tested) anywhere, including a future backend port.
library;

/// Broad clothing categories supported by SwipeWardrobe.
///
/// The raw [Enum.name] values are used as the stable JSON representation,
/// so do not rename existing values without a data migration.
enum GarmentCategory {
  tops,
  shirts,
  tshirts,
  trousers,
  jeans,
  skirts,
  dresses,
  jackets,
  coats,
  footwear,
  accessories,
  bags,
  other;

  /// Parses a category from its JSON name, falling back to
  /// [GarmentCategory.other] for missing or unrecognised values so that
  /// older or hand-edited data never crashes decoding.
  static GarmentCategory fromName(String? name) {
    for (final category in GarmentCategory.values) {
      if (category.name == name) return category;
    }
    return GarmentCategory.other;
  }
}

/// A single garment owned by the user.
///
/// Instances are immutable; use [copyWith] to derive a modified copy.
class Garment {
  const Garment({
    required this.id,
    required this.name,
    required this.category,
    required this.primaryColor,
    required this.createdAt,
    required this.updatedAt,
    this.secondaryColors = const <String>[],
    this.pattern = '',
    this.material = '',
    this.seasons = const <String>[],
    this.occasions = const <String>[],
    this.styleTags = const <String>[],
    this.brand = '',
    this.imagePath,
    this.notes = '',
    this.wearCount = 0,
    this.isFavorite = false,
    this.isArchived = false,
  });

  /// Unique identifier (UUID or backend id).
  final String id;

  /// User-facing name, e.g. "Heavy Black Hoodie".
  final String name;

  /// Which broad category this garment belongs to.
  final GarmentCategory category;

  /// Dominant colour name, e.g. "ivory" or "navy blue".
  final String primaryColor;

  /// Additional colour names present in the garment.
  final List<String> secondaryColors;

  /// Pattern description, e.g. "solid", "striped", "checked".
  final String pattern;

  /// Material description, e.g. "cotton", "denim", "leather".
  final String material;

  /// Seasons the garment suits, e.g. `["winter", "autumn"]`.
  /// An empty list means "untagged / all-season".
  final List<String> seasons;

  /// Occasions the garment suits, e.g. `["casual", "office"]`.
  /// An empty list means "untagged / versatile".
  final List<String> occasions;

  /// Free-form style tags, e.g. `["streetwear", "minimal"]`.
  final List<String> styleTags;

  /// Brand name, if known.
  final String brand;

  /// Local file path or remote URL of the garment photo, if any.
  final String? imagePath;

  /// Free-form user notes.
  final String notes;

  /// How many times this garment has been worn as part of an outfit.
  final int wearCount;

  /// Whether the user has marked this garment as a favourite.
  final bool isFavorite;

  /// Whether the garment is archived (hidden from normal views and
  /// excluded from outfit recommendations by default).
  final bool isArchived;

  /// When the garment was added to the wardrobe.
  final DateTime createdAt;

  /// When the garment was last modified.
  final DateTime updatedAt;

  /// Sentinel used by [copyWith] to distinguish "leave [imagePath]
  /// unchanged" from "set [imagePath] to null".
  static const Object _unset = Object();

  Garment copyWith({
    String? id,
    String? name,
    GarmentCategory? category,
    String? primaryColor,
    List<String>? secondaryColors,
    String? pattern,
    String? material,
    List<String>? seasons,
    List<String>? occasions,
    List<String>? styleTags,
    String? brand,
    Object? imagePath = _unset,
    String? notes,
    int? wearCount,
    bool? isFavorite,
    bool? isArchived,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Garment(
      id: id ?? this.id,
      name: name ?? this.name,
      category: category ?? this.category,
      primaryColor: primaryColor ?? this.primaryColor,
      secondaryColors: secondaryColors ?? this.secondaryColors,
      pattern: pattern ?? this.pattern,
      material: material ?? this.material,
      seasons: seasons ?? this.seasons,
      occasions: occasions ?? this.occasions,
      styleTags: styleTags ?? this.styleTags,
      brand: brand ?? this.brand,
      imagePath:
          identical(imagePath, _unset) ? this.imagePath : imagePath as String?,
      notes: notes ?? this.notes,
      wearCount: wearCount ?? this.wearCount,
      isFavorite: isFavorite ?? this.isFavorite,
      isArchived: isArchived ?? this.isArchived,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, Object?> toJson() {
    return <String, Object?>{
      'id': id,
      'name': name,
      'category': category.name,
      'primaryColor': primaryColor,
      'secondaryColors': List<String>.of(secondaryColors),
      'pattern': pattern,
      'material': material,
      'seasons': List<String>.of(seasons),
      'occasions': List<String>.of(occasions),
      'styleTags': List<String>.of(styleTags),
      'brand': brand,
      'imagePath': imagePath,
      'notes': notes,
      'wearCount': wearCount,
      'isFavorite': isFavorite,
      'isArchived': isArchived,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  factory Garment.fromJson(Map<String, Object?> json) {
    return Garment(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      category: GarmentCategory.fromName(json['category'] as String?),
      primaryColor: json['primaryColor'] as String? ?? '',
      secondaryColors: _stringList(json['secondaryColors']),
      pattern: json['pattern'] as String? ?? '',
      material: json['material'] as String? ?? '',
      seasons: _stringList(json['seasons']),
      occasions: _stringList(json['occasions']),
      styleTags: _stringList(json['styleTags']),
      brand: json['brand'] as String? ?? '',
      imagePath: json['imagePath'] as String?,
      notes: json['notes'] as String? ?? '',
      wearCount: (json['wearCount'] as num?)?.toInt() ?? 0,
      isFavorite: json['isFavorite'] as bool? ?? false,
      isArchived: json['isArchived'] as bool? ?? false,
      createdAt: _dateTime(json['createdAt']),
      updatedAt: _dateTime(json['updatedAt']),
    );
  }

  static List<String> _stringList(Object? value) {
    if (value is List) {
      return value.map((e) => e.toString()).toList(growable: false);
    }
    return const <String>[];
  }

  static DateTime _dateTime(Object? value) {
    if (value is String) {
      return DateTime.tryParse(value) ?? DateTime.fromMillisecondsSinceEpoch(0);
    }
    return DateTime.fromMillisecondsSinceEpoch(0);
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is Garment &&
            id == other.id &&
            name == other.name &&
            category == other.category &&
            primaryColor == other.primaryColor &&
            _listEquals(secondaryColors, other.secondaryColors) &&
            pattern == other.pattern &&
            material == other.material &&
            _listEquals(seasons, other.seasons) &&
            _listEquals(occasions, other.occasions) &&
            _listEquals(styleTags, other.styleTags) &&
            brand == other.brand &&
            imagePath == other.imagePath &&
            notes == other.notes &&
            wearCount == other.wearCount &&
            isFavorite == other.isFavorite &&
            isArchived == other.isArchived &&
            createdAt == other.createdAt &&
            updatedAt == other.updatedAt;
  }

  @override
  int get hashCode => Object.hash(
        id,
        name,
        category,
        primaryColor,
        Object.hashAll(secondaryColors),
        pattern,
        material,
        Object.hashAll(seasons),
        Object.hashAll(occasions),
        Object.hashAll(styleTags),
        brand,
        imagePath,
        notes,
        wearCount,
        isFavorite,
        isArchived,
        createdAt,
        updatedAt,
      );

  @override
  String toString() => 'Garment(id: $id, name: $name, category: '
      '${category.name}, primaryColor: $primaryColor)';
}

bool _listEquals(List<String> a, List<String> b) {
  if (identical(a, b)) return true;
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}
