import 'package:flutter/material.dart';

import 'package:swipewardrobe/core/logic/style_dna.dart';
import 'package:swipewardrobe/state/app_state.dart';
import 'package:swipewardrobe/widgets/common.dart';

/// Trends.
///
/// No live trend feed is connected in this build, and the screen
/// says so plainly. Instead of invented trends it shows *personal*
/// trends computed from the user's actual wardrobe and behaviour.
class TrendsScreen extends StatelessWidget {
  const TrendsScreen({super.key, required this.state});

  final AppState state;

  String _capitalise(String text) =>
      text.isEmpty ? text : text[0].toUpperCase() + text.substring(1);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Trends')),
      body: ListenableBuilder(
        listenable: state,
        builder: (context, _) {
          final theme = Theme.of(context);
          final stats = StyleDnaStats.compute(state.garments, state.outfits);

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.trending_up_outlined),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Live trend feeds need a configured data '
                          'source — not connected in this build. Below '
                          'are your personal trends, counted from your '
                          'own wardrobe.',
                          style: theme.textTheme.bodyMedium,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              if (stats.totalGarments == 0)
                const EmptyState(
                  icon: Icons.checkroom,
                  title: 'Your wardrobe is empty',
                  message: 'Add garments and your personal trends — top '
                      'colours, favourite styles, most worn pieces — '
                      'will appear here.',
                )
              else ...[
                const SectionHeader(
                  title: 'Your top colours',
                  subtitle: 'Counted from your garments',
                ),
                const SizedBox(height: 4),
                for (final entry in stats.topColors)
                  ListTile(
                    leading: const Icon(Icons.palette_outlined),
                    title: Text(_capitalise(entry.color)),
                    trailing: Text('${entry.count}'),
                  ),
                const SizedBox(height: 16),
                const SectionHeader(
                  title: 'Your favourite styles',
                  subtitle: 'From outfits you liked or saved',
                ),
                const SizedBox(height: 8),
                if (stats.favoriteStyles.isEmpty)
                  const Text('Like or save some outfits and the styles '
                      'you reach for will show up here.')
                else
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final entry in stats.favoriteStyles)
                        Chip(
                          label: Text('${entry.style} · ${entry.count}'),
                        ),
                    ],
                  ),
                const SizedBox(height: 16),
                const SectionHeader(
                  title: 'Most worn right now',
                  subtitle: 'The pieces you actually reach for',
                ),
                const SizedBox(height: 4),
                if (stats.mostWornGarments.isEmpty)
                  const Text('Nothing worn yet — mark an outfit as '
                      'worn to start the ranking.')
                else
                  for (final garment in stats.mostWornGarments)
                    GarmentTile(garment: garment, onTap: () {}),
              ],
            ],
          );
        },
      ),
    );
  }
}
