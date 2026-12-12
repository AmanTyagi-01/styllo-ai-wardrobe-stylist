// Run with: flutter test (package:test is re-exported via flutter_test in the app pubspec)
import 'package:test/test.dart';

import 'package:swipewardrobe/core/logic/color_compatibility.dart';

void main() {
  group('areColorsCompatible', () {
    test('a neutral goes with anything', () {
      final result = areColorsCompatible('black', 'orange');
      expect(result.compatible, isTrue);
      expect(result.reason, contains('neutral'));
      expect(result.familyA, ColorFamily.neutral);
    });

    test('two warm neutrals are called out as warm neutrals', () {
      final result = areColorsCompatible('ivory', 'beige');
      expect(result.compatible, isTrue);
      expect(result.reason, contains('warm neutrals'));
    });

    test('a complementary pair is compatible', () {
      final result = areColorsCompatible('blue', 'orange');
      expect(result.compatible, isTrue);
      expect(result.reason, contains('complementary'));
    });

    test('a known clash pair is incompatible', () {
      final result = areColorsCompatible('red', 'pink');
      expect(result.compatible, isFalse);
      expect(result.reason, contains('Avoid this pairing'));
    });

    test('the same colour is a compatible monochrome pairing', () {
      final result = areColorsCompatible('navy', 'navy');
      expect(result.compatible, isTrue);
      expect(result.reason, contains('monochrome'));
    });

    test('same-family colours harmonise', () {
      final result = areColorsCompatible('red', 'orange');
      expect(result.compatible, isTrue);
      expect(result.familyA, ColorFamily.warm);
      expect(result.familyB, ColorFamily.warm);
    });

    test('shade modifiers are stripped before lookup', () {
      expect(colorFamilyOf('dark blue'), ColorFamily.cool);
      expect(colorFamilyOf('light pink'), ColorFamily.pastel);
    });

    test('unknown colours are treated as an honest wildcard', () {
      final result = areColorsCompatible('zebra print', 'blue');
      expect(result.familyA, ColorFamily.unknown);
      // We never fabricate a verdict for colours we have no rules for:
      // the pairing is allowed, but the reason admits the gap.
      expect(result.compatible, isTrue);
      expect(result.reason, contains('wildcard'));
      expect(result.reason, contains('zebra print'));
    });
  });
}
