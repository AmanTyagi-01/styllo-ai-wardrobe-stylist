/// Create Outfit flow (Stitch screens 44–51):
/// Landing (44) → Occasion & Style (45) → Weather & Colour (46) →
/// Must-Use & Exclude (47) → Advanced Preferences (48) →
/// Generation Loading (49) → Results (50) / No Outfit Found (51).
///
/// Everything is generated on-device by the rule-based engine from
/// the user's actual wardrobe. No scores are invented.
library;

import 'package:flutter/material.dart';

import 'package:swipewardrobe/core/config/app_config.dart';
import 'package:swipewardrobe/core/logic/recommendation_engine.dart';
import 'package:swipewardrobe/state/app_state.dart';
import 'package:swipewardrobe/widgets/common.dart';

import '../outfit_studio/outfit_studio_screen.dart';

/// Everything the wizard collects, handed to the loading screen.
class CreateRequest {
  const CreateRequest({
    this.occasion,
    this.style,
    this.color,
    this.season,
    this.mustUseId,
    this.excludedIds = const <String>{},
    this.avoidRecentlyWorn = false,
    this.favoritesOnly = false,
  });

  final String? occasion;
  final String? style;
  final String? color;
  final String? season;
  final String? mustUseId;
  final Set<String> excludedIds;
  final bool avoidRecentlyWorn;
  final bool favoritesOnly;
}

// =============================================================================
// 44 — Landing
// =============================================================================

/// The Create tab: intro, the entry into the wizard, and the user's
/// most recent creations.
class CreateOutfitScreen extends StatelessWidget {
  const CreateOutfitScreen({super.key, required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        final theme = Theme.of(context);
        if (state.activeGarments.isEmpty) {
          return const EmptyState(
            icon: Icons.checkroom,
            title: 'Your wardrobe is empty',
            message: 'Add some garments first — outfits are built only '
                'from the clothes you actually own.',
          );
        }
        final recent = state.outfits.reversed.take(5).toList();
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          children: [
            const SectionHeader(
              title: 'Create an outfit',
              subtitle: 'Built from the clothes you actually own',
            ),
            const SizedBox(height: 8),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Icon(Icons.auto_fix_high_outlined, size: 40),
                    const SizedBox(height: 12),
                    Text(
                      'Answer four quick steps and the stylist engine '
                      'will build outfits from your wardrobe — with a '
                      'plain-language reason for every combination.',
                      style: theme.textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) =>
                              CreateWizardScreen(state: state),
                        ),
                      ),
                      icon: const Icon(Icons.play_arrow),
                      label: const Text('Start creating'),
                    ),
                  ],
                ),
              ),
            ),
            if (recent.isNotEmpty) ...[
              const SectionHeader(
                title: 'Recent creations',
                subtitle: 'Outfits you generated or saved before',
              ),
              const SizedBox(height: 8),
              for (final outfit in recent)
                OutfitCard(
                  outfit: outfit,
                  state: state,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => OutfitStudioScreen(
                        state: state,
                        outfit: outfit,
                      ),
                    ),
                  ),
                ),
            ],
          ],
        );
      },
    );
  }
}

// =============================================================================
// 45–48 — Wizard
// =============================================================================

/// Four-step wizard collecting the request (screens 45–48).
class CreateWizardScreen extends StatefulWidget {
  const CreateWizardScreen({super.key, required this.state});

  final AppState state;

  @override
  State<CreateWizardScreen> createState() => _CreateWizardScreenState();
}

class _CreateWizardScreenState extends State<CreateWizardScreen> {
  static const List<String> _occasions = <String>[
    'Casual', 'Work', 'Formal', 'Party', 'Festive', 'Travel',
  ];
  static const List<String> _styles = <String>[
    'Minimal', 'Classic', 'Streetwear', 'Boho', 'Formal', 'Sporty',
  ];
  static const List<String> _seasons = <String>[
    'Spring', 'Summer', 'Monsoon', 'Autumn', 'Winter',
  ];
  static const List<String> _palette = <String>[
    'Black', 'White', 'Ivory', 'Beige', 'Brown', 'Navy', 'Grey',
    'Red', 'Pink', 'Green', 'Olive', 'Camel', 'Gold', 'Burgundy',
    'Mustard', 'Lavender',
  ];

  int _step = 0;
  String? _occasion;
  String? _style;
  String? _color;
  String? _season;
  String? _mustUseId;
  final Set<String> _excluded = <String>{};
  bool _avoidWorn = false;
  bool _favoritesOnly = false;

  AppState get state => widget.state;

  Widget _chipRow(
    List<String> options,
    String? selected,
    ValueChanged<String?> onChanged,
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
                onChanged(isSelected ? option : null),
          ),
      ],
    );
  }

  Widget _step45() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      children: [
        const SectionHeader(
          title: 'Occasion & style',
          subtitle: 'What is this outfit for, and what mood?',
        ),
        const SizedBox(height: 8),
        _chipRow(_occasions, _occasion,
            (value) => setState(() => _occasion = value)),
        const SizedBox(height: 20),
        const SectionHeader(title: 'Style'),
        const SizedBox(height: 8),
        _chipRow(
            _styles, _style, (value) => setState(() => _style = value)),
      ],
    );
  }

  Widget _step46() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      children: [
        const SectionHeader(
          title: 'Weather & colour',
          subtitle: 'Pick the season you are dressing for',
        ),
        const SizedBox(height: 8),
        _chipRow(_seasons, _season,
            (value) => setState(() => _season = value)),
        const SizedBox(height: 12),
        Text(
          AppConfig.isWeatherConfigured
              ? 'Live weather is configured for this build; the '
                  'season stays your choice.'
              : 'Live weather is not configured in this build, so '
                  'the season is picked manually — no weather data is '
                  'invented.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 20),
        const SectionHeader(title: 'Preferred colour'),
        const SizedBox(height: 8),
        _chipRow(
            _palette, _color, (value) => setState(() => _color = value)),
      ],
    );
  }

  Widget _step47() {
    final garments = state.activeGarments;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      children: [
        const SectionHeader(
          title: 'Must-use & exclude',
          subtitle: 'Pin one piece every outfit must include',
        ),
        const SizedBox(height: 8),
        for (final garment in garments)
          RadioListTile<String?>(
            title: Text(garment.name),
            subtitle: Text(
              '${categoryLabel(garment.category)} · '
              '${garment.primaryColor}',
            ),
            value: garment.id,
            groupValue: _mustUseId,
            onChanged: (value) => setState(() => _mustUseId = value),
          ),
        RadioListTile<String?>(
          title: const Text('No must-use piece'),
          value: null,
          groupValue: _mustUseId,
          onChanged: (value) => setState(() => _mustUseId = null),
        ),
        const SectionHeader(
          title: 'Exclude pieces',
          subtitle: 'These will not appear in generated outfits',
        ),
        const SizedBox(height: 8),
        for (final garment in garments)
          CheckboxListTile(
            value: _excluded.contains(garment.id),
            title: Text(garment.name),
            subtitle: Text(
              '${categoryLabel(garment.category)} · '
              '${garment.primaryColor}',
            ),
            onChanged: (checked) => setState(() {
              if (checked ?? false) {
                _excluded.add(garment.id);
              } else {
                _excluded.remove(garment.id);
              }
            }),
          ),
      ],
    );
  }

  Widget _step48() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      children: [
        const SectionHeader(
          title: 'Advanced preferences',
          subtitle: 'Optional fine-tuning',
        ),
        SwitchListTile(
          title: const Text('Avoid recently worn pieces'),
          subtitle: const Text(
            'Pieces from outfits you already marked as worn are '
            'left out.',
          ),
          value: _avoidWorn,
          onChanged: (value) => setState(() => _avoidWorn = value),
        ),
        SwitchListTile(
          title: const Text('Favourites only'),
          subtitle: const Text(
            'Build outfits only from pieces you starred.',
          ),
          value: _favoritesOnly,
          onChanged: (value) => setState(() => _favoritesOnly = value),
        ),
        const SizedBox(height: 12),
        const Card(
          child: Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              'The engine never repeats a combination you already '
              'have saved, and every result explains in plain words '
              'why its pieces work together. No percentage scores '
              'are invented.',
            ),
          ),
        ),
      ],
    );
  }

  void _finish() {
    final request = CreateRequest(
      occasion: _occasion,
      style: _style,
      color: _color,
      season: _season,
      mustUseId: _mustUseId,
      excludedIds: Set<String>.of(_excluded),
      avoidRecentlyWorn: _avoidWorn,
      favoritesOnly: _favoritesOnly,
    );
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => GenerationLoadingScreen(
          state: state,
          request: request,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final steps = <Widget>[_step45(), _step46(), _step47(), _step48()];
    final isLast = _step == steps.length - 1;
    return Scaffold(
      appBar: AppBar(title: const Text('Create outfit')),
      body: Column(
        children: [
          LinearProgressIndicator(value: (_step + 1) / steps.length),
          Expanded(child: steps[_step]),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: Row(
                children: [
                  if (_step > 0)
                    OutlinedButton(
                      onPressed: () => setState(() => _step--),
                      child: const Text('Back'),
                    ),
                  const Spacer(),
                  FilledButton(
                    onPressed: isLast
                        ? _finish
                        : () => setState(() => _step++),
                    child: Text(isLast ? 'Generate outfits' : 'Next'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// =============================================================================
// 49 — Loading  ·  50 — Results  ·  51 — No Outfit Found
// =============================================================================

/// Runs the engine (after a brief, honest build pause) and routes to
/// Results or No Outfit Found.
class GenerationLoadingScreen extends StatefulWidget {
  const GenerationLoadingScreen({
    super.key,
    required this.state,
    required this.request,
  });

  final AppState state;
  final CreateRequest request;

  @override
  State<GenerationLoadingScreen> createState() =>
      _GenerationLoadingScreenState();
}

class _GenerationLoadingScreenState extends State<GenerationLoadingScreen> {
  @override
  void initState() {
    super.initState();
    _run();
  }

  Future<void> _run() async {
    // Brief pause so the loading state is perceptible; the copy says
    // exactly what is happening — outfits are being built on-device.
    await Future<void>.delayed(const Duration(milliseconds: 900));
    if (!mounted) return;
    final state = widget.state;
    final request = widget.request;

    final excluded = Set<String>.of(request.excludedIds);
    if (request.favoritesOnly) {
      excluded.addAll(
        state.activeGarments.where((g) => !g.isFavorite).map((g) => g.id),
      );
    }
    if (request.avoidRecentlyWorn) {
      final wornIds = <String>{
        for (final outfit in state.wornOutfits) ...outfit.garmentIds,
      };
      excluded.addAll(wornIds);
    }
    // A must-use piece always wins over the filters above.
    if (request.mustUseId != null) excluded.remove(request.mustUseId);

    var results = state.suggestions(
      occasion: request.occasion,
      season: request.season,
      mustIncludeIds: request.mustUseId == null
          ? const <String>{}
          : {request.mustUseId!},
      excludedIds: excluded,
      seed: DateTime.now().microsecondsSinceEpoch,
      limit: 8,
    );
    final color = request.color;
    if (color != null) {
      bool matches(OutfitSuggestion s) => s.garments.any(
            (g) => g.primaryColor.toLowerCase() == color.toLowerCase(),
          );
      results = <OutfitSuggestion>[
        ...results.where(matches),
        ...results.where((s) => !matches(s)),
      ];
    }
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => results.isEmpty
            ? NoOutfitScreen(state: state)
            : GenerationResultsScreen(
                state: state,
                request: request,
                results: results,
              ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const CircularProgressIndicator(),
                const SizedBox(height: 24),
                Text(
                  'Building outfits from your wardrobe',
                  style: theme.textTheme.headlineSmall,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                const Text(
                  'Matching colours, occasion and season against the '
                  'clothes you own — on this device.',
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The generated outfits (screen 50).
class GenerationResultsScreen extends StatelessWidget {
  const GenerationResultsScreen({
    super.key,
    required this.state,
    required this.request,
    required this.results,
  });

  final AppState state;
  final CreateRequest request;
  final List<OutfitSuggestion> results;

  Future<void> _openInStudio(
    BuildContext context,
    OutfitSuggestion suggestion,
  ) async {
    final outfit = outfitFromSuggestion(
      suggestion,
      occasion: request.occasion ?? '',
      style: request.style ?? '',
    );
    await state.saveOutfit(outfit);
    if (!context.mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => OutfitStudioScreen(state: state, outfit: outfit),
      ),
    );
  }

  Future<void> _save(
    BuildContext context,
    OutfitSuggestion suggestion,
  ) async {
    final outfit = outfitFromSuggestion(
      suggestion,
      occasion: request.occasion ?? '',
      style: request.style ?? '',
    );
    await state.saveOutfit(outfit);
    await state.setOutfitFlags(outfit.id, saved: true);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Outfit saved')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Your outfits')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          const SectionHeader(
            title: 'Results',
            subtitle: 'Built from your wardrobe',
          ),
          const SizedBox(height: 8),
          for (final suggestion in results)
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
                      child: Text(suggestion.rationale),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(8, 4, 8, 8),
                      child: Wrap(
                        spacing: 8,
                        alignment: WrapAlignment.end,
                        children: [
                          OutlinedButton(
                            onPressed: () =>
                                _openInStudio(context, suggestion),
                            child: const Text('Open in Studio'),
                          ),
                          FilledButton(
                            onPressed: () => _save(context, suggestion),
                            child: const Text('Save'),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Shown when the engine cannot build any outfit (screen 51).
class NoOutfitScreen extends StatelessWidget {
  const NoOutfitScreen({super.key, required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('No outfit found')),
      body: EmptyState(
        icon: Icons.search_off,
        title: 'No outfit found',
        message: 'Your wardrobe could not produce an outfit for '
            'those choices. Try removing exclusions, turning off '
            '“Favourites only”, or adding a few more versatile '
            'pieces (a top, a bottom and footwear are the minimum).',
        action: FilledButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Adjust my choices'),
        ),
      ),
    );
  }
}
