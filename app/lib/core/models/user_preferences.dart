/// User profile basics and app preferences.
///
/// Pure Dart — no Flutter or third-party imports.
library;

/// The user's profile details and personalisation preferences.
///
/// These values come from the user's own input and behaviour — they are
/// never seeded with demo data.
class UserPreferences {
  const UserPreferences({
    this.displayName = '',
    this.email = '',
    this.passwordHash = '',
    this.signedIn = false,
    this.isGuest = false,
    this.onboardingComplete = false,
    this.modelPreference = '',
    this.preferredStyles = const <String>[],
    this.favoriteColors = const <String>[],
    this.preferredFit = '',
    this.occasions = const <String>[],
    this.climate = '',
    this.homeLocation = '',
    this.themeMode = themeSystem,
    this.notificationsEnabled = true,
    this.isPro = false,
  });

  /// Theme mode values stored in [themeMode].
  static const String themeSystem = 'system';
  static const String themeLight = 'light';
  static const String themeDark = 'dark';

  /// Name shown in the app for this user.
  final String displayName;

  /// Email of the local account, or empty when no account exists.
  /// Cloud accounts (Supabase) replace this once configured.
  final String email;

  /// Salted hash of the local account password. The plain password is
  /// never stored. Empty when no local account exists.
  final String passwordHash;

  /// Whether a local/cloud session is currently active.
  final bool signedIn;

  /// Whether the user chose "continue as guest" (local mode, no
  /// account). Distinct from having an account that is signed out.
  final bool isGuest;

  /// Whether the multi-step onboarding flow has been completed.
  final bool onboardingComplete;

  /// How the user prefers outfits to be presented, e.g. "Women",
  /// "Men", "Neutral" — chosen in onboarding (Stitch screen 15).
  final String modelPreference;

  /// Styles the user likes, e.g. `["minimal", "streetwear"]`.
  final List<String> preferredStyles;

  /// Colour names the user gravitates towards.
  final List<String> favoriteColors;

  /// Preferred fit description, e.g. "relaxed" or "tailored".
  final String preferredFit;

  /// Occasions the user regularly dresses for.
  final List<String> occasions;

  /// Climate the user usually dresses for, e.g. "Hot & humid".
  final String climate;

  /// Free-text home location used for weather/season context.
  final String homeLocation;

  /// One of [themeSystem], [themeLight] or [themeDark].
  final String themeMode;

  /// Whether the user wants push/local notifications.
  final bool notificationsEnabled;

  /// Whether the user currently has an active Pro subscription.
  /// This mirrors the billing provider's state; it is never set by
  /// the UI without a verified purchase.
  final bool isPro;

  UserPreferences copyWith({
    String? displayName,
    String? email,
    String? passwordHash,
    bool? signedIn,
    bool? isGuest,
    bool? onboardingComplete,
    String? modelPreference,
    List<String>? preferredStyles,
    List<String>? favoriteColors,
    String? preferredFit,
    List<String>? occasions,
    String? climate,
    String? homeLocation,
    String? themeMode,
    bool? notificationsEnabled,
    bool? isPro,
  }) {
    return UserPreferences(
      displayName: displayName ?? this.displayName,
      email: email ?? this.email,
      passwordHash: passwordHash ?? this.passwordHash,
      signedIn: signedIn ?? this.signedIn,
      isGuest: isGuest ?? this.isGuest,
      onboardingComplete: onboardingComplete ?? this.onboardingComplete,
      modelPreference: modelPreference ?? this.modelPreference,
      preferredStyles: preferredStyles ?? this.preferredStyles,
      favoriteColors: favoriteColors ?? this.favoriteColors,
      preferredFit: preferredFit ?? this.preferredFit,
      occasions: occasions ?? this.occasions,
      climate: climate ?? this.climate,
      homeLocation: homeLocation ?? this.homeLocation,
      themeMode: themeMode ?? this.themeMode,
      notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
      isPro: isPro ?? this.isPro,
    );
  }

  Map<String, Object?> toJson() {
    return <String, Object?>{
      'displayName': displayName,
      'email': email,
      'passwordHash': passwordHash,
      'signedIn': signedIn,
      'isGuest': isGuest,
      'onboardingComplete': onboardingComplete,
      'modelPreference': modelPreference,
      'preferredStyles': List<String>.of(preferredStyles),
      'favoriteColors': List<String>.of(favoriteColors),
      'preferredFit': preferredFit,
      'occasions': List<String>.of(occasions),
      'climate': climate,
      'homeLocation': homeLocation,
      'themeMode': themeMode,
      'notificationsEnabled': notificationsEnabled,
      'isPro': isPro,
    };
  }

  factory UserPreferences.fromJson(Map<String, Object?> json) {
    final theme = json['themeMode'] as String?;
    return UserPreferences(
      displayName: json['displayName'] as String? ?? '',
      email: json['email'] as String? ?? '',
      passwordHash: json['passwordHash'] as String? ?? '',
      signedIn: json['signedIn'] as bool? ?? false,
      isGuest: json['isGuest'] as bool? ?? false,
      onboardingComplete: json['onboardingComplete'] as bool? ?? false,
      modelPreference: json['modelPreference'] as String? ?? '',
      preferredStyles: _stringList(json['preferredStyles']),
      favoriteColors: _stringList(json['favoriteColors']),
      preferredFit: json['preferredFit'] as String? ?? '',
      occasions: _stringList(json['occasions']),
      climate: json['climate'] as String? ?? '',
      homeLocation: json['homeLocation'] as String? ?? '',
      themeMode: (theme == themeLight || theme == themeDark)
          ? theme!
          : themeSystem,
      notificationsEnabled: json['notificationsEnabled'] as bool? ?? true,
      isPro: json['isPro'] as bool? ?? false,
    );
  }

  static List<String> _stringList(Object? value) {
    if (value is List) {
      return value.map((e) => e.toString()).toList(growable: false);
    }
    return const <String>[];
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is UserPreferences &&
            displayName == other.displayName &&
            email == other.email &&
            passwordHash == other.passwordHash &&
            signedIn == other.signedIn &&
            isGuest == other.isGuest &&
            onboardingComplete == other.onboardingComplete &&
            modelPreference == other.modelPreference &&
            _listEquals(preferredStyles, other.preferredStyles) &&
            _listEquals(favoriteColors, other.favoriteColors) &&
            preferredFit == other.preferredFit &&
            _listEquals(occasions, other.occasions) &&
            climate == other.climate &&
            homeLocation == other.homeLocation &&
            themeMode == other.themeMode &&
            notificationsEnabled == other.notificationsEnabled &&
            isPro == other.isPro;
  }

  @override
  int get hashCode => Object.hash(
        displayName,
        email,
        passwordHash,
        signedIn,
        isGuest,
        onboardingComplete,
        modelPreference,
        Object.hashAll(preferredStyles),
        Object.hashAll(favoriteColors),
        preferredFit,
        Object.hashAll(occasions),
        climate,
        homeLocation,
        themeMode,
        notificationsEnabled,
        isPro,
      );

  @override
  String toString() => 'UserPreferences(displayName: $displayName, '
      'themeMode: $themeMode, isPro: $isPro)';
}

bool _listEquals(List<String> a, List<String> b) {
  if (identical(a, b)) return true;
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}
