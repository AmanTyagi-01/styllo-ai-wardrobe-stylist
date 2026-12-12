import 'package:flutter/material.dart';

import 'package:swipewardrobe/core/config/app_config.dart';
import 'package:swipewardrobe/core/models/garment.dart';
import 'package:swipewardrobe/state/app_state.dart';
import 'package:swipewardrobe/widgets/common.dart';

import '../discover/discover_screen.dart';
import '../inspiration/inspired_by_screen.dart';
import '../planner/planner_screen.dart';
import '../saved/saved_outfits_screen.dart';
import '../stylist/stylist_screens.dart';
import '../wardrobe/add_garment_screen.dart';

/// Home / "Today" screen: greeting, outfit of the day from the local
/// recommendation engine, quick actions, wardrobe counts and an honest
/// weather mini-card.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.state});

  final AppState state;

  static const List<String> _weekdays = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];

  static const List<String> _months = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  String get _dateLine {
    final now = DateTime.now();
    return '${_weekdays[now.weekday - 1]}, ${now.day} '
        '${_months[now.month - 1]} ${now.year}';
  }

  int get _todaySeed {
    final now = DateTime.now();
    return now.year * 10000 + now.month * 100 + now.day;
  }

  void _push(BuildContext context, Widget screen) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => screen),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text(AppConfig.appName)),
      body: ListenableBuilder(
        listenable: state,
        builder: (context, _) {
          final theme = Theme.of(context);
          final name = state.preferences.displayName.trim();
          final suggestions = state.suggestions(seed: _todaySeed, limit: 1);
          final suggestion = suggestions.isEmpty ? null : suggestions.first;

          // Real per-category counts from the active wardrobe.
          final counts = <GarmentCategory, int>{};
          for (final garment in state.activeGarments) {
            counts[garment.category] = (counts[garment.category] ?? 0) + 1;
          }

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
            children: [
              Text(
                'Hello, ${name.isEmpty ? 'there' : name}',
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontFamily: 'serif',
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                _dateLine,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              if (state.usingSampleData) ...[
                const SizedBox(height: 16),
                Card(
                  color: theme.colorScheme.secondaryContainer,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        Icon(
                          Icons.info_outline,
                          color: theme.colorScheme.onSecondaryContainer,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            "You're exploring with a sample wardrobe",
                            style: TextStyle(
                              color: theme.colorScheme.onSecondaryContainer,
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: () => state.clearSampleData(),
                          child: const Text('Clear sample data'),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 24),
              const SectionHeader(
                title: 'Outfit of the day',
                subtitle: 'Built from the clothes already in your wardrobe',
              ),
              const SizedBox(height: 8),
              if (suggestion == null)
                EmptyState(
                  icon: Icons.checkroom,
                  title: 'No outfit yet',
                  message:
                      'Add a top, a bottom and footwear, and today\u2019s '
                      'outfit will be styled from your own clothes.',
                  action: FilledButton.icon(
                    onPressed: () =>
                        _push(context, AddGarmentScreen(state: state)),
                    icon: const Icon(Icons.add),
                    label: const Text('Add garments'),
                  ),
                )
              else
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final garment in suggestion.garments)
                          GarmentTile(garment: garment, onTap: () {}),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
                          child: Text(
                            suggestion.rationale,
                            style: theme.textTheme.bodyMedium,
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(8, 4, 8, 8),
                          child: Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              FilledButton.icon(
                                onPressed: () {
                                  state.saveOutfit(
                                      outfitFromSuggestion(suggestion));
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                        content: Text('Outfit saved')),
                                  );
                                },
                                icon: const Icon(Icons.bookmark_add_outlined),
                                label: const Text('Save outfit'),
                              ),
                              OutlinedButton.icon(
                                onPressed: () {
                                  final outfit =
                                      outfitFromSuggestion(suggestion);
                                  state.saveOutfit(outfit);
                                  state.markOutfitWorn(outfit.id);
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                        content: Text('Marked as worn')),
                                  );
                                },
                                icon: const Icon(Icons.check_circle_outline),
                                label: const Text('Wear it'),
                              ),
                              TextButton.icon(
                                onPressed: () => _push(
                                    context, DiscoverScreen(state: state)),
                                icon: const Icon(Icons.swipe),
                                label: const Text('More ideas'),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              const SizedBox(height: 24),
              const SectionHeader(
                title: 'Quick actions',
                subtitle: 'Jump straight to what you need',
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _QuickAction(
                    icon: Icons.add_a_photo_outlined,
                    label: 'Add garment',
                    onTap: () =>
                        _push(context, AddGarmentScreen(state: state)),
                  ),
                  _QuickAction(
                    icon: Icons.calendar_month_outlined,
                    label: 'Planner',
                    onTap: () => _push(context, PlannerScreen(state: state)),
                  ),
                  _QuickAction(
                    icon: Icons.bookmark_outline,
                    label: 'Saved',
                    onTap: () =>
                        _push(context, SavedOutfitsScreen(state: state)),
                  ),
                  _QuickAction(
                    icon: Icons.auto_awesome_outlined,
                    label: 'Inspired By',
                    onTap: () =>
                        _push(context, InspiredByScreen(state: state)),
                  ),
                  _QuickAction(
                    icon: Icons.chat_bubble_outline,
                    label: 'Stylist',
                    onTap: () =>
                        _push(context, StylistHomeScreen(state: state)),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              const SectionHeader(
                title: 'Your wardrobe at a glance',
                subtitle: 'Live counts from your active wardrobe',
              ),
              const SizedBox(height: 8),
              if (counts.isEmpty)
                Text(
                  'Nothing here yet — add your first garment to see your '
                  'wardrobe at a glance.',
                  style: theme.textTheme.bodyMedium,
                )
              else
                for (final category in GarmentCategory.values)
                  if ((counts[category] ?? 0) > 0)
                    ListTile(
                      leading: Icon(categoryIcon(category)),
                      title: Text(categoryLabel(category)),
                      trailing: Text('${counts[category]}'),
                    ),
              const SizedBox(height: 16),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.cloud_outlined),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          AppConfig.isWeatherConfigured
                              ? 'Weather styling is configured for this '
                                  'build, so outfit ideas can take '
                                  'today\u2019s conditions into account.'
                              : 'Weather styling needs a weather API key '
                                  '— see Setup in Profile. You can still '
                                  'filter outfits by season in Create.',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircleAvatar(
              radius: 24,
              backgroundColor: theme.colorScheme.primaryContainer,
              child: Icon(
                icon,
                color: theme.colorScheme.onPrimaryContainer,
              ),
            ),
            const SizedBox(height: 6),
            Text(label, style: theme.textTheme.labelMedium),
          ],
        ),
      ),
    );
  }
}
