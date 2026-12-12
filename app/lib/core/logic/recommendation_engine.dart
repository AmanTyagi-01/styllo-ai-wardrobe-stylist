/// A transparent, rule-based outfit recommendation engine.
///
/// The engine only ever combines garments that actually exist in the
/// user's wardrobe, and every suggestion carries a [OutfitSuggestion]
/// rationale assembled from the real rules that matched (colour rules,
/// occasion, season) — never a fabricated percentage score.
///
/// Behaviour:
/// * A complete outfit needs a top layer (tops / shirts / tshirts) or a
///   dress, a bottom (trousers / jeans / skirts) unless a dress is worn,
///   and footwear. Jackets, coats, accessories and bags are optional
///   extras.
/// * Garments are filtered by the requested occasion and season.
///   A garment with an empty occasions/seasons list is untagged and is
///   treated as versatile (suitable for anything).
/// * Excluded garment ids are never used; must-include ids are always
///   used (a must-include garment that is missing, archived or excluded
///   makes the request unsatisfiable and yields no suggestions).
/// * Combinations whose garment-id set appears in `recentlyShown` are
///   skipped, so the swipe deck does not immediately repeat itself.
/// * The core garments' primary colours must pass
///   [areColorsCompatible] pairwise.
/// * Output order is deterministic: garments are considered in
///   name-then-id order and combinations are generated in that order.
///   Passing a `seed` shuffles the candidate order reproducibly.
library;

import 'dart:math';

import '../models/garment.dart';
import 'color_compatibility.dart';

/// Categories that can serve as the top layer of an outfit.
const Set<GarmentCategory> _topCategories = <GarmentCategory>{
  GarmentCategory.tops,
  GarmentCategory.shirts,
  GarmentCategory.tshirts,
};

/// Categories that can serve as the bottom layer of an outfit.
const Set<GarmentCategory> _bottomCategories = <GarmentCategory>{
  GarmentCategory.trousers,
  GarmentCategory.jeans,
  GarmentCategory.skirts,
};

/// Categories worn as an optional outer layer.
const Set<GarmentCategory> _layerCategories = <GarmentCategory>{
  GarmentCategory.jackets,
  GarmentCategory.coats,
};

/// Categories worn as optional finishing touches.
const Set<GarmentCategory> _extraCategories = <GarmentCategory>{
  GarmentCategory.accessories,
  GarmentCategory.bags,
};

/// One suggested outfit: the garments involved plus the plain-language
/// explanation of why they were combined.
class OutfitSuggestion {
  const OutfitSuggestion({required this.garments, required this.rationale});

  /// The garments in display order: top/dress, bottom (if any),
  /// footwear, then optional layer and extras.
  final List<Garment> garments;

  /// Why this combination works, built from the rules that matched.
  final String rationale;

  /// Ids of [garments], in the same order.
  List<String> get garmentIds =>
      garments.map((g) => g.id).toList(growable: false);

  /// The top-layer garment (or dress), if present.
  Garment? get topLayer => _firstWhereOrNull(
        garments,
        (g) => _topCategories.contains(g.category) ||
            g.category == GarmentCategory.dresses,
      );

  /// The bottom-layer garment, if present (absent for dresses).
  Garment? get bottom => _firstWhereOrNull(
        garments,
        (g) => _bottomCategories.contains(g.category),
      );

  /// The footwear garment, if present.
  Garment? get footwear => _firstWhereOrNull(
        garments,
        (g) => g.category == GarmentCategory.footwear,
      );

  /// Optional layers and extras (jackets, coats, accessories, bags).
  List<Garment> get extras => garments
      .where((g) =>
          _layerCategories.contains(g.category) ||
          _extraCategories.contains(g.category))
      .toList(growable: false);

  @override
  String toString() =>
      'OutfitSuggestion(garments: ${garmentIds.join(', ')}, '
      'rationale: $rationale)';
}

Garment? _firstWhereOrNull(List<Garment> items, bool Function(Garment) test) {
  for (final item in items) {
    if (test(item)) return item;
  }
  return null;
}

/// Builds outfit suggestions from a real wardrobe. Stateless and
/// deterministic; safe to instantiate once and reuse.
class RecommendationEngine {
  const RecommendationEngine();

  /// Returns up to [limit] outfit suggestions drawn from [wardrobe].
  ///
  /// * [occasion] / [season]: when given, core garments must be tagged
  ///   for them (untagged garments count as suitable for anything).
  /// * [excludedGarmentIds]: garments that must not appear.
  /// * [mustIncludeIds]: garments that must appear in every suggestion.
  /// * [recentlyShown]: sets of garment ids already shown to the user;
  ///   identical combinations are skipped.
  /// * [seed]: when provided, candidate order is shuffled reproducibly
  ///   with this seed. When null, ordering is fully deterministic.
  List<OutfitSuggestion> recommend(
    List<Garment> wardrobe, {
    String? occasion,
    String? season,
    Set<String> excludedGarmentIds = const <String>{},
    Set<String> mustIncludeIds = const <String>{},
    Set<Set<String>> recentlyShown = const <Set<String>>{},
    int limit = 10,
    int? seed,
  }) {
    if (limit <= 0) return const <OutfitSuggestion>[];

    // --- Resolve must-include garments --------------------------------
    // They must exist and be usable; exclusions win over inclusions.
    final byId = <String, Garment>{for (final g in wardrobe) g.id: g};
    final mustInclude = <Garment>[];
    for (final id in mustIncludeIds) {
      final garment = byId[id];
      if (garment == null || garment.isArchived ||
          excludedGarmentIds.contains(id)) {
        return const <OutfitSuggestion>[];
      }
      mustInclude.add(garment);
    }

    // At most one garment can fill each "slot" (top, dress, bottom,
    // footwear, layer). Two must-includes competing for one slot make
    // the request unsatisfiable.
    Garment? mustTop, mustDress, mustBottom, mustFootwear, mustLayer;
    final mustExtras = <Garment>[];
    for (final g in mustInclude) {
      if (_topCategories.contains(g.category)) {
        if (mustTop != null) return const <OutfitSuggestion>[];
        mustTop = g;
      } else if (g.category == GarmentCategory.dresses) {
        if (mustDress != null) return const <OutfitSuggestion>[];
        mustDress = g;
      } else if (_bottomCategories.contains(g.category)) {
        if (mustBottom != null) return const <OutfitSuggestion>[];
        mustBottom = g;
      } else if (g.category == GarmentCategory.footwear) {
        if (mustFootwear != null) return const <OutfitSuggestion>[];
        mustFootwear = g;
      } else if (_layerCategories.contains(g.category)) {
        if (mustLayer != null) return const <OutfitSuggestion>[];
        mustLayer = g;
      } else {
        mustExtras.add(g);
      }
    }
    // A dress and a separate top/bottom cannot be worn at once.
    if (mustDress != null && (mustTop != null || mustBottom != null)) {
      return const <OutfitSuggestion>[];
    }

    // --- Build the usable pool ----------------------------------------
    bool usable(Garment g) => !g.isArchived && !excludedGarmentIds.contains(g.id);

    bool suitsOccasionSeason(Garment g) {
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
    }

    List<Garment> poolFor(Set<GarmentCategory> categories, Garment? must) {
      // A must-include garment fills its slot exclusively — and it does
      // so even if it is not tagged for the requested occasion/season,
      // because the user asked for it explicitly.
      if (must != null) return <Garment>[must];
      final pool = wardrobe
          .where((g) =>
              categories.contains(g.category) &&
              usable(g) &&
              suitsOccasionSeason(g))
          .toList();
      pool.sort(_byNameThenId);
      return pool;
    }

    final tops = mustDress != null
        ? const <Garment>[]
        : poolFor(_topCategories, mustTop);
    final dresses = mustTop != null || mustBottom != null
        ? const <Garment>[]
        : poolFor(const <GarmentCategory>{GarmentCategory.dresses}, mustDress);
    final bottoms = mustDress != null
        ? const <Garment>[]
        : poolFor(_bottomCategories, mustBottom);
    final footwearPool =
        poolFor(const <GarmentCategory>{GarmentCategory.footwear}, mustFootwear);
    final layers = poolFor(_layerCategories, mustLayer);
    final extrasPool = poolFor(_extraCategories, null);

    if (footwearPool.isEmpty) return const <OutfitSuggestion>[];
    if (tops.isEmpty && dresses.isEmpty) return const <OutfitSuggestion>[];
    if (tops.isNotEmpty && bottoms.isEmpty && dresses.isEmpty) {
      return const <OutfitSuggestion>[];
    }

    // Optional pieces: attach at most one layer and one extra, chosen
    // deterministically (first colour-compatible candidate in sorted
    // order). Must-include layers/extras are always attached.
    Garment? pickLayer(Garment anchor) {
      if (mustLayer != null) return mustLayer;
      for (final layer in layers) {
        if (areColorsCompatible(layer.primaryColor, anchor.primaryColor)
            .compatible) {
          return layer;
        }
      }
      return null;
    }

    Garment? pickExtra(Garment anchor) {
      for (final extra in extrasPool) {
        if (mustExtras.any((g) => g.id == extra.id)) continue;
        if (areColorsCompatible(extra.primaryColor, anchor.primaryColor)
            .compatible) {
          return extra;
        }
      }
      return null;
    }

    // --- Generate combinations ----------------------------------------
    final suggestions = <OutfitSuggestion>[];
    final seenCombos = <String>{};

    void consider(List<Garment> core, List<String> rationaleParts) {
      if (suggestions.length >= limit) return;
      final garments = List<Garment>.of(core);

      final layer = pickLayer(core.first);
      if (layer != null && !garments.any((g) => g.id == layer.id)) {
        garments.add(layer);
      }
      for (final extra in mustExtras) {
        if (!garments.any((g) => g.id == extra.id)) garments.add(extra);
      }
      if (mustExtras.isEmpty) {
        final extra = pickExtra(core.first);
        if (extra != null && !garments.any((g) => g.id == extra.id)) {
          garments.add(extra);
        }
      }

      final idSet = garments.map((g) => g.id).toSet();
      // Skip anything already shown, and de-duplicate within this call.
      if (recentlyShown.any((shown) => _setEquals(shown, idSet))) return;
      if (!seenCombos.add(idSet.join('|'))) return;

      final parts = List<String>.of(rationaleParts);
      if (layer != null) {
        parts.add('The ${layer.name} adds a layer on top.');
      }
      if (occasion != null) {
        parts.add('Picked for $occasion wear.');
      }
      if (season != null) {
        parts.add('Suited to $season weather.');
      }
      suggestions.add(OutfitSuggestion(
        garments: List<Garment>.unmodifiable(garments),
        rationale: parts.join(' '),
      ));
    }

    // Order candidates deterministically, or reproducibly shuffled.
    List<Garment> ordered(List<Garment> items) {
      final copy = List<Garment>.of(items);
      if (seed != null) copy.shuffle(Random(seed));
      return copy;
    }

    final shoes = ordered(footwearPool);

    // Dress outfits: dress + footwear, no bottom.
    for (final dress in ordered(dresses)) {
      for (final shoe in shoes) {
        if (suggestions.length >= limit) break;
        final check =
            areColorsCompatible(dress.primaryColor, shoe.primaryColor);
        if (!check.compatible) continue;
        consider(
          <Garment>[dress, shoe],
          <String>[
            '${_capitalise(dress.primaryColor)} dress with '
                '${shoe.primaryColor} footwear: ${check.reason}',
          ],
        );
      }
    }

    // Top + bottom + footwear outfits.
    for (final top in ordered(tops)) {
      for (final bottom in ordered(bottoms)) {
        for (final shoe in shoes) {
          if (suggestions.length >= limit) break;
          final topBottom =
              areColorsCompatible(top.primaryColor, bottom.primaryColor);
          if (!topBottom.compatible) continue;
          final topShoe =
              areColorsCompatible(top.primaryColor, shoe.primaryColor);
          if (!topShoe.compatible) continue;
          final bottomShoe =
              areColorsCompatible(bottom.primaryColor, shoe.primaryColor);
          if (!bottomShoe.compatible) continue;
          consider(
            <Garment>[top, bottom, shoe],
            <String>[
              '${_capitalise(top.primaryColor)} ${_slotWord(top)} pairs '
                  'with ${bottom.primaryColor} ${_slotWord(bottom)} — '
                  '${_clause(topBottom.reason)}',
              'The ${shoe.primaryColor} footwear works with both: '
                  '${_clause(bottomShoe.reason)}',
            ],
          );
        }
        if (suggestions.length >= limit) break;
      }
      if (suggestions.length >= limit) break;
    }

    return suggestions;
  }

  static int _byNameThenId(Garment a, Garment b) {
    final byName = a.name.toLowerCase().compareTo(b.name.toLowerCase());
    return byName != 0 ? byName : a.id.compareTo(b.id);
  }

  static bool _equalsIgnoreCase(String a, String b) =>
      a.trim().toLowerCase() == b.trim().toLowerCase();

  static bool _setEquals(Set<String> a, Set<String> b) =>
      a.length == b.length && a.containsAll(b);

  /// Singular noun for a garment's slot, used in rationale sentences.
  static String _slotWord(Garment g) {
    switch (g.category) {
      case GarmentCategory.tops:
        return 'top';
      case GarmentCategory.shirts:
        return 'shirt';
      case GarmentCategory.tshirts:
        return 't-shirt';
      case GarmentCategory.trousers:
        return 'trousers';
      case GarmentCategory.jeans:
        return 'jeans';
      case GarmentCategory.skirts:
        return 'skirt';
      case GarmentCategory.dresses:
        return 'dress';
      default:
        return 'piece';
    }
  }

  static String _capitalise(String s) =>
      s.isEmpty ? s : '${s[0].toUpperCase()}${s.substring(1)}';

  /// Turns a standalone reason sentence into a clause that can follow
  /// an em dash: lowercases the first letter and drops the final period.
  static String _clause(String sentence) {
    var text = sentence.trim();
    if (text.endsWith('.')) text = text.substring(0, text.length - 1);
    if (text.isEmpty) return text;
    return '${text[0].toLowerCase()}${text.substring(1)}';
  }
}
