/// Contracts for SwipeWardrobe's external services.
///
/// This file contains **interfaces only** — deliberately no
/// implementations, and in particular no fake ones. A real
/// implementation requires provider configuration:
///
/// * [AuthService] — a Supabase project (see `SUPABASE_URL` /
///   `SUPABASE_ANON_KEY` in `app_config.dart`).
/// * [AiClassifierService] — a secure server-side endpoint holding the
///   vision provider's private key. Keys must never ship in the app.
/// * [AiStylistService] — a secure server-side endpoint holding the
///   AI provider's private key.
/// * [WeatherService] — a weather provider API key.
/// * [BillingService] — App Store / Play Store product setup.
///
/// Until configured, implementations must throw
/// [ServiceNotConfiguredException] so the UI can explain the situation
/// honestly. They must never fabricate results — no simulated
/// sign-ins, no invented classifications, no made-up weather, no
/// pretend purchases.
///
/// Pure Dart — only `dart:async`.
library;

import 'dart:async';

import '../models/garment.dart';

/// Thrown when a service is used before its provider is configured.
///
/// [message] is written for end users and is safe to display as-is.
class ServiceNotConfiguredException implements Exception {
  const ServiceNotConfiguredException({
    required this.service,
    required this.message,
  });

  /// Which service is missing configuration, e.g. "AI stylist".
  final String service;

  /// User-facing explanation of what is unavailable and why.
  final String message;

  @override
  String toString() => 'ServiceNotConfiguredException($service): $message';
}

/// A signed-in user, as exposed by [AuthService].
class AppUser {
  const AppUser({
    required this.id,
    required this.email,
    this.displayName = '',
    this.emailVerified = false,
  });

  /// Provider user id (Supabase `auth.users` UUID).
  final String id;

  /// Account email address.
  final String email;

  /// Display name from the user's profile, if set.
  final String displayName;

  /// Whether the email address has been verified.
  final bool emailVerified;

  @override
  String toString() => 'AppUser($id, $email)';
}

/// Authentication and account management.
///
/// The production implementation is backed by Supabase Auth and
/// requires `SUPABASE_URL` and `SUPABASE_ANON_KEY`. Sessions are
/// persisted by the provider SDK; this interface never stores
/// passwords itself.
abstract interface class AuthService {
  /// Emits the current user whenever the session changes
  /// (sign-in, sign-out, token refresh, account deletion).
  /// Emits null when signed out.
  Stream<AppUser?> get authStateChanges;

  /// The currently signed-in user, or null. Read from the persisted
  /// session — never a fabricated demo user.
  AppUser? get currentUser;

  /// Signs in with email and password.
  /// Throws on invalid credentials or when unconfigured.
  Future<AppUser> signIn({
    required String email,
    required String password,
  });

  /// Creates an account. Depending on project settings, email
  /// verification may be required before the first sign-in.
  Future<AppUser> signUp({
    required String email,
    required String password,
    String displayName = '',
  });

  /// Signs out and clears the persisted session.
  Future<void> signOut();

  /// Sends a password-reset email to [email].
  Future<void> resetPassword(String email);

  /// Permanently deletes the signed-in user's account and data,
  /// as required by the app stores. Irreversible.
  Future<void> deleteAccount();
}

/// Fields suggested by AI clothing recognition for one garment photo.
///
/// Every field is a *suggestion*: the UI must show them to the user
/// for editing and confirmation before anything is saved.
class GarmentSuggestion {
  const GarmentSuggestion({
    this.category,
    this.primaryColor,
    this.secondaryColors = const <String>[],
    this.pattern = '',
    this.material = '',
    this.seasons = const <String>[],
    this.occasions = const <String>[],
    this.suggestedName = '',
  });

  /// Suggested category, if the model recognised one.
  final GarmentCategory? category;

  /// Suggested dominant colour name.
  final String? primaryColor;

  /// Suggested additional colour names.
  final List<String> secondaryColors;

  /// Suggested pattern, e.g. "striped".
  final String pattern;

  /// Suggested material, e.g. "denim".
  final String material;

  /// Suggested seasons.
  final List<String> seasons;

  /// Suggested occasions.
  final List<String> occasions;

  /// Suggested garment name, e.g. "Blue denim jacket".
  final String suggestedName;
}

/// AI clothing recognition for garment photos.
///
/// The implementation calls a secure server-side endpoint; the
/// vision provider's private key never lives in the app. When the
/// endpoint is not configured, calls throw
/// [ServiceNotConfiguredException] and the app falls back to fully
/// manual garment entry — it never invents a classification.
abstract interface class AiClassifierService {
  /// Analyses the garment photo at [imagePath] (a local file path
  /// the implementation uploads over HTTPS) and returns suggested
  /// fields for the user to confirm or correct.
  Future<GarmentSuggestion> classifyGarment(String imagePath);
}

/// One message in an AI stylist conversation.
class StylistMessage {
  const StylistMessage({required this.role, required this.text});

  /// [roleUser] or [roleAssistant].
  final String role;

  /// Message text.
  final String text;

  /// Role value for messages written by the user.
  static const String roleUser = 'user';

  /// Role value for messages written by the stylist.
  static const String roleAssistant = 'assistant';
}

/// Conversational AI stylist.
///
/// The implementation calls a secure server-side endpoint that has
/// access to an AI provider. Replies must be grounded in
/// [wardrobeContext] — the user's real garments — and the service
/// must never claim knowledge of items the user does not own.
/// Unconfigured implementations throw
/// [ServiceNotConfiguredException]; there is no canned-answer
/// fallback presented as AI.
abstract interface class AiStylistService {
  /// Sends the conversation [history] (oldest first, ending with the
  /// user's latest message) together with the user's actual
  /// [wardrobeContext], and returns the stylist's reply text.
  Future<String> sendMessage({
    required List<StylistMessage> history,
    required List<Garment> wardrobeContext,
  });
}

/// A real weather observation from a weather provider.
class WeatherSnapshot {
  const WeatherSnapshot({
    required this.temperatureCelsius,
    required this.conditionText,
    required this.cityName,
    required this.observedAt,
  });

  /// Observed temperature in degrees Celsius.
  final double temperatureCelsius;

  /// Provider condition text, e.g. "Partly cloudy".
  final String conditionText;

  /// City the observation belongs to.
  final String cityName;

  /// When the provider made the observation.
  final DateTime observedAt;
}

/// Live weather lookup.
///
/// Backed by a real weather provider using the configured API key.
/// Unconfigured implementations throw
/// [ServiceNotConfiguredException] — weather is never invented, and
/// the UI falls back to season-based suggestions instead.
abstract interface class WeatherService {
  /// Current weather for geographic coordinates (used after the user
  /// grants location permission).
  Future<WeatherSnapshot> currentForLocation(double latitude, double longitude);

  /// Current weather for a manually entered city name (the fallback
  /// when location permission is unavailable or declined).
  Future<WeatherSnapshot> currentForCity(String city);
}

/// Pro subscription billing via the platform stores.
///
/// The implementation uses the App Store / Play Store billing APIs
/// with the product configured in `PRO_PRODUCT_ID`. It must report
/// only store-verified entitlements: [purchasePro] completes only
/// after the store confirms the purchase, and failures surface as
/// errors — never as a fake "Pro activated" state.
abstract interface class BillingService {
  /// Whether the store currently reports an active Pro entitlement.
  Future<bool> isPro();

  /// Starts the store purchase flow for Pro.
  ///
  /// Returns true only when the store verifies the purchase;
  /// returns false when the user cancels. Throws on store errors or
  /// when billing is not configured.
  Future<bool> purchasePro();

  /// Re-checks the store for previous purchases (e.g. after
  /// reinstalling or switching devices) and returns whether Pro is
  /// now active.
  Future<bool> restorePurchases();
}
