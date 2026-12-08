import 'package:flutter/material.dart';

import 'package:swipewardrobe/core/logic/style_dna.dart';
import 'package:swipewardrobe/state/app_state.dart';
import 'package:swipewardrobe/widgets/common.dart';

import 'dna_screens.dart';

/// Style DNA — Overview (Stitch 103): descriptive statistics from
/// the user's real wardrobe, with routes to Preferences (104),
/// Insights (105) and Edit (106).
class StyleDnaScreen extends StatelessWidget {
  const StyleDnaScreen({super.key, required this.state});

  final AppState state;

  void _push(BuildContext context, Widget screen) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => screen),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Style DNA')),
      body: ListenableBuilder(
        listenable: state,
        builder: (context, _) {
          final theme = Theme.of(context);
          final stats = StyleDnaStats.compute(state.garments, state.outfits);

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            children: [
              if (stats.totalGarments == 0)
                const EmptyState(
                  icon: Icons.fingerprint_outlined,
                  title: 'Your wardrobe is empty',
                  message: 'Add garments to see your style DNA — '
                      'wardrobe mix, top colours and most worn '
                      'pieces, all counted from your real clothes.',
                )
              else ...[
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(
                      stats.summary(),
                      style: theme.textTheme.bodyLarge,
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                const SectionHeader(
                  title: 'Wardrobe mix',
                  subtitle: 'Share of each category in your wardrobe',
                ),
                const SizedBox(height: 8),
                for (final share in stats.categoryShares) ...[
                  Row(
                    children: [
                      Expanded(
                        child: Text(categoryLabel(share.category)),
                      ),
                      Text('${share.count}'),
                    ],
                  ),
                  const SizedBox(height: 4),
                  LinearProgressIndicator(value: share.share),
                  const SizedBox(height: 10),
                ],
                const SizedBox(height: 8),
                const SectionHeader(title: 'Top colours'),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final entry in stats.topColors)
                      Chip(
                        label: Text('${entry.color} · ${entry.count}'),
                      ),
                  ],
                ),
                const SizedBox(height: 20),
                const SectionHeader(title: 'Most worn'),
                const SizedBox(height: 4),
                if (stats.mostWornGarments.isEmpty)
                  const Text('Nothing worn yet.')
                else
                  for (final garment in stats.mostWornGarments)
                    GarmentTile(garment: garment, onTap: () {}),
                const SizedBox(height: 16),
                Text(
                  'Wardrobe utilisation: '
                  '${(stats.wardrobeUtilization * 100).round()}% of '
                  'your pieces have been worn at least once.',
                  style: theme.textTheme.bodyMedium,
                ),
              ],
              const SizedBox(height: 24),
              const SectionHeader(title: 'Explore'),
              ListTile(
                leading: const Icon(Icons.tune),
                title: const Text('Your preferences'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () =>
                    _push(context, DnaPreferencesScreen(state: state)),
              ),
              ListTile(
                leading: const Icon(Icons.insights_outlined),
                title: const Text('Insights'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () =>
                    _push(context, DnaInsightsScreen(state: state)),
              ),
              ListTile(
                leading: const Icon(Icons.edit_outlined),
                title: const Text('Edit preferences'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () =>
                    _push(context, DnaEditScreen(state: state)),
              ),
            ],
          );
        },
      ),
    );
  }
}
