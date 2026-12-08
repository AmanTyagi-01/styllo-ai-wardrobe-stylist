import 'package:flutter/material.dart';

import 'package:swipewardrobe/core/config/app_config.dart';
import 'package:swipewardrobe/core/logic/recommendation_engine.dart';
import 'package:swipewardrobe/state/app_state.dart';
import 'package:swipewardrobe/widgets/common.dart';

/// Weather styling.
///
/// Live weather is never invented: until a weather provider is
/// configured, this screen styles by season instead, using the same
/// outfit engine. When a key is configured, the screen says so and
/// still falls back to seasons in this build.
class WeatherScreen extends StatefulWidget {
  const WeatherScreen({super.key, required this.state});

  final AppState state;

  @override
  State<WeatherScreen> createState() => _WeatherScreenState();
}

class _WeatherScreenState extends State<WeatherScreen> {
  static const List<String> _seasons = <String>[
    'Spring',
    'Summer',
    'Monsoon',
    'Autumn',
    'Winter',
  ];

  String? _season;

  AppState get state => widget.state;

  Future<void> _save(OutfitSuggestion suggestion) async {
    final outfit = outfitFromSuggestion(suggestion);
    await state.saveOutfit(outfit);
    await state.setOutfitFlags(outfit.id, saved: true);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Outfit saved')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Weather styling')),
      body: ListenableBuilder(
        listenable: state,
        builder: (context, _) {
          final theme = Theme.of(context);
          final issue = AppConfig.issueFor('Live weather styling');
          final suggestions = _season == null
              ? <OutfitSuggestion>[]
              : state.suggestions(season: _season, limit: 5);

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.cloud_outlined),
                          const SizedBox(width: 8),
                          Text(
                            'Style by season',
                            style: theme.textTheme.titleMedium,
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        AppConfig.isWeatherConfigured
                            ? 'Weather API key detected. Live fetch '
                                'activates in the production build; '
                                'meanwhile style by season:'
                            : issue?.userMessage ??
                                'Live weather is not connected, so outfit '
                                    'ideas are based on season instead of '
                                    'today\u2019s weather.',
                        style: theme.textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final season in _seasons)
                    ChoiceChip(
                      label: Text(season),
                      selected: _season == season,
                      onSelected: (selected) =>
                          setState(() => _season = selected ? season : null),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              if (_season == null)
                const EmptyState(
                  icon: Icons.thermostat_outlined,
                  title: 'Pick a season',
                  message: 'Choose a season above and outfits will be '
                      'built from pieces tagged for it.',
                )
              else if (suggestions.isEmpty)
                const EmptyState(
                  icon: Icons.cloud_off_outlined,
                  title: 'No outfits for this season',
                  message: 'No complete outfit could be built from '
                      'pieces tagged for the selected season.',
                )
              else
                for (final suggestion in suggestions)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (final garment in suggestion.garments)
                            GarmentTile(garment: garment, onTap: () {}),
                          Padding(
                            padding:
                                const EdgeInsets.fromLTRB(12, 8, 12, 4),
                            child: Text(suggestion.rationale),
                          ),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(8, 4, 8, 8),
                            child: Align(
                              alignment: Alignment.centerRight,
                              child: FilledButton(
                                onPressed: () => _save(suggestion),
                                child: const Text('Save outfit'),
                              ),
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
