import 'package:flutter/material.dart';

import 'package:swipewardrobe/core/config/app_config.dart';
import 'package:swipewardrobe/state/app_state.dart';

import 'auth_flow_screens.dart';

/// Account screen.
///
/// Honest by design: this build runs in local mode unless a Supabase
/// project has been configured. Sign-in is never faked — when cloud
/// accounts are not configured, the buttons explain exactly that, and
/// the user can always continue in local mode.
class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key, required this.state});

  final AppState state;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  /// The honest configuration message for accounts, looked up from
  /// [AppConfig.issues] by feature keyword (robust to wording changes),
  /// with a plain fallback sentence.
  String get _authIssueMessage {
    for (final issue in AppConfig.issues) {
      final feature = issue.feature.toLowerCase();
      if (feature.contains('account') ||
          feature.contains('sign-in') ||
          feature.contains('auth')) {
        return issue.userMessage;
      }
    }
    return 'Accounts are not configured in this build. '
        'Your wardrobe is stored only on this device.';
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  void _onSignIn() {
    if (!AppConfig.isSupabaseConfigured) {
      // Never pretend a login succeeded.
      _showMessage(_authIssueMessage);
      return;
    }
    _showMessage(
      'Cloud sign-in activates once the Supabase client is wired in '
      'this build. You can keep using local mode meanwhile.',
    );
  }

  void _onForgotPassword() {
    if (!AppConfig.isSupabaseConfigured) {
      _showMessage(_authIssueMessage);
      return;
    }
    _showMessage(
      'Password reset activates once the Supabase client is wired in '
      'this build.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final configured = AppConfig.isSupabaseConfigured;
    return Scaffold(
      appBar: AppBar(title: const Text('Account')),
      body: ListenableBuilder(
        listenable: widget.state,
        builder: (context, _) {
          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Your account',
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontFamily: 'serif',
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  configured
                      ? 'A Supabase project is configured for this build. '
                          'Cloud sign-in activates once the Supabase '
                          'client is wired in; until then the app keeps '
                          'working in local mode.'
                      : 'This app currently runs in local mode: your '
                          'wardrobe, outfits and preferences stay on this '
                          'device unless a Supabase project is configured '
                          'for cloud accounts and sync.',
                  style: theme.textTheme.bodyMedium,
                ),
                if (widget.state.hasAccount) ...[
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.state.preferences.email,
                            style: theme.textTheme.titleMedium,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            widget.state.preferences.signedIn
                                ? 'Signed in on this device'
                                : 'Signed out — sign in below or from '
                                    'the start screen',
                          ),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 8,
                            children: [
                              if (widget.state.preferences.signedIn)
                                OutlinedButton(
                                  onPressed: () => widget.state.signOut(),
                                  child: const Text('Sign out'),
                                ),
                              OutlinedButton(
                                onPressed: () => Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) => ForgotPasswordScreen(
                                      state: widget.state,
                                    ),
                                  ),
                                ),
                                child: const Text('Change password'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
                if (!configured) ...[
                  const SizedBox(height: 12),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(Icons.info_outline),
                          const SizedBox(width: 12),
                          Expanded(child: Text(_authIssueMessage)),
                        ],
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 24),
                TextField(
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  autofillHints: const [AutofillHints.email],
                  decoration: const InputDecoration(
                    labelText: 'Email',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _passwordController,
                  obscureText: true,
                  autofillHints: const [AutofillHints.password],
                  decoration: const InputDecoration(
                    labelText: 'Password',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 20),
                FilledButton(
                  onPressed: _onSignIn,
                  child: const Text('Sign in'),
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: _onForgotPassword,
                    child: const Text('Forgot password?'),
                  ),
                ),
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Continue in local mode'),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
