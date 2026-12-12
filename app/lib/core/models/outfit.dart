/// Data model for an outfit: a combination of garments from the wardrobe.
///
/// Pure Dart — no Flutter or third-party imports.
library;

/// An outfit assembled from garments in the user's wardrobe.
///
/// Note: there is deliberately **no numeric score** on an outfit.
/// SwipeWardrobe explains outfit choices in plain language via
/// [rationale] instead of inventing percentage "harmony" scores.
class Outfit {
  const Outfit({
    required this.id,
    required this.title,
    required this.garmentIds,
    required this.createdAt,
    this.occasion = '',
    this.style = '',
    this.rationale = '',
    this.isLiked = false,
    this.isDisliked = false,
    this.isSaved = false,
    this.isWorn = false,
    this.wornDate,
  });

  /// Unique identifier (UUID or backend id).
  final String id;

  /// User-facing title, e.g. "Ivory tee with beige trousers".
  final String title;

  /// Ids of the garments that make up this outfit, in display order
  /// (typically top, bottom, footwear, then extras).
  final List<String> garmentIds;

  /// Occasion the outfit was created for, e.g. "casual" or "office".
  final String occasion;

  /// Style label, e.g. "minimal" or "streetwear".
  final String style;

  /// Plain-language explanation of why these garments work together,
  /// assembled from the actual rules that matched (colour rules,
  /// occasion, season). Never a fabricated percentage score.
  final String rationale;

  /// Whether the user swiped right / liked this outfit.
  final bool isLiked;

  /// Whether the user swiped left / passed on this outfit.
  final bool isDisliked;

  /// Whether the user saved this outfit to their collection.
  final bool isSaved;

  /// Whether the user has actually worn this outfit.
  final bool isWorn;

  /// The date the outfit was worn, if [isWorn] is true.
  final DateTime? wornDate;

  /// When the outfit was created.
  final DateTime createdAt;

  /// Sentinel used by [copyWith] to distinguish "leave [wornDate]
  /// unchanged" from "set [wornDate] to null".
  static const Object _unset = Object();

  Outfit copyWith({
    String? id,
    String? title,
    List<String>? garmentIds,
    String? occasion,
    String? style,
    String? rationale,
    bool? isLiked,
    bool? isDisliked,
    bool? isSaved,
    bool? isWorn,
    Object? wornDate = _unset,
    DateTime? createdAt,
  }) {
    return Outfit(
      id: id ?? this.id,
      title: title ?? this.title,
      garmentIds: garmentIds ?? this.garmentIds,
      occasion: occasion ?? this.occasion,
      style: style ?? this.style,
      rationale: rationale ?? this.rationale,
      isLiked: isLiked ?? this.isLiked,
      isDisliked: isDisliked ?? this.isDisliked,
      isSaved: isSaved ?? this.isSaved,
      isWorn: isWorn ?? this.isWorn,
      wornDate:
          identical(wornDate, _unset) ? this.wornDate : wornDate as DateTime?,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, Object?> toJson() {
    return <String, Object?>{
      'id': id,
      'title': title,
      'garmentIds': List<String>.of(garmentIds),
      'occasion': occasion,
      'style': style,
      'rationale': rationale,
      'isLiked': isLiked,
      'isDisliked': isDisliked,
      'isSaved': isSaved,
      'isWorn': isWorn,
      'wornDate': wornDate?.toIso8601String(),
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory Outfit.fromJson(Map<String, Object?> json) {
    return Outfit(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      garmentIds: _stringList(json['garmentIds']),
      occasion: json['occasion'] as String? ?? '',
      style: json['style'] as String? ?? '',
      rationale: json['rationale'] as String? ?? '',
      isLiked: json['isLiked'] as bool? ?? false,
      isDisliked: json['isDisliked'] as bool? ?? false,
      isSaved: json['isSaved'] as bool? ?? false,
      isWorn: json['isWorn'] as bool? ?? false,
      wornDate: _nullableDateTime(json['wornDate']),
      createdAt: _dateTime(json['createdAt']),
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

  static DateTime? _nullableDateTime(Object? value) {
    if (value is String) return DateTime.tryParse(value);
    return null;
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is Outfit &&
            id == other.id &&
            title == other.title &&
            _listEquals(garmentIds, other.garmentIds) &&
            occasion == other.occasion &&
            style == other.style &&
            rationale == other.rationale &&
            isLiked == other.isLiked &&
            isDisliked == other.isDisliked &&
            isSaved == other.isSaved &&
            isWorn == other.isWorn &&
            wornDate == other.wornDate &&
            createdAt == other.createdAt;
  }

  @override
  int get hashCode => Object.hash(
        id,
        title,
        Object.hashAll(garmentIds),
        occasion,
        style,
        rationale,
        isLiked,
        isDisliked,
        isSaved,
        isWorn,
        wornDate,
        createdAt,
      );

  @override
  String toString() => 'Outfit(id: $id, title: $title, '
      'garmentIds: $garmentIds)';
}

bool _listEquals(List<String> a, List<String> b) {
  if (identical(a, b)) return true;
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}
