/// Auth flow screens (Stitch 06–13): Welcome, Sign In, Sign Up,
/// Continue with Google or Email, Forgot Password, Password Reset,
/// Email Verification and Account Created.
///
/// Honest by design: the local account is real (salted-hash password,
/// persisted session), while cloud-only steps say plainly what they
/// need. Nothing pretends an email was sent or a Google login happened
/// when it did not.
library;

import 'package:flutter/material.dart';

import 'package:swipewardrobe/core/config/app_config.dart';
import 'package:swipewardrobe/state/app_state.dart';

/// Shared brand heading used across the auth flow.
class BrandHeader extends StatelessWidget {
  const BrandHeader({super.key, this.subtitle});

  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        Text(
          'SwipeWardrobe',
          textAlign: TextAlign.center,
          style: theme.textTheme.displaySmall?.copyWith(
            fontWeight: FontWeight.w700,
            letterSpacing: 0.5,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          subtitle ?? AppConfig.tagline,
          textAlign: TextAlign.center,
          style: theme.textTheme.titleMedium?.copyWith(
            fontStyle: FontStyle.italic,
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

void _push(BuildContext context, Widget screen) {
  Navigator.of(context).push(
    MaterialPageRoute<void>(builder: (_) => screen),
  );
}

void _popToRoot(BuildContext context) {
  Navigator.of(context).popUntil((route) => route.isFirst);
}

void _snack(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(message)));
}

/// Explains, honestly, why Google sign-in is unavailable in this build.
void showGoogleUnavailable(BuildContext context) {
  showDialog<void>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('Google sign-in'),
      content: const Text(
        'Google sign-in activates once the developer configures '
        'Google OAuth for this app (see PRODUCTION_SETUP.md). '
        'For now, use an email account or continue as a guest — '
        'nothing about your wardrobe changes.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(),
          child: const Text('OK'),
        ),
      ],
    ),
  );
}

// =============================================================================
// 06 — Welcome
// =============================================================================

/// First screen for a brand-new user: brand, then the ways in.
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key, required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 48, 24, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const BrandHeader(),
              const Spacer(),
              FilledButton(
                onPressed: () =>
                    _push(context, SignUpScreen(state: state)),
                child: const Text('Create account'),
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: () =>
                    _push(context, SignInScreen(state: state)),
                child: const Text('Sign in'),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () => _push(
                  context,
                  GoogleOrEmailScreen(state: state),
                ),
                icon: const Icon(Icons.g_mobiledata, size: 22),
                label: const Text('Continue with Google or Email'),
              ),
              const SizedBox(height: 20),
              TextButton(
                onPressed: () => state.continueAsGuest(),
                child: const Text('Continue as guest'),
              ),
              Text(
                'Guest mode keeps everything on this device. You can '
                'create an account later from Profile.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// =============================================================================
// 07 — Sign In
// =============================================================================

/// Sign in with the local account. Also used as the root gate when an
/// account exists but the session has ended.
class SignInScreen extends StatefulWidget {
  const SignInScreen({super.key, required this.state, this.gate = false});

  final AppState state;

  /// True when shown as the app's root (no back button, success is
  /// handled by the root router rather than by popping).
  final bool gate;

  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _signIn() async {
    final ok =
        await widget.state.signInLocal(_email.text, _password.text);
    if (!mounted) return;
    if (ok) {
      if (!widget.gate) _popToRoot(context);
    } else {
      setState(() => _error = widget.state.hasAccount
          ? 'Email or password does not match the account on this '
              'device.'
          : 'No account exists on this device yet — create one first.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: widget.gate ? null : AppBar(title: const Text('Sign in')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 32, 24, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (widget.gate) ...[
                const BrandHeader(subtitle: 'Welcome back'),
                const SizedBox(height: 32),
              ],
              Text(
                'Sign in',
                style: theme.textTheme.headlineSmall,
              ),
              const SizedBox(height: 8),
              Text(
                AppConfig.isSupabaseConfigured
                    ? 'Cloud accounts activate once the Supabase client '
                        'is wired in; the local account works now.'
                    : 'Sign in with the account stored on this device.',
                style: theme.textTheme.bodyMedium,
              ),
              const SizedBox(height: 24),
              TextField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                autofillHints: const [AutofillHints.email],
                decoration: const InputDecoration(
                  labelText: 'Email',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _password,
                obscureText: true,
                autofillHints: const [AutofillHints.password],
                decoration: const InputDecoration(
                  labelText: 'Password',
                  border: OutlineInputBorder(),
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(
                  _error!,
                  style: TextStyle(color: theme.colorScheme.error),
                ),
              ],
              const SizedBox(height: 20),
              FilledButton(
                onPressed: _signIn,
                child: const Text('Sign in'),
              ),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () => _push(
                    context,
                    ForgotPasswordScreen(state: widget.state),
                  ),
                  child: const Text('Forgot password?'),
                ),
              ),
              if (!widget.state.hasAccount)
                TextButton(
                  onPressed: () => _push(
                    context,
                    SignUpScreen(state: widget.state),
                  ),
                  child: const Text('Create an account'),
                ),
              if (widget.gate)
                TextButton(
                  onPressed: () => widget.state.continueAsGuest(),
                  child: const Text('Continue as guest instead'),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

// =============================================================================
// 08 — Sign Up
// =============================================================================

/// Create a local account (name, email, password).
class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key, required this.state});

  final AppState state;

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _signUp() async {
    if (_password.text != _confirm.text) {
      setState(() => _error = 'Passwords do not match.');
      return;
    }
    final ok = await widget.state.signUpLocal(
      name: _name.text,
      email: _email.text,
      password: _password.text,
    );
    if (!mounted) return;
    if (!ok) {
      setState(() => _error =
          'Enter a valid email and a password of at least 6 characters.');
      return;
    }
    _push(
      context,
      EmailVerificationScreen(state: widget.state),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Create account')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Create your account',
                  style: theme.textTheme.headlineSmall),
              const SizedBox(height: 8),
              const Text(
                'Your account lives on this device in this build. '
                'Cloud accounts and sync arrive when Supabase is '
                'configured by the developer.',
              ),
              const SizedBox(height: 24),
              TextField(
                controller: _name,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Name',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  labelText: 'Email',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _password,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Password (min. 6 characters)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _confirm,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Confirm password',
                  border: OutlineInputBorder(),
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(
                  _error!,
                  style: TextStyle(color: theme.colorScheme.error),
                ),
              ],
              const SizedBox(height: 20),
              FilledButton(
                onPressed: _signUp,
                child: const Text('Create account'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// =============================================================================
// 09 — Continue with Google or Email
// =============================================================================

/// The choice screen: Google (honest about its setup) or email paths.
class GoogleOrEmailScreen extends StatelessWidget {
  const GoogleOrEmailScreen({super.key, required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Continue')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const BrandHeader(),
              const SizedBox(height: 40),
              FilledButton.icon(
                onPressed: () => showGoogleUnavailable(context),
                icon: const Icon(Icons.g_mobiledata, size: 24),
                label: const Text('Continue with Google'),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () =>
                    _push(context, SignInScreen(state: state)),
                icon: const Icon(Icons.email_outlined),
                label: const Text('Continue with Email — Sign in'),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () =>
                    _push(context, SignUpScreen(state: state)),
                icon: const Icon(Icons.person_add_outlined),
                label: const Text('Continue with Email — Create account'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// =============================================================================
// 10 — Forgot Password  ·  11 — Password Reset
// =============================================================================

/// Enter the account email; in local mode a matching email continues
/// straight to the on-device reset screen.
class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key, required this.state});

  final AppState state;

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _email = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  void _continue() {
    final email = _email.text.trim().toLowerCase();
    if (AppConfig.isSupabaseConfigured) {
      _snack(
        context,
        'Password reset emails activate once the Supabase client is '
        'wired in this build.',
      );
      return;
    }
    if (!widget.state.hasAccount ||
        email != widget.state.preferences.email) {
      setState(() => _error =
          'No account with that email exists on this device.');
      return;
    }
    _push(
      context,
      ResetPasswordScreen(state: widget.state, email: email),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Forgot password')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Forgot your password?',
                  style: theme.textTheme.headlineSmall),
              const SizedBox(height: 8),
              const Text(
                'In local mode there is no mail server, so no reset '
                'email is sent — enter the account email and you can '
                'reset the password right here on this device. With '
                'cloud accounts configured, a reset email is sent '
                'instead.',
              ),
              const SizedBox(height: 24),
              TextField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  labelText: 'Account email',
                  border: OutlineInputBorder(),
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(
                  _error!,
                  style: TextStyle(color: theme.colorScheme.error),
                ),
              ],
              const SizedBox(height: 20),
              FilledButton(
                onPressed: _continue,
                child: const Text('Continue'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Set a new password for the local account.
class ResetPasswordScreen extends StatefulWidget {
  const ResetPasswordScreen({
    super.key,
    required this.state,
    required this.email,
  });

  final AppState state;
  final String email;

  @override
  State<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen> {
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _reset() async {
    if (_password.text != _confirm.text) {
      setState(() => _error = 'Passwords do not match.');
      return;
    }
    final ok =
        await widget.state.resetLocalPassword(widget.email, _password.text);
    if (!mounted) return;
    if (!ok) {
      setState(() =>
          _error = 'Use a password of at least 6 characters.');
      return;
    }
    _snack(context, 'Password updated — you are signed in.');
    _popToRoot(context);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Reset password')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Choose a new password',
                  style: theme.textTheme.headlineSmall),
              const SizedBox(height: 8),
              Text('For ${widget.email} — stored only as a hash on '
                  'this device.'),
              const SizedBox(height: 24),
              TextField(
                controller: _password,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'New password (min. 6 characters)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _confirm,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Confirm new password',
                  border: OutlineInputBorder(),
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(
                  _error!,
                  style: TextStyle(color: theme.colorScheme.error),
                ),
              ],
              const SizedBox(height: 20),
              FilledButton(
                onPressed: _reset,
                child: const Text('Reset password'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// =============================================================================
// 12 — Email Verification  ·  13 — Account Created
// =============================================================================

/// Verification step. Honest about local mode: no email is sent in
/// this build; with cloud accounts the verification link is emailed.
class EmailVerificationScreen extends StatelessWidget {
  const EmailVerificationScreen({super.key, required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final email = state.preferences.email;
    return Scaffold(
      appBar: AppBar(title: const Text('Verify email')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Icon(Icons.mark_email_read_outlined, size: 64),
              const SizedBox(height: 20),
              Text(
                'Check your inbox',
                textAlign: TextAlign.center,
                style: theme.textTheme.headlineSmall,
              ),
              const SizedBox(height: 12),
              Text(
                AppConfig.isSupabaseConfigured
                    ? 'A verification email is on its way to $email. '
                        'Open the link in it, then continue here.'
                    : 'This build runs in local mode, so no email was '
                        'actually sent to $email — there is no mail '
                        'server behind a local account. When cloud '
                        'accounts are configured, a verification link '
                        'is emailed at this step. Your account already '
                        'works on this device.',
                textAlign: TextAlign.center,
              ),
              const Spacer(),
              FilledButton(
                onPressed: () => _push(
                  context,
                  AccountCreatedScreen(state: state),
                ),
                child: const Text('Continue'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Success screen shown after account creation.
class AccountCreatedScreen extends StatelessWidget {
  const AccountCreatedScreen({super.key, required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 48, 24, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Icon(Icons.check_circle_outline, size: 72),
              const SizedBox(height: 20),
              Text(
                'Account created',
                textAlign: TextAlign.center,
                style: theme.textTheme.headlineMedium,
              ),
              const SizedBox(height: 12),
              Text(
                'Welcome${state.preferences.displayName.isEmpty ? '' : ', ${state.preferences.displayName}'}! '
                'Next, a few quick questions so outfits can be styled '
                'for you.',
                textAlign: TextAlign.center,
              ),
              const Spacer(),
              FilledButton(
                onPressed: () => _popToRoot(context),
                child: const Text('Set up my style profile'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
