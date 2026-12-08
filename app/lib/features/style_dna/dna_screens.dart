/// Style DNA screens (Stitch 104–106): Preferences (read-only
/// summary), Insights (computed observations), Edit (the preference
/// editor). All numbers come from [StyleDnaStats] over real data.
library;

import 'package:flutter/material.dart';

import 'package:swipewardrobe/core/logic/style_dna.dart';
import 'package:swipewardrobe/state/app_state.dart';
import 'package:swipewardrobe/widgets/common.dart';

// =============================================================================
// 104 — Preferences
// =============================================================================

class DnaPreferencesScreen extends StatelessWidget {
  const DnaPreferencesScreen({super.key, required this.state});

  final AppState state;

  Widget _row(String label, String value) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(label),
      subtitle: Text(value.isEmpty ? 'Not set' : value),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Your preferences')),
      body: ListenableBuilder(
        listenable: state,
        builder: (context, _) {
          final prefs = state.preferences;
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            children: [
              _row('Name', prefs.displayName),
              _row('Presentation', prefs.modelPreference),
              _row('Styles', prefs.preferredStyles.join(', ')),
              _row('Favourite colours', prefs.favoriteColors.join(', ')),
              _row('Fit', prefs.preferredFit),
              _row('Occasions', prefs.occasions.join(', ')),
              _row('Climate', prefs.climate),
              _row('Location', prefs.homeLocation),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => DnaEditScreen(state: state),
                  ),
                ),
                icon: const Icon(Icons.edit_outlined),
                label: const Text('Edit preferences'),
              ),
            ],
          );
        },
      ),
    );
  }
}

// =============================================================================
// 105 — Insights
// =============================================================================

class DnaInsightsScreen extends StatelessWidget {
  const DnaInsightsScreen({super.key, required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Insights')),
      body: ListenableBuilder(
        listenable: state,
        builder: (context, _) {
          final stats = StyleDnaStats.compute(state.garments, state.outfits);
          if (stats.totalGarments == 0) {
            return const EmptyState(
              icon: Icons.insights_outlined,
              title: 'No insights yet',
              message: 'Add garments and wear outfits — insights '
                  'are counted from your real wardrobe and history.',
            );
          }
          final neverWorn =
              state.activeGarments.where((g) => g.wearCount == 0).length;
          final topCategory = stats.categoryShares.isEmpty
              ? null
              : stats.categoryShares.first;
          final topColor =
              stats.topColors.isEmpty ? null : stats.topColors.first;
          final insights = <String>[
            if (topCategory != null)
              'Your biggest category is '
                  '${categoryLabel(topCategory.category)} with '
                  '${topCategory.count} pieces '
                  '(${(topCategory.share * 100).round()}% of your '
                  'wardrobe).',
            if (topColor != null)
              '${topColor.color} is your most-owned colour '
                  '(${topColor.count} pieces).',
            '${(stats.wardrobeUtilization * 100).round()}% of your '
                'wardrobe has been worn at least once.',
            if (neverWorn > 0)
              '$neverWorn piece${neverWorn == 1 ? '' : 's'} '
                  '${neverWorn == 1 ? 'has' : 'have'} never been '
                  'worn — the engine can prioritise them if you '
                  'turn off “Favourites only”.',
            if (stats.mostWornGarments.isNotEmpty)
              'Your most worn piece is '
                  '${stats.mostWornGarments.first.name} '
                  '(${stats.mostWornGarments.first.wearCount} wears).',
            if (stats.favoriteStyles.isNotEmpty)
              'Your most tagged style is '
                  '${stats.favoriteStyles.first.style} '
                  '(${stats.favoriteStyles.first.count} pieces).',
          ];
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            children: [
              for (final insight in insights)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.lightbulb_outline),
                        const SizedBox(width: 12),
                        Expanded(child: Text(insight)),
                      ],
                    ),
                  ),
                ),
              const SizedBox(height: 8),
              const Text(
                'Every insight is counted from your garments and '
                'wear history — no estimates or invented scores.',
              ),
            ],
          );
        },
      ),
    );
  }
}

// =============================================================================
// 106 — Edit
// =============================================================================

class DnaEditScreen extends StatefulWidget {
  const DnaEditScreen({super.key, required this.state});

  final AppState state;

  @override
  State<DnaEditScreen> createState() => _DnaEditScreenState();
}

class _DnaEditScreenState extends State<DnaEditScreen> {
  static const List<String> _palette = <String>[
    'Black', 'White', 'Ivory', 'Beige', 'Brown', 'Navy', 'Grey',
    'Red', 'Pink', 'Green', 'Olive', 'Camel', 'Gold', 'Burgundy',
    'Mustard', 'Lavender',
  ];
  static const List<String> _styles = <String>[
    'Minimal', 'Streetwear', 'Classic', 'Boho', 'Formal', 'Sporty',
    'Vintage',
  ];
  static const List<String> _fits = <String>[
    'Relaxed', 'Tailored', 'Oversized', 'Slim',
  ];

  late final TextEditingController _nameController;

  AppState get state => widget.state;

  @override
  void initState() {
    super.initState();
    _nameController =
        TextEditingController(text: state.preferences.displayName);
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _snack(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  bool _containsIgnoreCase(List<String> list, String value) =>
      list.any((e) => e.toLowerCase() == value.toLowerCase());

  List<String> _toggle(List<String> list, String value) {
    if (_containsIgnoreCase(list, value)) {
      return list
          .where((e) => e.toLowerCase() != value.toLowerCase())
          .toList();
    }
    return [...list, value];
  }

  String? _currentFit(String stored) {
    for (final fit in _fits) {
      if (fit.toLowerCase() == stored.toLowerCase()) return fit;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Edit preferences')),
      body: ListenableBuilder(
        listenable: state,
        builder: (context, _) {
          final theme = Theme.of(context);
          final prefs = state.preferences;
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            children: [
              TextField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Display name',
                  border: OutlineInputBorder(),
                ),
                onSubmitted: (_) async {
                  await state.updatePreferences(
                    prefs.copyWith(
                      displayName: _nameController.text.trim(),
                    ),
                  );
                  _snack('Preferences saved');
                },
              ),
              const SizedBox(height: 20),
              Text('Favourite colours', style: theme.textTheme.titleSmall),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final color in _palette)
                    FilterChip(
                      label: Text(color),
                      selected: _containsIgnoreCase(prefs.favoriteColors, color),
                      onSelected: (_) async {
                        await state.updatePreferences(prefs.copyWith(
                          favoriteColors: _toggle(prefs.favoriteColors, color),
                        ));
                      },
                    ),
                ],
              ),
              const SizedBox(height: 16),
              Text('Preferred styles', style: theme.textTheme.titleSmall),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final style in _styles)
                    FilterChip(
                      label: Text(style),
                      selected:
                          _containsIgnoreCase(prefs.preferredStyles, style),
                      onSelected: (_) async {
                        await state.updatePreferences(prefs.copyWith(
                          preferredStyles:
                              _toggle(prefs.preferredStyles, style),
                        ));
                      },
                    ),
                ],
              ),
              const SizedBox(height: 16),
              Text('Preferred fit', style: theme.textTheme.titleSmall),
              const SizedBox(height: 8),
              DropdownButton<String>(
                isExpanded: true,
                value: _currentFit(prefs.preferredFit),
                hint: const Text('Select a fit'),
                items: [
                  for (final fit in _fits)
                    DropdownMenuItem<String>(value: fit, child: Text(fit)),
                ],
                onChanged: (value) async {
                  if (value == null) return;
                  await state.updatePreferences(
                    prefs.copyWith(preferredFit: value),
                  );
                  _snack('Preferences saved');
                },
              ),
            ],
          );
        },
      ),
    );
  }
}
