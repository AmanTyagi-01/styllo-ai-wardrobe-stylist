/// Style DNA: descriptive statistics computed from the user's
/// *actual* wardrobe and outfit behaviour.
///
/// Every number here is counted from real data passed in by the
/// caller — nothing is estimated, seeded or invented. Empty inputs
/// produce zeros and empty lists, and [StyleDnaStats.summary] says
/// plainly that there is nothing to analyse yet.
///
/// Pure Dart — no third-party imports.
library;

import '../models/garment.dart';
import '../models/outfit.dart';

/// How much of the wardrobe one category accounts for.
class CategoryShare {
  const CategoryShare({
    required this.category,
    required this.count,
    required this.share,
  });

  /// The category.
  final GarmentCategory category;

  /// Number of garments in this category.
  final int count;

  /// [count] divided by the total number of garments, in `0..1`.
  /// Computed from real counts, so all shares sum to 1 (for a
  /// non-empty wardrobe).
  final double share;
}

/// A colour and how many garments use it as their primary colour.
class ColorFrequency {
  const ColorFrequency({required this.color, required this.count});

  /// Normalised (trimmed, lower-cased) colour name.
  final String color;

  /// Number of garments whose primary colour this is.
  final int count;
}

/// A style label and how many liked/saved outfits carry it.
class StyleFrequency {
  const StyleFrequency({required this.style, required this.count});

  /// Style label as stored on the outfits, e.g. "minimal".
  final String style;

  /// Number of liked or saved outfits with this style.
  final int count;
}

/// A snapshot of the user's wardrobe statistics.
///
/// Build one with [StyleDnaStats.compute].
class StyleDnaStats {
  const StyleDnaStats({
    required this.totalGarments,
    required this.categoryShares,
    required this.topColors,
    required this.mostWornGarments,
    required this.wardrobeUtilization,
    required this.favoriteStyles,
  });

  /// Total number of garments analysed.
  final int totalGarments;

  /// Per-category counts and shares, sorted by count descending
  /// (ties broken by category name). Only categories that actually
  /// occur are present.
  final List<CategoryShare> categoryShares;

  /// Primary colours sorted by real frequency, most frequent first
  /// (ties broken alphabetically).
  final List<ColorFrequency> topColors;

  /// Garments worn at least once, most worn first (ties broken by
  /// name), capped at five entries.
  final List<Garment> mostWornGarments;

  /// Fraction of garments worn at least once (`wearCount > 0`),
  /// in `0..1`. Exactly 0 for an empty wardrobe.
  final double wardrobeUtilization;

  /// Styles counted from outfits the user liked or saved, most
  /// frequent first (ties broken alphabetically). Outfits with an
  /// empty style label are ignored.
  final List<StyleFrequency> favoriteStyles;

  /// Computes statistics from [garments] and [outfits].
  ///
  /// [outfits] is used only for [favoriteStyles]; pass an empty list
  /// when outfit history is unavailable.
  factory StyleDnaStats.compute(
    List<Garment> garments,
    List<Outfit> outfits,
  ) {
    final total = garments.length;

    // -- Category shares ------------------------------------------------------
    final counts = <GarmentCategory, int>{};
    for (final garment in garments) {
      counts[garment.category] = (counts[garment.category] ?? 0) + 1;
    }
    final shares = counts.entries
        .map((e) => CategoryShare(
              category: e.key,
              count: e.value,
              share: total == 0 ? 0 : e.value / total,
            ))
        .toList()
      ..sort((a, b) {
        final byCount = b.count.compareTo(a.count);
        return byCount != 0
            ? byCount
            : a.category.name.compareTo(b.category.name);
      });

    // -- Top colours (primary colour frequency) --------------------------------
    final colorCounts = <String, int>{};
    for (final garment in garments) {
      final color = garment.primaryColor.trim().toLowerCase();
      if (color.isEmpty) continue;
      colorCounts[color] = (colorCounts[color] ?? 0) + 1;
    }
    final colors = colorCounts.entries
        .map((e) => ColorFrequency(color: e.key, count: e.value))
        .toList()
      ..sort((a, b) {
        final byCount = b.count.compareTo(a.count);
        return byCount != 0 ? byCount : a.color.compareTo(b.color);
      });

    // -- Most worn & utilisation ----------------------------------------------
    final worn = garments.where((g) => g.wearCount > 0).toList()
      ..sort((a, b) {
        final byWears = b.wearCount.compareTo(a.wearCount);
        return byWears != 0 ? byWears : a.name.compareTo(b.name);
      });
    final utilization = total == 0 ? 0.0 : worn.length / total;

    // -- Favourite styles from liked/saved outfits ------------------------------
    final styleCounts = <String, int>{};
    for (final outfit in outfits) {
      if (!outfit.isLiked && !outfit.isSaved) continue;
      final style = outfit.style.trim();
      if (style.isEmpty) continue;
      styleCounts[style] = (styleCounts[style] ?? 0) + 1;
    }
    final styles = styleCounts.entries
        .map((e) => StyleFrequency(style: e.key, count: e.value))
        .toList()
      ..sort((a, b) {
        final byCount = b.count.compareTo(a.count);
        return byCount != 0 ? byCount : a.style.compareTo(b.style);
      });

    return StyleDnaStats(
      totalGarments: total,
      categoryShares: shares,
      topColors: colors,
      mostWornGarments: worn.take(5).toList(),
      wardrobeUtilization: utilization,
      favoriteStyles: styles,
    );
  }

  /// A plain-language summary of these statistics, suitable for the
  /// top of the Style DNA screen.
  ///
  /// Every figure in the sentence is one of the computed values
  /// above; percentages are the real shares/utilisation expressed
  /// as whole percents.
  String summary() {
    if (totalGarments == 0) {
      return 'Your wardrobe is empty — add some garments to see '
          'your style DNA.';
    }

    final buffer = StringBuffer()
      ..write('Your wardrobe has $totalGarments '
          '${totalGarments == 1 ? 'piece' : 'pieces'}.');

    if (topColors.isNotEmpty) {
      final top = topColors.first;
      buffer.write(' ${_capitalise(top.color)} is your most common '
          'colour (${top.count} '
          '${top.count == 1 ? 'piece' : 'pieces'}).');
    }

    if (categoryShares.isNotEmpty) {
      final top = categoryShares.first;
      final percent = (top.share * 100).round();
      buffer.write(' ${_capitalise(top.category.name)} make up '
          '$percent% of your wardrobe.');
    }

    final wornPercent = (wardrobeUtilization * 100).round();
    buffer.write(' You\u2019ve worn $wornPercent% of your pieces '
        'at least once.');

    if (favoriteStyles.isNotEmpty) {
      buffer.write(' Your most saved style is '
          '${favoriteStyles.first.style}.');
    }

    return buffer.toString();
  }

  static String _capitalise(String text) =>
      text.isEmpty ? text : text[0].toUpperCase() + text.substring(1);
}

/// Convenience top-level wrapper around [StyleDnaStats.compute].
StyleDnaStats computeStyleDna(List<Garment> garments, List<Outfit> outfits) =>
    StyleDnaStats.compute(garments, outfits);
