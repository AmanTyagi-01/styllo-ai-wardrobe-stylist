/// Saved-section screens (Stitch 64, 67): Recently Worn and
/// Remove Saved Outfit — Confirmation.
library;

import 'package:flutter/material.dart';

import 'package:swipewardrobe/core/models/outfit.dart';
import 'package:swipewardrobe/state/app_state.dart';
import 'package:swipewardrobe/widgets/common.dart';

import '../outfit_studio/studio_screens.dart';

String _dateLabel(DateTime? date) {
  if (date == null) return 'Date not recorded';
  const months = <String>[
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
  return '${date.day} ${months[date.month - 1]} ${date.year}';
}

// =============================================================================
// 64 — Recently Worn
// =============================================================================

/// Outfits the user has actually worn, most recent first.
class RecentlyWornScreen extends StatelessWidget {
  const RecentlyWornScreen({super.key, required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Recently worn')),
      body: ListenableBuilder(
        listenable: state,
        builder: (context, _) {
          final worn = state.wornOutfits.toList()
            ..sort((a, b) => (b.wornDate ?? DateTime(0))
                .compareTo(a.wornDate ?? DateTime(0)));
          if (worn.isEmpty) {
            return const EmptyState(
              icon: Icons.history,
              title: 'Nothing worn yet',
              message: 'When you wear an outfit, mark it as worn '
                  'and it will appear here.',
            );
          }
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            children: [
              for (final outfit in worn)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(4, 8, 4, 4),
                      child: Text(
                        _dateLabel(outfit.wornDate),
                        style: Theme.of(context).textTheme.labelLarge,
                      ),
                    ),
                    OutfitCard(
                      outfit: outfit,
                      state: state,
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => OutfitDetailScreen(
                            state: state,
                            outfitId: outfit.id,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
            ],
          );
        },
      ),
    );
  }
}

// =============================================================================
// 67 — Remove Saved Outfit — Confirmation
// =============================================================================

/// Full-screen confirmation before unsaving an outfit (the outfit
/// itself is not deleted — it just leaves the saved collection).
class RemoveSavedConfirmScreen extends StatelessWidget {
  const RemoveSavedConfirmScreen({
    super.key,
    required this.state,
    required this.outfit,
  });

  final AppState state;
  final Outfit outfit;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Remove saved outfit')),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Icon(Icons.bookmark_remove_outlined, size: 56),
            const SizedBox(height: 16),
            Text(
              'Remove this outfit from your saved collection?',
              style: theme.textTheme.headlineSmall,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            const Text(
              'The outfit itself is not deleted — it stays in your '
              'history and creations. It just leaves Saved.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            OutfitCard(outfit: outfit, state: state),
            const Spacer(),
            FilledButton(
              onPressed: () async {
                await state.setOutfitFlags(outfit.id, saved: false);
                if (!context.mounted) return;
                Navigator.of(context).pop();
              },
              child: const Text('Remove from saved'),
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Keep it saved'),
            ),
          ],
        ),
      ),
    );
  }
}
