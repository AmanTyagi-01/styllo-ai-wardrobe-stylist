/// Theme tests: exact Obsidian Rose (dark) and Rose Ivory (light)
/// tokens, per-theme typography, theme switching and persistence.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:swipewardrobe/core/data/local_store.dart';
import 'package:swipewardrobe/core/models/user_preferences.dart';
import 'package:swipewardrobe/main.dart';
import 'package:swipewardrobe/state/app_state.dart';
import 'package:swipewardrobe/theme/app_theme.dart';

void main() {
  group('Dark theme — Obsidian Rose tokens', () {
    final theme = AppTheme.dark();
    final scheme = theme.colorScheme;

    test('uses the exact user-specified palette', () {
      expect(theme.scaffoldBackgroundColor, const Color(0xFF09090B));
      expect(scheme.surface, const Color(0xFF151416)); // Charcoal
      expect(theme.cardTheme.color, const Color(0xFF211015)); // Dark Plum
      expect(scheme.surfaceContainerHigh, const Color(0xFF2B1820));
      expect(scheme.primary, const Color(0xFF501E2B)); // Deep Burgundy
      expect(scheme.secondary, const Color(0xFFC58D83)); // Rose Gold
      expect(scheme.onSurface, const Color(0xFFF5EEE9)); // Warm Ivory
      expect(scheme.onSurfaceVariant, const Color(0xFFA99B98)); // Taupe
      expect(scheme.outline, const Color(0xFF38252A)); // Dark Rose
      expect(scheme.outlineVariant, const Color(0xFF38252A));
      expect(scheme.brightness, Brightness.dark);
    });

    test('navigation bar uses charcoal with a dark-rose indicator', () {
      expect(theme.navigationBarTheme.backgroundColor,
          const Color(0xFF151416));
      expect(theme.navigationBarTheme.indicatorColor,
          const Color(0xFF38252A));
    });

    test('dark typography is Playfair Display + Plus Jakarta Sans', () {
      expect(theme.textTheme.displaySmall?.fontFamily, 'Playfair Display');
      expect(theme.textTheme.headlineMedium?.fontFamily, 'Playfair Display');
      expect(theme.textTheme.bodyMedium?.fontFamily, 'Plus Jakarta Sans');
      expect(theme.textTheme.bodyMedium?.color, const Color(0xFFF5EEE9));
    });
  });

  group('Light theme — Rose Ivory tokens', () {
    final theme = AppTheme.light();
    final scheme = theme.colorScheme;

    test('uses the exact Rose Ivory palette', () {
      expect(theme.scaffoldBackgroundColor, const Color(0xFFF5EEE9));
      expect(scheme.surface, const Color(0xFFEDE3DD));
      expect(theme.cardTheme.color, const Color(0xFFFFFAF7));
      expect(scheme.surfaceContainerHighest, const Color(0xFFF2E9E4));
      expect(scheme.primary, const Color(0xFF501E2B)); // Deep Burgundy
      expect(scheme.onPrimary, const Color(0xFFFFFFFF));
      expect(scheme.secondary, const Color(0xFFA96F67));
      expect(scheme.tertiary, const Color(0xFFC58D83)); // Rose Gold
      expect(scheme.onSurface, const Color(0xFF24191B));
      expect(scheme.onSurfaceVariant, const Color(0xFF746665));
      expect(scheme.outline, const Color(0xFFD8C7C2));
      expect(scheme.brightness, Brightness.light);
    });

    test('light and dark themes are genuinely different', () {
      final dark = AppTheme.dark();
      expect(theme.scaffoldBackgroundColor,
          isNot(dark.scaffoldBackgroundColor));
      expect(theme.cardTheme.color, isNot(dark.cardTheme.color));
      expect(scheme.onSurface, isNot(dark.colorScheme.onSurface));
      // …but they share the brand primary.
      expect(scheme.primary, dark.colorScheme.primary);
    });

    test('light typography is EB Garamond + Manrope', () {
      expect(theme.textTheme.displaySmall?.fontFamily, 'EB Garamond');
      expect(theme.textTheme.bodyMedium?.fontFamily, 'Manrope');
      expect(theme.textTheme.bodyMedium?.color, const Color(0xFF24191B));
    });
  });

  group('Theme switching & persistence', () {
    test('theme preference round-trips through the repository', () async {
      final repo = WardrobeRepository(InMemoryLocalStore());
      await repo.savePreferences(
        const UserPreferences(themeMode: UserPreferences.themeDark),
      );
      final loaded = await repo.loadPreferences();
      expect(loaded.themeMode, UserPreferences.themeDark);
    });

    test('invalid stored theme falls back to system', () {
      final decoded = UserPreferences.fromJson(
        const <String, Object?>{'themeMode': 'banana'},
      );
      expect(decoded.themeMode, UserPreferences.themeSystem);
    });

    testWidgets('app applies the stored dark theme at boot',
        (tester) async {
      final state = AppState(WardrobeRepository(InMemoryLocalStore()));
      await state.init();
      await state.updatePreferences(state.preferences.copyWith(
        themeMode: UserPreferences.themeDark,
        onboardingComplete: true,
      ));
      await tester.pumpWidget(SwipeWardrobeApp(state: state));
      await tester.pump();
      final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
      expect(app.themeMode, ThemeMode.dark);
      expect(app.darkTheme?.scaffoldBackgroundColor,
          const Color(0xFF09090B));
      expect(app.theme?.scaffoldBackgroundColor, const Color(0xFFF5EEE9));
    });

    testWidgets('switching the preference re-themes the app immediately',
        (tester) async {
      final state = AppState(WardrobeRepository(InMemoryLocalStore()));
      await state.init();
      await state.updatePreferences(state.preferences.copyWith(
        themeMode: UserPreferences.themeLight,
        onboardingComplete: true,
      ));
      await tester.pumpWidget(SwipeWardrobeApp(state: state));
      await tester.pump();
      var app = tester.widget<MaterialApp>(find.byType(MaterialApp));
      expect(app.themeMode, ThemeMode.light);

      await state.updatePreferences(state.preferences.copyWith(
        themeMode: UserPreferences.themeDark,
      ));
      await tester.pump();
      app = tester.widget<MaterialApp>(find.byType(MaterialApp));
      expect(app.themeMode, ThemeMode.dark);
    });
  });
}
