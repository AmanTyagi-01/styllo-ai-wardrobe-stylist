/// SwipeWardrobe entry point.
///
/// Wires the on-device store -> repository -> [AppState], starts
/// loading the persisted data, then runs the app. The root widget
/// routes between Splash → Welcome/Sign-In gate → Onboarding → the
/// main shell, rebuilding on every state change so theme mode, auth
/// state and onboarding completion take effect immediately.
library;

import 'dart:async';

import 'package:flutter/material.dart';

import 'core/config/app_config.dart';
import 'core/data/local_store.dart';
import 'core/data/shared_prefs_store.dart';
import 'core/models/user_preferences.dart';
import 'features/auth/auth_flow_screens.dart';
import 'features/onboarding/onboarding_screen.dart';
import 'features/shell/app_shell.dart';
import 'features/splash/splash_screen.dart';
import 'state/app_state.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = SharedPreferencesLocalStore();
  final repository = WardrobeRepository(store);
  final state = AppState(repository);
  unawaited(state.init());
  runApp(SwipeWardrobeApp(state: state));
}

/// Root widget for SwipeWardrobe.
class SwipeWardrobeApp extends StatelessWidget {
  const SwipeWardrobeApp({super.key, required this.state});

  final AppState state;

  Widget _home() {
    final prefs = state.preferences;
    if (!state.isReady) return const SplashScreen();
    // An account exists but the session ended → sign-in gate (07).
    if (state.hasAccount && !prefs.signedIn && !prefs.isGuest) {
      return SignInScreen(state: state, gate: true);
    }
    final done = state.hasOnboarded || prefs.onboardingComplete;
    if (!done) {
      // Signed in or guest → straight to onboarding (14–24);
      // otherwise the Welcome screen (06) offers the ways in.
      if (prefs.signedIn || prefs.isGuest) {
        return OnboardingScreen(state: state, onDone: () {});
      }
      return WelcomeScreen(state: state);
    }
    return AppShell(state: state);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        final themeMode = switch (state.preferences.themeMode) {
          UserPreferences.themeLight => ThemeMode.light,
          UserPreferences.themeDark => ThemeMode.dark,
          _ => ThemeMode.system,
        };
        return MaterialApp(
          title: AppConfig.appName,
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: themeMode,
          home: _home(),
        );
      },
    );
  }
}
