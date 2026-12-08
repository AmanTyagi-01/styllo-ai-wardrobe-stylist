/// Explainable colour-compatibility rules for SwipeWardrobe.
///
/// This is a small, transparent rule system — not a black box and not a
/// fake "AI confidence score". Every verdict comes with a human-readable
/// [ColorMatchResult.reason] that names the actual rule that fired, so
/// the UI can honestly explain *why* two garments were paired.
///
/// Rules, checked in order:
/// 1. Same colour → monochrome pairing, always compatible.
/// 2. An explicit clash pair → incompatible.
/// 3. A neutral on either side → compatible (neutrals go with anything).
/// 4. A known complementary pair → compatible (opposites balance).
/// 5. Same colour family → compatible (analogous harmony).
/// 6. Anything else → compatible, but the reason says plainly that no
///    specific harmony rule fired; only explicit clash rules ever make
///    a pairing incompatible.
///
/// Colours we have no rules for are treated as wildcards (compatible,
/// with a reason that admits the gap) rather than silently blocking
/// outfits or inventing a verdict.
library;

/// Broad colour families used by the rule system.
enum ColorFamily {
  neutral,
  warm,
  cool,
  earth,
  jewel,
  pastel,
  unknown;

  /// Short human-readable label, e.g. "warm" for use in sentences.
  String get label {
    switch (this) {
      case ColorFamily.neutral:
        return 'neutral';
      case ColorFamily.warm:
        return 'warm';
      case ColorFamily.cool:
        return 'cool';
      case ColorFamily.earth:
        return 'earthy';
      case ColorFamily.jewel:
        return 'jewel';
      case ColorFamily.pastel:
        return 'pastel';
      case ColorFamily.unknown:
        return 'unknown';
    }
  }
}

/// The outcome of comparing two colours.
class ColorMatchResult {
  const ColorMatchResult({
    required this.compatible,
    required this.reason,
    required this.colorA,
    required this.colorB,
    required this.familyA,
    required this.familyB,
  });

  /// Whether the two colours can be worn together under our rules.
  final bool compatible;

  /// A full, human-readable sentence explaining the verdict, suitable
  /// for showing to the user verbatim.
  final String reason;

  /// The two colour names as supplied (after trimming).
  final String colorA;
  final String colorB;

  /// The resolved families of [colorA] and [colorB].
  final ColorFamily familyA;
  final ColorFamily familyB;

  @override
  String toString() =>
      'ColorMatchResult(compatible: $compatible, reason: $reason)';
}

/// Known colour name → family.
///
/// Keys are normalised names (lowercase, single spaces). Modifier words
/// such as "dark" or "light" are stripped before lookup, so "dark blue"
/// resolves through "blue".
const Map<String, ColorFamily> _colorFamilies = <String, ColorFamily>{
  // Neutrals — go with everything.
  'black': ColorFamily.neutral,
  'white': ColorFamily.neutral,
  'ivory': ColorFamily.neutral,
  'cream': ColorFamily.neutral,
  'off white': ColorFamily.neutral,
  'grey': ColorFamily.neutral,
  'gray': ColorFamily.neutral,
  'charcoal': ColorFamily.neutral,
  'silver': ColorFamily.neutral,
  'beige': ColorFamily.neutral,
  'tan': ColorFamily.neutral,
  'camel': ColorFamily.neutral,
  'sand': ColorFamily.neutral,
  'taupe': ColorFamily.neutral,
  'stone': ColorFamily.neutral,
  // Warm.
  'red': ColorFamily.warm,
  'orange': ColorFamily.warm,
  'yellow': ColorFamily.warm,
  'coral': ColorFamily.warm,
  'gold': ColorFamily.warm,
  'mustard': ColorFamily.warm,
  'amber': ColorFamily.warm,
  // Cool.
  'blue': ColorFamily.cool,
  'navy': ColorFamily.cool,
  'green': ColorFamily.cool,
  'teal': ColorFamily.cool,
  'turquoise': ColorFamily.cool,
  'purple': ColorFamily.cool,
  'violet': ColorFamily.cool,
  'indigo': ColorFamily.cool,
  // Earth.
  'brown': ColorFamily.earth,
  'olive': ColorFamily.earth,
  'khaki': ColorFamily.earth,
  'rust': ColorFamily.earth,
  'terracotta': ColorFamily.earth,
  'chocolate': ColorFamily.earth,
  'coffee': ColorFamily.earth,
  // Jewel.
  'emerald': ColorFamily.jewel,
  'burgundy': ColorFamily.jewel,
  'wine': ColorFamily.jewel,
  'plum': ColorFamily.jewel,
  'sapphire': ColorFamily.jewel,
  'ruby': ColorFamily.jewel,
  'amethyst': ColorFamily.jewel,
  'magenta': ColorFamily.jewel,
  'maroon': ColorFamily.jewel,
  // Pastel.
  'pink': ColorFamily.pastel,
  'lavender': ColorFamily.pastel,
  'mint': ColorFamily.pastel,
  'peach': ColorFamily.pastel,
  'blush': ColorFamily.pastel,
  'lilac': ColorFamily.pastel,
  'rose': ColorFamily.pastel,
};

/// Neutrals with a warm undertone. Two of these together read as a soft,
/// warm-neutral palette (the classic ivory + beige combination).
const Set<String> _warmNeutrals = <String>{
  'ivory',
  'cream',
  'beige',
  'tan',
  'camel',
  'sand',
  'taupe',
  'stone',
};

/// Complementary pairs: colours opposite each other on the colour
/// wheel. Stored as two-element sets of normalised colour names.
const List<Set<String>> _complementaryPairs = <Set<String>>[
  <String>{'blue', 'orange'},
  <String>{'purple', 'yellow'},
  <String>{'violet', 'yellow'},
  <String>{'red', 'green'},
  <String>{'teal', 'coral'},
];

/// Clash pairs: combinations our rules actively avoid, with the reason
/// given in [_clashReasons] keyed by the same two-element set.
const List<Set<String>> _clashPairs = <Set<String>>[
  <String>{'red', 'pink'},
  <String>{'orange', 'pink'},
  <String>{'black', 'navy'},
  <String>{'brown', 'grey'},
  <String>{'brown', 'gray'},
];

const Map<String, String> _clashExplanations = <String, String>{
  'pink|red':
      'red and pink sit so close in hue that they fight for attention '
          'instead of harmonising',
  'orange|pink':
      'orange and pink are both loud, warm-leaning hues that clash '
          'rather than complement',
  'black|navy':
      'black and navy are both very dark shades that blur together '
          'without giving each other contrast',
  'brown|grey':
      'warm brown and cool grey pull in opposite temperature directions '
          'and tend to look muddy together',
  'brown|gray':
      'warm brown and cool grey pull in opposite temperature directions '
          'and tend to look muddy together',
};

/// Leading words that describe shade rather than hue; stripped before
/// family lookup ("dark blue" → "blue", "hot pink" → "pink").
const Set<String> _modifiers = <String>{
  'dark',
  'light',
  'pale',
  'deep',
  'bright',
  'neon',
  'pastel',
  'baby',
  'dusty',
  'hot',
  'soft',
  'royal',
  'sky',
  'forest',
  'olive', // handled below only if the remainder is a known colour
};

/// Normalises a colour name for lookup: lowercase, underscores and
/// hyphens become spaces, whitespace is collapsed, and leading shade
/// modifiers are stripped while a known colour remains.
String normalizeColorName(String color) {
  var name = color
      .toLowerCase()
      .replaceAll('_', ' ')
      .replaceAll('-', ' ')
      .trim()
      .replaceAll(RegExp(r'\s+'), ' ');
  // Strip leading modifiers one at a time, but only while what remains
  // is still a plausible colour phrase (never strip the last word).
  while (true) {
    final firstSpace = name.indexOf(' ');
    if (firstSpace <= 0) break;
    final head = name.substring(0, firstSpace);
    final rest = name.substring(firstSpace + 1);
    if (_modifiers.contains(head) && rest.isNotEmpty) {
      // "olive green" should stay a green; "olive" alone is a colour,
      // so only strip when the remainder resolves to a known colour.
      if (_colorFamilies.containsKey(rest) || rest.contains(' ')) {
        name = rest;
        continue;
      }
    }
    break;
  }
  return name;
}

/// Returns the [ColorFamily] for a colour name, or
/// [ColorFamily.unknown] if we have no rule for it.
ColorFamily colorFamilyOf(String color) {
  return _colorFamilies[normalizeColorName(color)] ?? ColorFamily.unknown;
}

bool _isWarmNeutral(String normalizedName) =>
    _warmNeutrals.contains(normalizedName);

String _display(String color) => color.trim().isEmpty ? 'this colour' : color.trim();

/// Compares two colours and reports whether they can be worn together,
/// with a plain-language explanation of the rule that decided it.
ColorMatchResult areColorsCompatible(String a, String b) {
  final nameA = normalizeColorName(a);
  final nameB = normalizeColorName(b);
  final familyA = _colorFamilies[nameA] ?? ColorFamily.unknown;
  final familyB = _colorFamilies[nameB] ?? ColorFamily.unknown;
  final labelA = _display(a);
  final labelB = _display(b);

  ColorMatchResult result(bool compatible, String reason) => ColorMatchResult(
        compatible: compatible,
        reason: reason,
        colorA: a.trim(),
        colorB: b.trim(),
        familyA: familyA,
        familyB: familyB,
      );

  // 1. Same colour: monochrome pairing.
  if (nameA.isNotEmpty && nameA == nameB) {
    return result(
      true,
      '$labelA with $labelB is a monochrome pairing — wearing one colour '
      'head-to-toe always looks intentional.',
    );
  }

  // Unknown colours: honest wildcard, never a fabricated verdict.
  if (familyA == ColorFamily.unknown || familyB == ColorFamily.unknown) {
    final unknown = familyA == ColorFamily.unknown ? labelA : labelB;
    return result(
      true,
      'We don\'t have colour rules for "$unknown" yet, so we treat it as '
      'a wildcard instead of blocking the outfit.',
    );
  }

  // 2. Explicit clash pairs.
  final pairKey = (<String>[nameA, nameB]..sort()).join('|');
  if (_clashPairs.any((pair) => pair.contains(nameA) && pair.contains(nameB))) {
    final explanation = _clashExplanations[pairKey] ??
        '$labelA and $labelB are a known clash';
    return result(false, 'Avoid this pairing: $explanation.');
  }

  // 3. Neutrals go with everything.
  if (familyA == ColorFamily.neutral && familyB == ColorFamily.neutral) {
    if (_isWarmNeutral(nameA) && _isWarmNeutral(nameB)) {
      return result(
        true,
        '$labelA and $labelB are both warm neutrals, so they layer '
        'softly together.',
      );
    }
    return result(
      true,
      '$labelA and $labelB are both neutrals, which always sit '
      'comfortably together.',
    );
  }
  if (familyA == ColorFamily.neutral || familyB == ColorFamily.neutral) {
    final neutral = familyA == ColorFamily.neutral ? labelA : labelB;
    final other = familyA == ColorFamily.neutral ? labelB : labelA;
    return result(
      true,
      '$neutral is a neutral, so it pairs with almost anything — '
      'including $other.',
    );
  }

  // 4. Complementary pairs.
  if (_complementaryPairs
      .any((pair) => pair.contains(nameA) && pair.contains(nameB))) {
    return result(
      true,
      '$labelA and $labelB are complementary colours — opposites on the '
      'colour wheel that balance each other out.',
    );
  }

  // 5. Same family: analogous harmony.
  if (familyA == familyB) {
    return result(
      true,
      '$labelA and $labelB are both ${familyA.label} tones, so they '
      'harmonise naturally.',
    );
  }

  // 6. No specific rule fired and no clash: allowed, stated honestly.
  return result(
    true,
    '$labelA (${familyA.label}) and $labelB (${familyB.label}) come from '
    'different colour families, but no clash rule applies to them, so '
    'they can be worn together.',
  );
}
