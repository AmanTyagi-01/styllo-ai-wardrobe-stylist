import 'package:flutter/material.dart';

import 'package:swipewardrobe/core/config/app_config.dart';
import 'package:swipewardrobe/state/app_state.dart';

/// Multi-step onboarding (Stitch screens 14–24):
/// Profile → Model Presentation → Style Preferences → Colours → Fit →
/// Occasions → Inspiration → Climate & Location → Notifications →
/// Wardrobe Setup → Completion.
///
/// Every answer is written to [UserPreferences] at the end — nothing
/// is pre-filled with demo data, and the sample wardrobe stays
/// clearly labelled as demo content.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({
    super.key,
    required this.state,
    required this.onDone,
  });

  final AppState state;
  final VoidCallback onDone;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  static const int _stepCount = 11;

  static const List<String> _modelOptions = <String>[
    'Women', 'Men', 'Neutral', 'Prefer not to say',
  ];
  static const List<String> _styleOptions = <String>[
    'Minimal', 'Classic', 'Streetwear', 'Boho', 'Formal', 'Sporty',
    'Vintage',
  ];
  static const List<String> _palette = <String>[
    'Black', 'White', 'Ivory', 'Beige', 'Brown', 'Navy', 'Grey',
    'Red', 'Pink', 'Green', 'Olive', 'Camel', 'Gold', 'Burgundy',
    'Mustard', 'Lavender',
  ];
  static const List<String> _fitOptions = <String>[
    'Relaxed', 'Tailored', 'Oversized', 'Slim',
  ];
  static const List<String> _occasionOptions = <String>[
    'Casual', 'Work', 'Formal', 'Party', 'Festive', 'Travel', 'Sports',
  ];
  static const List<String> _inspirationOptions = <String>[
    'Minimalist chic', 'Old money', 'Street style', 'Y2K',
    'Athleisure', 'Boho free-spirit', 'Sharp tailoring', 'Vintage finds',
  ];
  static const List<String> _climateOptions = <String>[
    'Hot & humid', 'Hot & dry', 'Moderate', 'Cold', 'A bit of everything',
  ];

  int _step = 0;
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _locationController = TextEditingController();

  String _model = '';
  Set<String> _styles = <String>{};
  Set<String> _colors = <String>{};
  String _fit = '';
  Set<String> _occasions = <String>{};
  Set<String> _inspiration = <String>{};
  String _climate = '';
  bool _notifications = true;
  bool _useSample = false;

  @override
  void initState() {
    super.initState();
    final prefs = widget.state.preferences;
    _nameController.text = prefs.displayName;
    _locationController.text = prefs.homeLocation;
    _model = prefs.modelPreference;
    _styles = prefs.preferredStyles.toSet();
    _colors = prefs.favoriteColors.toSet();
    _fit = prefs.preferredFit;
    _occasions = prefs.occasions.toSet();
    _climate = prefs.climate;
    _notifications = prefs.notificationsEnabled;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _locationController.dispose();
    super.dispose();
  }

  String get _name {
    final trimmed = _nameController.text.trim();
    return trimmed.isEmpty ? 'Style Lover' : trimmed;
  }

  void _next() {
    if (_step < _stepCount - 1) {
      setState(() => _step++);
    }
  }

  void _back() {
    if (_step > 0) setState(() => _step--);
  }

  Future<void> _finish() async {
    final mergedStyles = <String>{..._styles, ..._inspiration}.toList();
    await widget.state.updatePreferences(
      widget.state.preferences.copyWith(
        displayName: _name,
        modelPreference: _model,
        preferredStyles: mergedStyles,
        favoriteColors: _colors.toList(),
        preferredFit: _fit,
        occasions: _occasions.toList(),
        climate: _climate,
        homeLocation: _locationController.text.trim(),
        notificationsEnabled: _notifications,
        onboardingComplete: true,
      ),
    );
    if (_useSample) {
      await widget.state.loadSampleWardrobe();
    }
    widget.onDone();
  }

  // ---------------------------------------------------------------------------
  // Step bodies
  // ---------------------------------------------------------------------------

  Widget _singleChips(
    List<String> options,
    String selected,
    ValueChanged<String> onChanged,
  ) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final option in options)
          ChoiceChip(
            label: Text(option),
            selected: selected == option,
            onSelected: (isSelected) =>
                onChanged(isSelected ? option : ''),
          ),
      ],
    );
  }

  Widget _multiChips(
    List<String> options,
    Set<String> selected,
    ValueChanged<Set<String>> onChanged,
  ) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final option in options)
          FilterChip(
            label: Text(option),
            selected: selected.contains(option),
            onSelected: (isSelected) {
              final next = Set<String>.of(selected);
              if (isSelected) {
                next.add(option);
              } else {
                next.remove(option);
              }
              onChanged(next);
            },
          ),
      ],
    );
  }

  Widget _stepScaffold({
    required String title,
    required String subtitle,
    required Widget child,
  }) {
    final theme = Theme.of(context);
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: theme.textTheme.headlineSmall),
          const SizedBox(height: 8),
          Text(
            subtitle,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 24),
          child,
        ],
      ),
    );
  }

  Widget _buildStep() {
    switch (_step) {
      case 0: // 14 — Profile
        return _stepScaffold(
          title: 'Your profile',
          subtitle: 'Just the basics — you can change these anytime '
              'in Profile.',
          child: Column(
            children: [
              CircleAvatar(
                radius: 36,
                child: Text(
                  _name.isEmpty ? '?' : _name[0].toUpperCase(),
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
              ),
              const SizedBox(height: 20),
              TextField(
                controller: _nameController,
                textCapitalization: TextCapitalization.words,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  labelText: 'What should we call you?',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Profile photos can be added later from Edit Profile.',
              ),
            ],
          ),
        );
      case 1: // 15 — Model Presentation
        return _stepScaffold(
          title: 'Model presentation',
          subtitle: 'How should outfits be presented to you?',
          child: _singleChips(
            _modelOptions,
            _model,
            (value) => setState(() => _model = value),
          ),
        );
      case 2: // 16 — Style Preferences
        return _stepScaffold(
          title: 'Style preferences',
          subtitle: 'Pick the styles you reach for most.',
          child: _multiChips(
            _styleOptions,
            _styles,
            (value) => setState(() => _styles = value),
          ),
        );
      case 3: // 17 — Colours
        return _stepScaffold(
          title: 'Colours you love',
          subtitle: 'These get priority when outfits are built.',
          child: _multiChips(
            _palette,
            _colors,
            (value) => setState(() => _colors = value),
          ),
        );
      case 4: // 18 — Fit
        return _stepScaffold(
          title: 'Your fit',
          subtitle: 'How do you like your clothes to fit?',
          child: _singleChips(
            _fitOptions,
            _fit,
            (value) => setState(() => _fit = value),
          ),
        );
      case 5: // 19 — Occasions
        return _stepScaffold(
          title: 'Occasions',
          subtitle: 'What do you dress for, week to week?',
          child: _multiChips(
            _occasionOptions,
            _occasions,
            (value) => setState(() => _occasions = value),
          ),
        );
      case 6: // 20 — Inspiration
        return _stepScaffold(
          title: 'Inspiration',
          subtitle: 'Which looks inspire you? These join your style '
              'preferences.',
          child: _multiChips(
            _inspirationOptions,
            _inspiration,
            (value) => setState(() => _inspiration = value),
          ),
        );
      case 7: // 21 — Climate & Location
        return _stepScaffold(
          title: 'Climate & location',
          subtitle: 'So season suggestions make sense where you live.',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: _locationController,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'City / location (optional)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 20),
              _singleChips(
                _climateOptions,
                _climate,
                (value) => setState(() => _climate = value),
              ),
            ],
          ),
        );
      case 8: // 22 — Notifications
        return _stepScaffold(
          title: 'Notifications',
          subtitle: 'Daily outfit ideas and reminders. You can '
              'change this in settings anytime.',
          child: SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Outfit ideas & reminders'),
            value: _notifications,
            onChanged: (value) => setState(() => _notifications = value),
          ),
        );
      case 9: // 23 — Wardrobe Setup
        return _stepScaffold(
          title: 'Set up your wardrobe',
          subtitle: 'Start exploring with a sample set, or begin '
              'with your own empty wardrobe.',
          child: Column(
            children: [
              RadioListTile<bool>(
                title: const Text('Start with a sample wardrobe'),
                subtitle: const Text(
                  'Demo garments, clearly labelled — clear them '
                  'anytime from Profile.',
                ),
                value: true,
                groupValue: _useSample,
                onChanged: (value) =>
                    setState(() => _useSample = value ?? false),
              ),
              RadioListTile<bool>(
                title: const Text('Start with my empty wardrobe'),
                subtitle: const Text(
                  'Add your real clothes with the + button.',
                ),
                value: false,
                groupValue: _useSample,
                onChanged: (value) =>
                    setState(() => _useSample = value ?? false),
              ),
            ],
          ),
        );
      default: // 24 — Completion
        return _stepScaffold(
          title: 'You\u2019re all set, $_name!',
          subtitle: AppConfig.tagline,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (_styles.isNotEmpty)
                Text('Styles: ${{..._styles, ..._inspiration}.join(', ')}'),
              if (_colors.isNotEmpty)
                Text('Colours: ${_colors.join(', ')}'),
              if (_fit.isNotEmpty) Text('Fit: $_fit'),
              if (_occasions.isNotEmpty)
                Text('Occasions: ${_occasions.join(', ')}'),
              if (_climate.isNotEmpty) Text('Climate: $_climate'),
              const SizedBox(height: 12),
              const Text(
                'Everything can be edited later in Profile → Style '
                'DNA.',
              ),
            ],
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isLast = _step == _stepCount - 1;
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_step == 0) ...[
                Text(
                  'SwipeWardrobe',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  AppConfig.tagline,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontStyle: FontStyle.italic,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 20),
              ],
              Row(
                children: [
                  Expanded(
                    child: LinearProgressIndicator(
                      value: (_step + 1) / _stepCount,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text('${_step + 1} of $_stepCount'),
                ],
              ),
              const SizedBox(height: 24),
              Expanded(child: _buildStep()),
              Row(
                children: [
                  if (_step > 0)
                    OutlinedButton(
                      onPressed: _back,
                      child: const Text('Back'),
                    ),
                  const Spacer(),
                  if (!isLast)
                    TextButton(
                      onPressed: _next,
                      child: const Text('Skip'),
                    ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: isLast ? _finish : _next,
                    child: Text(isLast ? 'Start styling' : 'Continue'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
