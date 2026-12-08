/// SwipeWardrobe's theme system — the "Obsidian Rose" brand identity.
///
/// Two genuinely different themes share one brand:
///
/// DARK — "Obsidian Rose": obsidian black, charcoal, dark plum,
/// deep burgundy and rose gold. Type: Playfair Display headlines,
/// Plus Jakarta Sans body.
///
/// LIGHT — "Rose Ivory": warm ivory, soft cream cards, the same
/// deep burgundy and rose gold accents, dark plum typography.
/// Type: EB Garamond headlines, Manrope body.
///
/// All colours are centralized here as semantic tokens; screens use
/// `Theme.of(context).colorScheme` and never hardcode palette values.
/// Font files are bundled by the app (see pubspec).
library;

import 'package:flutter/material.dart';

/// The brand palette as raw colour constants + semantic tokens.
abstract final class AppColors {
  // --- Obsidian Rose (dark) ---------------------------------------------------
  static const Color roseBackground = Color(0xFF09090B); // Obsidian Black
  static const Color roseSurface = Color(0xFF151416); // Charcoal
  static const Color roseCard = Color(0xFF211015); // Dark Plum
  static const Color roseElevated = Color(0xFF2B1820); // Elevated surface
  static const Color rosePrimary = Color(0xFF501E2B); // Deep Burgundy
  static const Color roseAccent = Color(0xFFC58D83); // Rose Gold
  static const Color roseText = Color(0xFFF5EEE9); // Warm Ivory
  static const Color roseMutedText = Color(0xFFA99B98); // Muted Taupe
  static const Color roseBorder = Color(0xFF38252A); // Dark Rose
  static const Color roseError = Color(0xFFD98C8C); // readable red on black

  // --- Rose Ivory (light) ------------------------------------------------------
  static const Color ivoryBackground = Color(0xFFF5EEE9); // Warm Ivory
  static const Color ivorySurface = Color(0xFFEDE3DD); // Secondary background
  static const Color ivoryCard = Color(0xFFFFFAF7); // Primary card
  static const Color ivorySecondaryCard = Color(0xFFF2E9E4); // Secondary card
  static const Color ivoryPrimary = Color(0xFF501E2B); // Deep Burgundy
  static const Color ivoryAccent = Color(0xFFA96F67); // Secondary accent
  static const Color ivoryHighlight = Color(0xFFC58D83); // Rose Gold highlight
  static const Color ivoryText = Color(0xFF24191B); // Dark plum text
  static const Color ivoryMutedText = Color(0xFF746665); // Secondary text
  static const Color ivoryBorder = Color(0xFFD8C7C2); // Borders
  static const Color ivoryOnSelected = Color(0xFFFFFFFF); // Selected text

  // --- Semantic tokens (dark values; light values live in the light scheme) ---
  static const Color appBackground = roseBackground;
  static const Color secondaryBackground = roseSurface;
  static const Color cardBackground = roseCard;
  static const Color elevatedSurface = roseElevated;
  static const Color primaryText = roseText;
  static const Color secondaryText = roseMutedText;
  static const Color border = roseBorder;
  static const Color selectedState = rosePrimary;
  static const Color success = Color(0xFF4E7B58);
  static const Color warning = Color(0xFFC49045);
  static const Color stitchError = Color(0xFFA84E4E);

  // --- Garment placeholder palette (within the brand palette) -----------------
  // Used for garments without a photo. Plum shades in dark contexts;
  // the icon colour is rose gold.
  static const Color softCream = Color(0xFF241318);
  static const Color stoneGrey = Color(0xFF332026);
  static const Color taupe = Color(0xFF5A3038);
  static const Color beige = Color(0xFF2E1B21);
  static const Color sand = Color(0xFF38252A);
  static const Color champagne = Color(0xFF4A2430);
  static const Color espresso = roseAccent;

  // --- Legacy Stitch tokens (kept for compatibility) ---------------------------
  static const Color obsidian = Color(0xFF171717);
  static const Color mutedChampagne = Color(0xFFC6A779);
  static const Color mutedPlum = Color(0xFF705665);
  static const Color warmIvory = Color(0xFFF7F5F0);
  static const Color linen = Color(0xFFFBF9F4);
  static const Color darkChampagne = Color(0xFFD4B996);
  static const Color darkLavender = Color(0xFF9E86A8);
  static const Color paleChampagne = Color(0xFFEAD8C3);
  static const Color deepObsidian = Color(0xFF0B0B0C);
  static const Color darkBackground = Color(0xFF161618);
  static const Color ivory = warmIvory;
  static const Color cream = softCream;
  static const Color camel = mutedChampagne;
  static const Color brown = Color(0xFF6B4A2B);
  static const Color charcoal = Color(0xFF292929);
  static const Color ink = obsidian;
  static const Color darkBg = darkBackground;
  static const Color darkSurface = Color(0xFF1F1F21);
  static const Color darkSurfaceHigh = Color(0xFF2A2A2C);
  static const Color lavender = darkLavender;
  static const Color emerald = success;
  static const Color errorRed = stitchError;
}

/// Builds the light ("Rose Ivory") and dark ("Obsidian Rose")
/// [ThemeData] for the app. Both share the burgundy/rose-gold brand
/// accents; surfaces and typography colours are genuinely different.
abstract final class AppTheme {
  // Light theme typefaces.
  static const String _lightDisplayFont = 'EB Garamond';
  static const List<String> _lightDisplayFallback = <String>[
    'Playfair Display',
    'Georgia',
    'serif',
  ];
  static const String _lightBodyFont = 'Manrope';
  static const List<String> _lightBodyFallback = <String>[
    'Plus Jakarta Sans',
    'sans-serif',
  ];

  // Dark theme typefaces.
  static const String _darkDisplayFont = 'Playfair Display';
  static const List<String> _darkDisplayFallback = <String>[
    'EB Garamond',
    'Georgia',
    'serif',
  ];
  static const String _darkBodyFont = 'Plus Jakarta Sans';
  static const List<String> _darkBodyFallback = <String>[
    'Manrope',
    'sans-serif',
  ];

  static TextTheme _textTheme({
    required Color onSurface,
    required String displayFont,
    required List<String> displayFallback,
    required String bodyFont,
    required List<String> bodyFallback,
  }) {
    TextStyle display(TextStyle base, {double? letterSpacing}) {
      return base.copyWith(
        fontFamily: displayFont,
        fontFamilyFallback: displayFallback,
        color: onSurface,
        letterSpacing: letterSpacing,
      );
    }

    final base = TextTheme(
      bodyLarge: TextStyle(
        fontFamily: bodyFont,
        fontFamilyFallback: bodyFallback,
        color: onSurface,
      ),
      bodyMedium: TextStyle(
        fontFamily: bodyFont,
        fontFamilyFallback: bodyFallback,
        color: onSurface,
      ),
      bodySmall: TextStyle(
        fontFamily: bodyFont,
        fontFamilyFallback: bodyFallback,
        color: onSurface,
      ),
      labelLarge: TextStyle(
        fontFamily: bodyFont,
        fontFamilyFallback: bodyFallback,
        color: onSurface,
      ),
    );
    return base.copyWith(
      displayLarge: display(
        const TextStyle(fontSize: 40, fontWeight: FontWeight.w500),
        letterSpacing: 0.5,
      ),
      displayMedium: display(
        const TextStyle(fontSize: 32, fontWeight: FontWeight.w500),
        letterSpacing: 0.4,
      ),
      displaySmall: display(
        const TextStyle(fontSize: 26, fontWeight: FontWeight.w500),
        letterSpacing: 0.3,
      ),
      headlineLarge: display(
        const TextStyle(fontSize: 24, fontWeight: FontWeight.w600),
        letterSpacing: 0.3,
      ),
      headlineMedium: display(
        const TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
        letterSpacing: 0.2,
      ),
      headlineSmall: display(
        const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
        letterSpacing: 0.2,
      ),
      titleLarge: display(
        const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
        letterSpacing: 0.2,
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // DARK — Obsidian Rose
  // ---------------------------------------------------------------------------
  static ThemeData dark() {
    const scheme = ColorScheme(
      brightness: Brightness.dark,
      primary: AppColors.rosePrimary,
      onPrimary: AppColors.roseText,
      primaryContainer: AppColors.roseBorder,
      onPrimaryContainer: AppColors.roseText,
      secondary: AppColors.roseAccent,
      onSecondary: AppColors.roseBackground,
      secondaryContainer: AppColors.rosePrimary,
      onSecondaryContainer: AppColors.roseText,
      tertiary: AppColors.roseAccent,
      onTertiary: AppColors.roseBackground,
      tertiaryContainer: AppColors.roseElevated,
      onTertiaryContainer: AppColors.roseAccent,
      error: AppColors.roseError,
      onError: AppColors.roseBackground,
      errorContainer: AppColors.rosePrimary,
      onErrorContainer: AppColors.roseText,
      surface: AppColors.roseSurface,
      onSurface: AppColors.roseText,
      surfaceDim: AppColors.roseBackground,
      surfaceBright: AppColors.roseElevated,
      surfaceContainerLowest: AppColors.roseBackground,
      surfaceContainerLow: AppColors.roseSurface,
      surfaceContainer: AppColors.roseSurface,
      surfaceContainerHigh: AppColors.roseElevated,
      surfaceContainerHighest: AppColors.roseCard,
      onSurfaceVariant: AppColors.roseMutedText,
      outline: AppColors.roseBorder,
      outlineVariant: AppColors.roseBorder,
      inverseSurface: AppColors.roseText,
      onInverseSurface: AppColors.ivoryText,
      inversePrimary: AppColors.rosePrimary,
      shadow: Colors.black,
      scrim: Colors.black,
    );
    return _base(
      scheme,
      scaffold: AppColors.roseBackground,
      cardSurface: AppColors.roseCard,
      displayFont: _darkDisplayFont,
      displayFallback: _darkDisplayFallback,
      bodyFont: _darkBodyFont,
      bodyFallback: _darkBodyFallback,
      progressColor: AppColors.roseAccent,
    );
  }

  // ---------------------------------------------------------------------------
  // LIGHT — Rose Ivory
  // ---------------------------------------------------------------------------
  static ThemeData light() {
    const scheme = ColorScheme(
      brightness: Brightness.light,
      primary: AppColors.ivoryPrimary,
      onPrimary: AppColors.ivoryOnSelected,
      primaryContainer: AppColors.ivorySecondaryCard,
      onPrimaryContainer: AppColors.ivoryText,
      secondary: AppColors.ivoryAccent,
      onSecondary: AppColors.ivoryOnSelected,
      secondaryContainer: AppColors.ivoryPrimary,
      onSecondaryContainer: AppColors.ivoryOnSelected,
      tertiary: AppColors.ivoryHighlight,
      onTertiary: AppColors.ivoryText,
      tertiaryContainer: AppColors.ivorySecondaryCard,
      onTertiaryContainer: AppColors.ivoryPrimary,
      error: AppColors.stitchError,
      onError: AppColors.ivoryOnSelected,
      errorContainer: Color(0xFFF6DEDE),
      onErrorContainer: Color(0xFF5F1D1D),
      surface: AppColors.ivorySurface,
      onSurface: AppColors.ivoryText,
      surfaceDim: AppColors.ivorySurface,
      surfaceBright: AppColors.ivoryCard,
      surfaceContainerLowest: AppColors.ivoryCard,
      surfaceContainerLow: AppColors.ivorySurface,
      surfaceContainer: AppColors.ivorySurface,
      surfaceContainerHigh: AppColors.ivorySecondaryCard,
      surfaceContainerHighest: AppColors.ivorySecondaryCard,
      onSurfaceVariant: AppColors.ivoryMutedText,
      outline: AppColors.ivoryBorder,
      outlineVariant: AppColors.ivoryBorder,
      inverseSurface: AppColors.ivoryText,
      onInverseSurface: AppColors.ivoryBackground,
      inversePrimary: AppColors.ivoryHighlight,
      shadow: Colors.black,
      scrim: Colors.black,
    );
    return _base(
      scheme,
      scaffold: AppColors.ivoryBackground,
      cardSurface: AppColors.ivoryCard,
      displayFont: _lightDisplayFont,
      displayFallback: _lightDisplayFallback,
      bodyFont: _lightBodyFont,
      bodyFallback: _lightBodyFallback,
      progressColor: AppColors.ivoryPrimary,
    );
  }

  static ThemeData _base(
    ColorScheme scheme, {
    required Color scaffold,
    required Color cardSurface,
    required String displayFont,
    required List<String> displayFallback,
    required String bodyFont,
    required List<String> bodyFallback,
    required Color progressColor,
  }) {
    final onSurface = scheme.onSurface;
    final borderRadius = BorderRadius.circular(14);
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: scaffold,
      fontFamily: bodyFont,
      fontFamilyFallback: bodyFallback,
      textTheme: _textTheme(
        onSurface: onSurface,
        displayFont: displayFont,
        displayFallback: displayFallback,
        bodyFont: bodyFont,
        bodyFallback: bodyFallback,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        foregroundColor: onSurface,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontFamily: displayFont,
          fontFamilyFallback: displayFallback,
          fontSize: 19,
          fontWeight: FontWeight.w600,
          letterSpacing: 2.5,
          color: onSurface,
        ),
      ),
      cardTheme: CardThemeData(
        color: cardSurface,
        elevation: 0,
        margin: const EdgeInsets.symmetric(vertical: 6),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: scheme.outlineVariant),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: scheme.surfaceContainerHighest,
        selectedColor: scheme.secondaryContainer,
        labelStyle: TextStyle(
          fontFamily: bodyFont,
          fontFamilyFallback: bodyFallback,
          color: onSurface,
          fontSize: 13,
        ),
        side: BorderSide(color: scheme.outlineVariant),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          shape: RoundedRectangleBorder(borderRadius: borderRadius),
          padding:
              const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
          textStyle: TextStyle(
            fontFamily: bodyFont,
            fontFamilyFallback: bodyFallback,
            fontSize: 15,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.4,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          shape: RoundedRectangleBorder(borderRadius: borderRadius),
          padding:
              const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
          side: BorderSide(color: scheme.outline),
          textStyle: TextStyle(
            fontFamily: bodyFont,
            fontFamilyFallback: bodyFallback,
            fontSize: 15,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.4,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surfaceContainer,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: borderRadius,
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: borderRadius,
          borderSide: BorderSide(color: scheme.outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: borderRadius,
          borderSide: BorderSide(color: scheme.primary, width: 1.4),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: scheme.surfaceContainerHigh,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: scheme.outlineVariant),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: scheme.surfaceContainerLow,
        modalBackgroundColor: scheme.surfaceContainerLow,
        elevation: 0,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: scheme.inverseSurface,
        contentTextStyle: TextStyle(
          fontFamily: bodyFont,
          fontFamilyFallback: bodyFallback,
          color: scheme.onInverseSurface,
          fontSize: 14,
        ),
        actionTextColor: scheme.inversePrimary,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: progressColor,
        linearTrackColor: scheme.surfaceContainerHighest,
        circularTrackColor: scheme.surfaceContainerHighest,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: scheme.surface,
        indicatorColor: scheme.primaryContainer,
        elevation: 0,
        labelTextStyle: WidgetStatePropertyAll<TextStyle>(
          TextStyle(
            fontFamily: bodyFont,
            fontFamilyFallback: bodyFallback,
            fontSize: 12,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.4,
            color: onSurface,
          ),
        ),
        iconTheme: WidgetStatePropertyAll<IconThemeData>(
          IconThemeData(color: onSurface, size: 24),
        ),
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: scheme.surface,
        selectedItemColor: scheme.primary,
        unselectedItemColor: scheme.onSurfaceVariant,
        elevation: 0,
        type: BottomNavigationBarType.fixed,
      ),
      dividerTheme: DividerThemeData(
        color: scheme.outlineVariant,
        thickness: 1,
        space: 1,
      ),
    );
  }
}
