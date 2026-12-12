/// Profile-section screens (Stitch 70–85):
/// Edit Profile (70), Style Settings (71), Model Preferences (72),
/// Theme Settings (73), Notification Settings (74), Privacy & Data
/// (75), Usage & Limits (78), Send Feedback (81), About (82),
/// Privacy Policy (83), Terms of Service (84), Delete Account (85).
///
/// (76 Subscription, 77 Upgrade and 79 Restore live in the
/// subscription screen; 80 is Help & Support.)
library;

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:swipewardrobe/core/config/app_config.dart';
import 'package:swipewardrobe/core/models/user_preferences.dart';
import 'package:swipewardrobe/state/app_state.dart';
import 'package:swipewardrobe/widgets/common.dart';

void _snack(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(message)));
}

void _push(BuildContext context, Widget screen) {
  Navigator.of(context).push(
    MaterialPageRoute<void>(builder: (_) => screen),
  );
}

// =============================================================================
// 70 — Edit Profile
// =============================================================================

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key, required this.state});

  final AppState state;

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  late final TextEditingController _name;
  late final TextEditingController _location;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.state.preferences.displayName);
    _location =
        TextEditingController(text: widget.state.preferences.homeLocation);
  }

  @override
  void dispose() {
    _name.dispose();
    _location.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    await widget.state.updatePreferences(
      widget.state.preferences.copyWith(
        displayName: _name.text.trim(),
        homeLocation: _location.text.trim(),
      ),
    );
    if (!mounted) return;
    _snack(context, 'Profile saved');
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final prefs = widget.state.preferences;
    return Scaffold(
      appBar: AppBar(title: const Text('Edit profile')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        children: [
          Center(
            child: CircleAvatar(
              radius: 40,
              child: Text(
                prefs.displayName.isEmpty
                    ? '?'
                    : prefs.displayName[0].toUpperCase(),
                style: Theme.of(context).textTheme.headlineMedium,
              ),
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Profile photos are not part of this build yet — your '
            'initial is used instead.',
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 20),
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
            controller: _location,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              labelText: 'Location',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),
          if (prefs.email.isNotEmpty)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.email_outlined),
              title: const Text('Email'),
              subtitle: Text(prefs.email),
            ),
          const SizedBox(height: 16),
          FilledButton(onPressed: _save, child: const Text('Save')),
        ],
      ),
    );
  }
}

// =============================================================================
// 71 — Style Settings
// =============================================================================

class StyleSettingsScreen extends StatefulWidget {
  const StyleSettingsScreen({super.key, required this.state});

  final AppState state;

  @override
  State<StyleSettingsScreen> createState() => _StyleSettingsScreenState();
}

class _StyleSettingsScreenState extends State<StyleSettingsScreen> {
  static const List<String> _styles = <String>[
    'Minimal', 'Classic', 'Streetwear', 'Boho', 'Formal', 'Sporty',
    'Vintage',
  ];
  static const List<String> _fits = <String>[
    'Relaxed', 'Tailored', 'Oversized', 'Slim',
  ];
  static const List<String> _palette = <String>[
    'Black', 'White', 'Ivory', 'Beige', 'Brown', 'Navy', 'Grey',
    'Red', 'Pink', 'Green', 'Olive', 'Camel', 'Gold', 'Burgundy',
    'Mustard', 'Lavender',
  ];

  late Set<String> _stylesSel;
  late Set<String> _colorsSel;
  late String _fit;

  @override
  void initState() {
    super.initState();
    final prefs = widget.state.preferences;
    _stylesSel = prefs.preferredStyles.toSet();
    _colorsSel = prefs.favoriteColors.toSet();
    _fit = prefs.preferredFit;
  }

  Future<void> _save() async {
    await widget.state.updatePreferences(
      widget.state.preferences.copyWith(
        preferredStyles: _stylesSel.toList(),
        favoriteColors: _colorsSel.toList(),
        preferredFit: _fit,
      ),
    );
    if (!mounted) return;
    _snack(context, 'Style settings saved');
    Navigator.of(context).pop();
  }

  Widget _multi(List<String> options, Set<String> selected) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final option in options)
          FilterChip(
            label: Text(option),
            selected: selected.contains(option),
            onSelected: (isSelected) => setState(() {
              if (isSelected) {
                selected.add(option);
              } else {
                selected.remove(option);
              }
            }),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Style settings')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          const SectionHeader(title: 'Styles'),
          _multi(_styles, _stylesSel),
          const SectionHeader(title: 'Favourite colours'),
          _multi(_palette, _colorsSel),
          const SectionHeader(title: 'Fit'),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final option in _fits)
                ChoiceChip(
                  label: Text(option),
                  selected: _fit == option,
                  onSelected: (isSelected) =>
                      setState(() => _fit = isSelected ? option : ''),
                ),
            ],
          ),
          const SizedBox(height: 24),
          FilledButton(onPressed: _save, child: const Text('Save')),
        ],
      ),
    );
  }
}

// =============================================================================
// 72 — Model Preferences
// =============================================================================

class ModelPreferencesScreen extends StatefulWidget {
  const ModelPreferencesScreen({super.key, required this.state});

  final AppState state;

  @override
  State<ModelPreferencesScreen> createState() =>
      _ModelPreferencesScreenState();
}

class _ModelPreferencesScreenState extends State<ModelPreferencesScreen> {
  static const List<String> _options = <String>[
    'Women', 'Men', 'Neutral', 'Prefer not to say',
  ];

  late String _selected;

  @override
  void initState() {
    super.initState();
    _selected = widget.state.preferences.modelPreference;
  }

  Future<void> _save() async {
    await widget.state.updatePreferences(
      widget.state.preferences.copyWith(modelPreference: _selected),
    );
    if (!mounted) return;
    _snack(context, 'Model preference saved');
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Model preferences')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        children: [
          const Text(
            'How outfits are presented to you in Studio previews '
            'and suggestions.',
          ),
          const SizedBox(height: 16),
          for (final option in _options)
            RadioListTile<String>(
              title: Text(option),
              value: option,
              groupValue: _selected,
              onChanged: (value) =>
                  setState(() => _selected = value ?? ''),
            ),
          const SizedBox(height: 16),
          FilledButton(onPressed: _save, child: const Text('Save')),
        ],
      ),
    );
  }
}

// =============================================================================
// 73 — Theme Settings
// =============================================================================

class ThemeSettingsScreen extends StatelessWidget {
  const ThemeSettingsScreen({super.key, required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Theme')),
      body: ListenableBuilder(
        listenable: state,
        builder: (context, _) {
          final mode = state.preferences.themeMode;
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            children: [
              for (final entry in <(String, String, IconData)>[
                (UserPreferences.themeSystem, 'System', Icons.brightness_auto),
                (UserPreferences.themeLight, 'Light — Rose Ivory', Icons.light_mode),
                (UserPreferences.themeDark, 'Dark — Obsidian Rose', Icons.dark_mode),
              ])
                RadioListTile<String>(
                  secondary: Icon(entry.$3),
                  title: Text(entry.$2),
                  value: entry.$1,
                  groupValue: mode,
                  onChanged: (value) {
                    if (value == null) return;
                    state.updatePreferences(
                      state.preferences.copyWith(themeMode: value),
                    );
                  },
                ),
              const SizedBox(height: 12),
              const Text(
                'One brand, two moods: Rose Ivory is the light '
                'editorial theme (warm ivory, burgundy, rose gold); '
                'Obsidian Rose is the dark immersive theme. System '
                'follows your phone\u2019s appearance.',
              ),
            ],
          );
        },
      ),
    );
  }
}

// =============================================================================
// 74 — Notification Settings
// =============================================================================

class NotificationSettingsScreen extends StatefulWidget {
  const NotificationSettingsScreen({super.key, required this.state});

  final AppState state;

  @override
  State<NotificationSettingsScreen> createState() =>
      _NotificationSettingsScreenState();
}

class _NotificationSettingsScreenState
    extends State<NotificationSettingsScreen> {
  bool _dailyIdeas = true;
  bool _reminders = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _dailyIdeas = prefs.getBool('notif_daily_ideas') ?? true;
      _reminders = prefs.getBool('notif_reminders') ?? true;
    });
  }

  Future<void> _store(String key, bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(key, value);
  }

  @override
  Widget build(BuildContext context) {
    final master = widget.state.preferences.notificationsEnabled;
    return Scaffold(
      appBar: AppBar(title: const Text('Notifications')),
      body: ListenableBuilder(
        listenable: widget.state,
        builder: (context, _) {
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            children: [
              SwitchListTile(
                title: const Text('All notifications'),
                value: master,
                onChanged: (value) => widget.state.updatePreferences(
                  widget.state.preferences
                      .copyWith(notificationsEnabled: value),
                ),
              ),
              SwitchListTile(
                title: const Text('Daily outfit ideas'),
                value: master && _dailyIdeas,
                onChanged: master
                    ? (value) {
                        setState(() => _dailyIdeas = value);
                        _store('notif_daily_ideas', value);
                      }
                    : null,
              ),
              SwitchListTile(
                title: const Text('Planner reminders'),
                value: master && _reminders,
                onChanged: master
                    ? (value) {
                        setState(() => _reminders = value);
                        _store('notif_reminders', value);
                      }
                    : null,
              ),
              const SizedBox(height: 12),
              const Text(
                'Delivery of notifications activates with the '
                'production push setup; these switches record your '
                'choices on this device.',
              ),
            ],
          );
        },
      ),
    );
  }
}

// =============================================================================
// 75 — Privacy & Data  ·  83 — Privacy Policy  ·  84 — Terms
// =============================================================================

class PrivacyDataScreen extends StatelessWidget {
  const PrivacyDataScreen({super.key, required this.state});

  final AppState state;

  Future<void> _export(BuildContext context) async {
    final data = <String, Object?>{
      'preferences': state.preferences.toJson(),
      'garments': state.garments.map((g) => g.toJson()).toList(),
      'outfits': state.outfits.map((o) => o.toJson()).toList(),
    };
    await Clipboard.setData(
      ClipboardData(text: jsonEncode(data)),
    );
    if (!context.mounted) return;
    _snack(context, 'Your data was copied to the clipboard as JSON');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Privacy & data')),
      body: ListenableBuilder(
        listenable: state,
        builder: (context, _) {
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            children: [
              const SectionHeader(
                title: 'What is stored',
                subtitle: 'In local mode, everything stays on this '
                    'device — no account server sees it.',
              ),
              ListTile(
                title: Text('${state.garments.length} garments'),
              ),
              ListTile(
                title: Text('${state.outfits.length} outfits'),
              ),
              ListTile(
                title: const Text('Your profile & preferences'),
                subtitle: Text(state.preferences.email.isEmpty
                    ? 'No account email'
                    : state.preferences.email),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () => _export(context),
                icon: const Icon(Icons.download_outlined),
                label: const Text('Export my data (JSON)'),
              ),
              const SizedBox(height: 16),
              ListTile(
                leading: const Icon(Icons.policy_outlined),
                title: const Text('Privacy policy'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _push(context, const PrivacyPolicyScreen()),
              ),
              ListTile(
                leading: const Icon(Icons.description_outlined),
                title: const Text('Terms of service'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _push(context, const TermsScreen()),
              ),
              ListTile(
                leading: Icon(
                  Icons.person_remove_outlined,
                  color: Theme.of(context).colorScheme.error,
                ),
                title: const Text('Delete account'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () =>
                    _push(context, DeleteAccountScreen(state: state)),
              ),
            ],
          );
        },
      ),
    );
  }
}

class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Privacy policy')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        children: const [
          Text(
            'Last updated: December 2026\n\n'
            'Local mode (this build, unless a cloud project is '
            'configured): SwipeWardrobe stores your garments, '
            'photos, outfits and preferences only on your device. '
            'Nothing is uploaded, tracked or shared, and there is '
            'no advertising SDK in the app.\n\n'
            'Photos you pick stay on the device as part of your '
            'wardrobe. AI recognition, the AI stylist and weather '
            'are optional cloud features: when a developer '
            'configures them, only the image or question needed for '
            'that request is sent to that provider, under that '
            'provider\u2019s policy.\n\n'
            'You can export or permanently erase everything at '
            'any time from Profile → Privacy & Data. Erasure on '
            'this device is immediate and irreversible.',
          ),
        ],
      ),
    );
  }
}

class TermsScreen extends StatelessWidget {
  const TermsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Terms of service')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        children: const [
          Text(
            'Last updated: December 2026\n\n'
            'SwipeWardrobe helps you organise your own wardrobe '
            'and suggests outfits from the clothes you own. '
            'Suggestions are generated by on-device rules (and, '
            'when configured, an AI service) and are provided '
            '“as is” — style advice, not a guarantee.\n\n'
            'You are responsible for the content you add. Do not '
            'add photos you do not have the right to use.\n\n'
            'Pro is a subscription billed by the App Store / '
            'Google Play when store billing is configured for '
            'the build; it can be cancelled in the store at any '
            'time. Free-plan allowances are shown in Usage & '
            'Limits.\n\n'
            'We may update these terms with the app; continued '
            'use means acceptance of the current version.',
          ),
        ],
      ),
    );
  }
}

// =============================================================================
// 78 — Usage & Limits
// =============================================================================

class UsageLimitsScreen extends StatelessWidget {
  const UsageLimitsScreen({super.key, required this.state});

  final AppState state;

  Widget _meter(
    BuildContext context,
    String label,
    int used,
    int limit,
    bool pro,
  ) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(label, style: theme.textTheme.titleMedium)),
              Text(pro ? '$used · Unlimited' : '$used / $limit'),
            ],
          ),
          const SizedBox(height: 6),
          LinearProgressIndicator(
            value: pro ? 0 : (used / limit).clamp(0.0, 1.0),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Usage & limits')),
      body: ListenableBuilder(
        listenable: state,
        builder: (context, _) {
          final pro = state.preferences.isPro;
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            children: [
              Text(
                pro
                    ? 'Pro plan — no limits apply.'
                    : 'Free plan allowances for this app. These are '
                        'real counts from your wardrobe.',
              ),
              const SizedBox(height: 12),
              _meter(
                context,
                'Garments',
                state.activeGarments.length,
                AppConfig.freeGarmentLimit,
                pro,
              ),
              _meter(
                context,
                'Saved outfits',
                state.savedOutfits.length,
                AppConfig.freeSavedOutfitLimit,
                pro,
              ),
              _meter(
                context,
                'Outfits created (total)',
                state.outfits.length,
                AppConfig.freeDailyGenerationLimit * 30,
                pro,
              ),
            ],
          );
        },
      ),
    );
  }
}

// =============================================================================
// 81 — Send Feedback  ·  82 — About
// =============================================================================

class FeedbackScreen extends StatefulWidget {
  const FeedbackScreen({super.key});

  @override
  State<FeedbackScreen> createState() => _FeedbackScreenState();
}

class _FeedbackScreenState extends State<FeedbackScreen> {
  static const List<String> _categories = <String>[
    'Bug', 'Idea', 'Outfits', 'Other',
  ];
  String _category = 'Idea';
  final _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_text.text.trim().isEmpty) {
      _snack(context, 'Write a little feedback first.');
      return;
    }
    final prefs = await SharedPreferences.getInstance();
    final existing = prefs.getStringList('feedback_v1') ?? <String>[];
    existing.add(
      jsonEncode(<String, Object?>{
        'category': _category,
        'text': _text.text.trim(),
        'at': DateTime.now().toIso8601String(),
      }),
    );
    await prefs.setStringList('feedback_v1', existing);
    if (!mounted) return;
    _snack(
      context,
      'Thanks! Feedback is saved on this device — sending to the '
      'team activates with the production support setup.',
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Send feedback')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        children: [
          Wrap(
            spacing: 8,
            children: [
              for (final category in _categories)
                ChoiceChip(
                  label: Text(category),
                  selected: _category == category,
                  onSelected: (_) => setState(() => _category = category),
                ),
            ],
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _text,
            maxLines: 6,
            decoration: const InputDecoration(
              labelText: 'Your feedback',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 20),
          FilledButton(onPressed: _send, child: const Text('Send')),
        ],
      ),
    );
  }
}

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('About')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        children: [
          const Icon(Icons.checkroom, size: 56),
          const SizedBox(height: 12),
          Text(
            'SwipeWardrobe',
            textAlign: TextAlign.center,
            style: theme.textTheme.headlineMedium,
          ),
          const SizedBox(height: 4),
          Text(
            AppConfig.tagline,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontStyle: FontStyle.italic,
            ),
          ),
          const SizedBox(height: 20),
          const ListTile(
            title: Text('Version'),
            subtitle: Text('1.0.0 (build 1)'),
          ),
          const ListTile(
            title: Text('Design'),
            subtitle: Text(
              'Obsidian Rose (dark) & Rose Ivory (light) themes — '
              'Deep Burgundy & Rose Gold brand. EB Garamond + '
              'Manrope in light mode; Playfair Display + Plus '
              'Jakarta Sans in dark mode. Open fonts, bundled.',
            ),
          ),
          const ListTile(
            title: Text('How it works'),
            subtitle: Text(
              'Outfits are generated on-device from your real '
              'wardrobe by a rule-based engine. Optional cloud '
              'features (accounts, AI, weather, billing) activate '
              'only when a developer configures them.',
            ),
          ),
        ],
      ),
    );
  }
}

// =============================================================================
// 85 — Delete Account
// =============================================================================

class DeleteAccountScreen extends StatefulWidget {
  const DeleteAccountScreen({super.key, required this.state});

  final AppState state;

  @override
  State<DeleteAccountScreen> createState() => _DeleteAccountScreenState();
}

class _DeleteAccountScreenState extends State<DeleteAccountScreen> {
  final _confirm = TextEditingController();

  @override
  void dispose() {
    _confirm.dispose();
    super.dispose();
  }

  bool get _armed => _confirm.text.trim().toUpperCase() == 'DELETE';

  Future<void> _delete() async {
    await widget.state.eraseAllLocalData();
    if (!mounted) return;
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cloud = AppConfig.isSupabaseConfigured;
    return Scaffold(
      appBar: AppBar(title: const Text('Delete account')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        children: [
          Icon(Icons.warning_amber_outlined,
              size: 56, color: theme.colorScheme.error),
          const SizedBox(height: 16),
          Text(
            'This cannot be undone',
            style: theme.textTheme.headlineSmall,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            cloud
                ? 'Your cloud account is deleted through the '
                    'account service; confirming here also erases '
                    'everything stored on this device.'
                : 'This build runs in local mode, so your account '
                    'is this device\u2019s data. Deleting erases all '
                    'garments, outfits and preferences stored here.',
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          TextField(
            controller: _confirm,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Type DELETE to confirm',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 20),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: theme.colorScheme.error,
            ),
            onPressed: _armed ? _delete : null,
            child: const Text('Delete my account'),
          ),
        ],
      ),
    );
  }
}
