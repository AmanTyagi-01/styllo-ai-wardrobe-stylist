import 'package:flutter/material.dart';

import 'package:swipewardrobe/core/models/outfit.dart';
import 'package:swipewardrobe/state/app_state.dart';
import 'package:swipewardrobe/widgets/common.dart';

import '../outfit_studio/outfit_studio_screen.dart';

/// Outfit history: what you wore, liked and passed on.
class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key, required this.state});

  final AppState state;

  void _open(BuildContext context, Outfit outfit) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => OutfitStudioScreen(state: state, outfit: outfit),
      ),
    );
  }

  Widget _section(
    BuildContext context,
    String title,
    String subtitle,
    List<Outfit> outfits,
  ) {
    if (outfits.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(title: title, subtitle: subtitle),
        const SizedBox(height: 8),
        for (final outfit in outfits)
          OutfitCard(
            outfit: outfit,
            state: state,
            onTap: () => _open(context, outfit),
          ),
        const SizedBox(height: 20),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Outfit history')),
      body: ListenableBuilder(
        listenable: state,
        builder: (context, _) {
          final worn = state.wornOutfits.toList()
            ..sort((a, b) {
              final aDate = a.wornDate ?? DateTime.fromMillisecondsSinceEpoch(0);
              final bDate = b.wornDate ?? DateTime.fromMillisecondsSinceEpoch(0);
              return bDate.compareTo(aDate);
            });
          final liked = state.likedOutfits;
          final passed =
              state.outfits.where((o) => o.isDisliked).toList();

          if (worn.isEmpty && liked.isEmpty && passed.isEmpty) {
            return const EmptyState(
              icon: Icons.history,
              title: 'No history yet',
              message: 'Outfits you wear, like or pass on in Discover '
                  'will show up here.',
            );
          }

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            children: [
              _section(
                context,
                'Recently worn',
                'Outfits you actually wore, newest first',
                worn,
              ),
              _section(
                context,
                'Liked',
                'Outfits you swiped right on',
                liked,
              ),
              _section(
                context,
                'Passed',
                'Outfits you swiped left on — they shape future decks',
                passed,
              ),
            ],
          );
        },
      ),
    );
  }
}
