/// Filtering and sorting for wardrobe lists.
///
/// Pure Dart — no Flutter or third-party imports.
library;

import '../models/garment.dart';

/// Sort orders available for wardrobe lists.
enum WardrobeSort {
  /// Most recently added first.
  newest,

  /// Highest wear count first.
  mostWorn,

  /// Alphabetical by name, A to Z.
  nameAZ,
}

/// Returns a **new** list containing the garments from [garments] that
/// match every supplied criterion, sorted as requested. The input list
/// is never mutated.
///
/// * [query]: case-insensitive substring match against the garment's
///   name, brand, category, primary colour, material, pattern and
///   style tags.
/// * [category]: exact category match.
/// * [color]: matches the primary colour or any secondary colour
///   (case-insensitive; substring match, so "blue" finds "navy blue").
/// * [occasion] / [season]: the garment must be tagged for it. Garments
///   with an empty occasions/seasons list are untagged and count as
///   suitable for anything, so they are kept.
/// * [favoritesOnly]: keep only favourite garments.
/// * [includeArchived]: archived garments are excluded unless true.
List<Garment> filterGarments(
  List<Garment> garments, {
  String? query,
  GarmentCategory? category,
  String? color,
  String? occasion,
  String? season,
  bool favoritesOnly = false,
  bool includeArchived = false,
  WardrobeSort sort = WardrobeSort.newest,
}) {
  final normalizedQuery = query?.trim().toLowerCase();
  final normalizedColor = color?.trim().toLowerCase();

  final results = garments.where((g) {
    if (!includeArchived && g.isArchived) return false;
    if (favoritesOnly && !g.isFavorite) return false;
    if (category != null && g.category != category) return false;

    if (normalizedQuery != null && normalizedQuery.isNotEmpty) {
      final haystacks = <String>[
        g.name,
        g.brand,
        g.category.name,
        g.primaryColor,
        g.material,
        g.pattern,
        ...g.secondaryColors,
        ...g.styleTags,
      ];
      if (!haystacks
          .any((h) => h.toLowerCase().contains(normalizedQuery))) {
        return false;
      }
    }

    if (normalizedColor != null && normalizedColor.isNotEmpty) {
      final colors = <String>[g.primaryColor, ...g.secondaryColors];
      if (!colors.any((c) => c.toLowerCase().contains(normalizedColor))) {
        return false;
      }
    }

    if (occasion != null &&
        g.occasions.isNotEmpty &&
        !g.occasions.any((o) => _equalsIgnoreCase(o, occasion))) {
      return false;
    }

    if (season != null &&
        g.seasons.isNotEmpty &&
        !g.seasons.any((s) =>
            _equalsIgnoreCase(s, season) ||
            _equalsIgnoreCase(s, 'all') ||
            _equalsIgnoreCase(s, 'all-season') ||
            _equalsIgnoreCase(s, 'all season'))) {
      return false;
    }

    return true;
  }).toList();

  switch (sort) {
    case WardrobeSort.newest:
      results.sort((a, b) {
        final byDate = b.createdAt.compareTo(a.createdAt);
        return byDate != 0
            ? byDate
            : a.name.toLowerCase().compareTo(b.name.toLowerCase());
      });
      break;
    case WardrobeSort.mostWorn:
      results.sort((a, b) {
        final byWorn = b.wearCount.compareTo(a.wearCount);
        return byWorn != 0
            ? byWorn
            : a.name.toLowerCase().compareTo(b.name.toLowerCase());
      });
      break;
    case WardrobeSort.nameAZ:
      results.sort((a, b) {
        final byName = a.name.toLowerCase().compareTo(b.name.toLowerCase());
        return byName != 0 ? byName : a.id.compareTo(b.id);
      });
      break;
  }

  return results;
}

bool _equalsIgnoreCase(String a, String b) =>
    a.trim().toLowerCase() == b.trim().toLowerCase();
