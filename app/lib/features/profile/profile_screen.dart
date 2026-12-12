import 'package:flutter/material.dart';

import 'package:swipewardrobe/core/config/app_config.dart';
import 'package:swipewardrobe/state/app_state.dart';
import 'package:swipewardrobe/widgets/common.dart';

import '../auth/auth_screen.dart';
import '../history/history_screen.dart';
import '../inspiration/inspired_by_screen.dart';
import '../planner/planner_screen.dart';
import '../saved/saved_extra_screens.dart';
import '../saved/saved_outfits_screen.dart';
import '../subscription/subscription_screen.dart';
import '../trends/trends_screen.dart';
import '../weather/weather_screen.dart';
import 'profile_screens.dart';

/// Profile (Stitch 69) — the 5th tab. Account overview, navigation
/// hub into the profile-section screens (70–85), honest setup
/// status, and data controls.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key, required this.state});

  final AppState state;

  void _push(BuildContext context, Widget screen) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => screen),
    );
  }

  void _snack(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Widget _tile(
    BuildContext context, {
    required IconData icon,
    required String title,
    String? subtitle,
    required Widget screen,
  }) {
    return ListTile(
      leading: Icon(icon),
      title: Text(title),
      subtitle: subtitle == null ? null : Text(subtitle),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => _push(context, screen),
    );
  }

  Future<void> _confirmErase(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Erase all local data?'),
        content: const Text(
          'This permanently deletes every garment, outfit and your '
          'preferences stored on this device. This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Erase everything'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await state.eraseAllLocalData();
    if (!context.mounted) return;
    _snack(context, 'All local data erased');
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        final theme = Theme.of(context);
        final prefs = state.preferences;
        final name = prefs.displayName.trim();
        final initial = name.isEmpty ? 'G' : name[0].toUpperCase();

        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 30,
                  child: Text(
                    initial,
                    style: theme.textTheme.headlineSmall,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name.isEmpty ? 'Guest' : name,
                        style: theme.textTheme.titleLarge,
                      ),
                      Text(
                        prefs.email.isEmpty
                            ? 'Local account — data lives on this device'
                            : prefs.email,
                        style: theme.textTheme.bodySmall,
                      ),
                      const SizedBox(height: 6),
                      if (prefs.isPro)
                        const Chip(
                          avatar: Icon(Icons.workspace_premium, size: 18),
                          label: Text('Pro'),
                        )
                      else
                        const Chip(label: Text('Free plan')),
                    ],
                  ),
                ),
                if (!prefs.isPro)
                  FilledButton(
                    onPressed: () => _push(
                      context,
                      SubscriptionScreen(state: state),
                    ),
                    child: const Text('Go Pro'),
                  ),
              ],
            ),
            const SizedBox(height: 24),
            const SectionHeader(title: 'Your stuff'),
            const SizedBox(height: 4),
            _tile(
              context,
              icon: Icons.bookmark_border,
              title: 'Saved outfits',
              screen: SavedOutfitsScreen(state: state),
            ),
            _tile(
              context,
              icon: Icons.history,
              title: 'Outfit history',
              screen: HistoryScreen(state: state),
            ),
            _tile(
              context,
              icon: Icons.history_toggle_off,
              title: 'Recently worn',
              screen: RecentlyWornScreen(state: state),
            ),
            _tile(
              context,
              icon: Icons.calendar_month_outlined,
              title: 'Planner',
              screen: PlannerScreen(state: state),
            ),
            _tile(
              context,
              icon: Icons.cloud_outlined,
              title: 'Weather styling',
              screen: WeatherScreen(state: state),
            ),
            _tile(
              context,
              icon: Icons.trending_up_outlined,
              title: 'Trends',
              screen: TrendsScreen(state: state),
            ),
            _tile(
              context,
              icon: Icons.auto_awesome_outlined,
              title: 'Inspired By',
              screen: InspiredByScreen(state: state),
            ),
            const SizedBox(height: 16),
            const SectionHeader(title: 'Account & settings'),
            const SizedBox(height: 4),
            _tile(
              context,
              icon: Icons.manage_accounts_outlined,
              title: 'Account',
              subtitle: state.hasAccount
                  ? (prefs.signedIn ? 'Signed in' : 'Signed out')
                  : 'Local mode',
              screen: AuthScreen(state: state),
            ),
            _tile(
              context,
              icon: Icons.edit_outlined,
              title: 'Edit profile',
              screen: EditProfileScreen(state: state),
            ),
            _tile(
              context,
              icon: Icons.style_outlined,
              title: 'Style settings',
              screen: StyleSettingsScreen(state: state),
            ),
            _tile(
              context,
              icon: Icons.accessibility_new_outlined,
              title: 'Model preferences',
              screen: ModelPreferencesScreen(state: state),
            ),
            _tile(
              context,
              icon: Icons.brightness_6_outlined,
              title: 'Theme',
              screen: ThemeSettingsScreen(state: state),
            ),
            _tile(
              context,
              icon: Icons.notifications_outlined,
              title: 'Notifications',
              screen: NotificationSettingsScreen(state: state),
            ),
            _tile(
              context,
              icon: Icons.privacy_tip_outlined,
              title: 'Privacy & data',
              screen: PrivacyDataScreen(state: state),
            ),
            _tile(
              context,
              icon: Icons.data_usage_outlined,
              title: 'Usage & limits',
              screen: UsageLimitsScreen(state: state),
            ),
            const SizedBox(height: 16),
            const SectionHeader(
              title: 'Setup status',
              subtitle: 'Features that need configuration say so here',
            ),
            const SizedBox(height: 4),
            if (!AppConfig.hasIssues)
              const ListTile(
                leading: Icon(Icons.check_circle_outline),
                title: Text('All services configured.'),
              )
            else
              for (final issue in AppConfig.issues)
                ListTile(
                  leading: const Icon(Icons.info_outline),
                  title: Text(issue.feature),
                  subtitle: Text(issue.userMessage),
                ),
            if (state.usingSampleData)
              ListTile(
                leading: const Icon(Icons.layers_clear_outlined),
                title: const Text('Clear sample wardrobe'),
                subtitle: const Text(
                  'You are exploring with sample garments',
                ),
                onTap: () async {
                  await state.clearSampleData();
                  if (!context.mounted) return;
                  _snack(context, 'Sample wardrobe cleared');
                },
              ),
            const SizedBox(height: 16),
            const SectionHeader(title: 'Support'),
            const SizedBox(height: 4),
            _tile(
              context,
              icon: Icons.help_outline,
              title: 'Help & support',
              screen: const HelpScreen(),
            ),
            _tile(
              context,
              icon: Icons.feedback_outlined,
              title: 'Send feedback',
              screen: const FeedbackScreen(),
            ),
            _tile(
              context,
              icon: Icons.info_outline,
              title: 'About SwipeWardrobe',
              screen: const AboutScreen(),
            ),
            const SizedBox(height: 16),
            const SectionHeader(title: 'Danger zone'),
            const SizedBox(height: 4),
            ListTile(
              leading: Icon(Icons.delete_outline,
                  color: theme.colorScheme.error),
              title: Text(
                'Erase all local data',
                style: TextStyle(color: theme.colorScheme.error),
              ),
              onTap: () => _confirmErase(context),
            ),
            ListTile(
              leading: Icon(Icons.person_remove_outlined,
                  color: theme.colorScheme.error),
              title: Text(
                'Delete account',
                style: TextStyle(color: theme.colorScheme.error),
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () =>
                  _push(context, DeleteAccountScreen(state: state)),
            ),
          ],
        );
      },
    );
  }
}

/// Static help & FAQ (Stitch 80). Everything stated here is true of
/// this build.
class HelpScreen extends StatelessWidget {
  const HelpScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Help & support')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          Text('How are outfits generated?',
              style: theme.textTheme.titleMedium),
          const SizedBox(height: 6),
          const Text(
            'Outfits are built on your device from the garments in '
            'your wardrobe, using colour-compatibility rules, the '
            'occasion and season you pick, and your past likes and '
            'passes. No percentage scores are invented — each outfit '
            'explains in plain words why its pieces work together.',
          ),
          const SizedBox(height: 18),
          Text('Where does my data live?',
              style: theme.textTheme.titleMedium),
          const SizedBox(height: 6),
          const Text(
            'In local mode, everything is stored only on this '
            'device. When a Supabase project is configured (see '
            'Profile → Setup status), accounts and cloud backup '
            'become available.',
          ),
          const SizedBox(height: 18),
          Text('How do I enable AI, weather and billing?',
              style: theme.textTheme.titleMedium),
          const SizedBox(height: 6),
          const Text(
            'These need developer setup: an AI endpoint for '
            'recognition and the stylist, a weather provider key, '
            'and store product configuration for Pro. The exact steps '
            'are documented in PRODUCTION_SETUP.md in the project. '
            'Until then the app is fully usable in local mode.',
          ),
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const FeedbackScreen(),
                ),
              );
            },
            icon: const Icon(Icons.feedback_outlined),
            label: const Text('Send feedback'),
          ),
        ],
      ),
    );
  }
}
