/// Central, honest configuration for SwipeWardrobe.
///
/// All values come from compile-time environment variables
/// (`--dart-define`) so that no secret or deployment-specific value is
/// ever hard-coded in source. Example:
///
/// ```sh
/// flutter run \
///   --dart-define=SUPABASE_URL=https://your-project.supabase.co \
///   --dart-define=SUPABASE_ANON_KEY=your-anon-key
/// ```
///
/// When a value is missing, the corresponding feature is **not faked**:
/// [AppConfig.issues] describes exactly what is missing and which
/// feature it blocks, so the UI can show a clear configuration message
/// instead of pretending a service is connected.
///
/// Pure Dart — no Flutter or third-party imports.
library;

/// A single missing-configuration problem, written for the UI.
///
/// [feature] is the user-facing feature that cannot work yet,
/// [missingSetting] is the environment variable the developer must
/// provide, and [userMessage] is the honest sentence shown to users.
class ConfigIssue {
  const ConfigIssue({
    required this.feature,
    required this.missingSetting,
    required this.userMessage,
  });

  /// User-facing feature name, e.g. "Account sign-in & cloud sync".
  final String feature;

  /// The `--dart-define` variable that must be provided.
  final String missingSetting;

  /// Plain-language explanation suitable for display in the app.
  final String userMessage;

  @override
  String toString() => 'ConfigIssue($feature: set $missingSetting)';
}

/// Static access to SwipeWardrobe's compile-time configuration.
abstract final class AppConfig {
  /// The app's display name.
  static const String appName = 'SwipeWardrobe';

  /// The app's tagline.
  static const String tagline =
      "Don't Search Your Wardrobe. Swipe Your Style.";

  // ---------------------------------------------------------------------------
  // Plan allowances (product policy, shown honestly in Usage & Limits)
  // ---------------------------------------------------------------------------

  /// Garments included in the Free plan.
  static const int freeGarmentLimit = 100;

  /// Saved outfits included in the Free plan.
  static const int freeSavedOutfitLimit = 50;

  /// Outfit generations per day included in the Free plan.
  static const int freeDailyGenerationLimit = 10;

  // ---------------------------------------------------------------------------
  // Supabase (auth, cloud database, image storage)
  // ---------------------------------------------------------------------------

  /// Supabase project URL, e.g. `https://xyz.supabase.co`.
  static const String supabaseUrl = String.fromEnvironment('SUPABASE_URL');

  /// Supabase anonymous (public) API key. This key is safe to ship in
  /// the app because Row-Level Security policies protect the data; the
  /// privileged `service_role` key must NEVER be placed here.
  static const String supabaseAnonKey =
      String.fromEnvironment('SUPABASE_ANON_KEY');

  /// True only when both Supabase values are present.
  ///
  /// When false, authentication, cloud sync and cloud image storage
  /// are unavailable; the app must say so rather than simulate them.
  static bool get isSupabaseConfigured =>
      supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;

  // ---------------------------------------------------------------------------
  // AI services (reached through secure server-side endpoints only)
  // ---------------------------------------------------------------------------

  /// URL of the server-side garment-classification endpoint (e.g. a
  /// Supabase Edge Function). The vision provider's private API key
  /// lives on that server, never in the app.
  static const String aiClassifierEndpoint =
      String.fromEnvironment('AI_CLASSIFIER_ENDPOINT');

  /// True when AI garment classification can be attempted.
  static bool get isAiClassifierConfigured => aiClassifierEndpoint.isNotEmpty;

  /// URL of the server-side AI stylist chat endpoint.
  static const String aiStylistEndpoint =
      String.fromEnvironment('AI_STYLIST_ENDPOINT');

  /// True when the AI stylist chat can be attempted.
  static bool get isAiStylistConfigured => aiStylistEndpoint.isNotEmpty;

  // ---------------------------------------------------------------------------
  // Weather
  // ---------------------------------------------------------------------------

  /// API key for the weather provider, used via the server-side proxy
  /// endpoint where possible.
  static const String weatherApiKey =
      String.fromEnvironment('WEATHER_API_KEY');

  /// True when live weather can be requested.
  static bool get isWeatherConfigured => weatherApiKey.isNotEmpty;

  // ---------------------------------------------------------------------------
  // Billing
  // ---------------------------------------------------------------------------

  /// Product identifier for the Pro subscription, as configured in the
  /// App Store / Play Store. Real purchases additionally require the
  /// store listings and billing setup described in PRODUCTION_SETUP.md;
  /// without them the upgrade screen must not simulate a purchase.
  static const String proProductId =
      String.fromEnvironment('PRO_PRODUCT_ID');

  /// True when a Pro product id has been provided. (Store-side setup is
  /// still required before a purchase can actually complete.)
  static bool get isBillingConfigured => proProductId.isNotEmpty;

  // ---------------------------------------------------------------------------
  // Issue reporting
  // ---------------------------------------------------------------------------

  /// Every configuration problem that currently blocks a feature.
  ///
  /// An empty list means every optional integration has been provided.
  /// Local-only features (on-device wardrobe, local outfit engine)
  /// never appear here — they work without any configuration.
  static List<ConfigIssue> get issues {
    final result = <ConfigIssue>[];

    if (!isSupabaseConfigured) {
      final missing = <String>[
        if (supabaseUrl.isEmpty) 'SUPABASE_URL',
        if (supabaseAnonKey.isEmpty) 'SUPABASE_ANON_KEY',
      ].join(' and ');
      result.add(ConfigIssue(
        feature: 'Account sign-in & cloud sync',
        missingSetting: missing,
        userMessage: 'Accounts and cloud backup are not set up yet. '
            'Your wardrobe is stored only on this device.',
      ));
    }

    if (!isAiClassifierConfigured) {
      result.add(const ConfigIssue(
        feature: 'AI clothing recognition',
        missingSetting: 'AI_CLASSIFIER_ENDPOINT',
        userMessage: 'Automatic clothing recognition is not connected. '
            'You can still add garments and describe them manually.',
      ));
    }

    if (!isAiStylistConfigured) {
      result.add(const ConfigIssue(
        feature: 'AI stylist chat',
        missingSetting: 'AI_STYLIST_ENDPOINT',
        userMessage: 'The AI stylist is not connected. '
            'Outfit suggestions from your own wardrobe still work.',
      ));
    }

    if (!isWeatherConfigured) {
      result.add(const ConfigIssue(
        feature: 'Live weather styling',
        missingSetting: 'WEATHER_API_KEY',
        userMessage: 'Live weather is not connected, so outfit ideas '
            'are based on season instead of today\u2019s weather.',
      ));
    }

    if (!isBillingConfigured) {
      result.add(const ConfigIssue(
        feature: 'Pro subscription purchases',
        missingSetting: 'PRO_PRODUCT_ID',
        userMessage: 'Pro upgrades are not available yet. '
            'Everything in the free plan keeps working.',
      ));
    }

    return result;
  }

  /// Whether any feature is currently blocked by missing configuration.
  static bool get hasIssues => issues.isNotEmpty;

  /// The [ConfigIssue] blocking [feature], or null if that feature is
  /// configured (or unknown).
  static ConfigIssue? issueFor(String feature) {
    for (final issue in issues) {
      if (issue.feature == feature) return issue;
    }
    return null;
  }
}
