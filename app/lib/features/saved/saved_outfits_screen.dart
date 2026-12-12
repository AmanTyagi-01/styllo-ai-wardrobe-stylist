import 'package:flutter/material.dart';

import 'package:swipewardrobe/core/models/outfit.dart';
import 'package:swipewardrobe/state/app_state.dart';
import 'package:swipewardrobe/widgets/common.dart';

import '../outfit_studio/studio_screens.dart';
import 'saved_extra_screens.dart';

/// Saved outfits collection, with title search.
class SavedOutfitsScreen extends StatefulWidget {
  const SavedOutfitsScreen({super.key, required this.state});

  final AppState state;

  @override
  State<SavedOutfitsScreen> createState() => _SavedOutfitsScreenState();
}

class _SavedOutfitsScreenState extends State<SavedOutfitsScreen> {
  String _query = '';

  AppState get state => widget.state;

  void _open(Outfit outfit) {
    // Saved Outfit — Detail (Stitch 62).
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            OutfitDetailScreen(state: state, outfitId: outfit.id),
      ),
    );
  }

  void _confirmRemove(Outfit outfit) {
    // Remove Saved Outfit — Confirmation (Stitch 67).
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            RemoveSavedConfirmScreen(state: state, outfit: outfit),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Saved outfits')),
      body: ListenableBuilder(
        listenable: state,
        builder: (context, _) {
          final query = _query.trim().toLowerCase();
          final outfits = state.savedOutfits
              .where((o) =>
                  query.isEmpty || o.title.toLowerCase().contains(query))
              .toList();

          if (state.savedOutfits.isEmpty) {
            return const EmptyState(
              icon: Icons.bookmark_border,
              title: 'No saved outfits yet',
              message: 'Save outfits you love from Create or Discover '
                  'and they will be kept here.',
            );
          }

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                child: TextField(
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.search),
                    hintText: 'Search saved outfits',
                    border: OutlineInputBorder(),
                  ),
                  onChanged: (value) => setState(() => _query = value),
                ),
              ),
              Expanded(
                child: outfits.isEmpty
                    ? const EmptyState(
                        icon: Icons.search_off,
                        title: 'No matches',
                        message: 'No saved outfit title matches your '
                            'search.',
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                        itemCount: outfits.length,
                        itemBuilder: (context, index) {
                          final outfit = outfits[index];
                          return Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: OutfitCard(
                                  outfit: outfit,
                                  state: state,
                                  onTap: () => _open(outfit),
                                ),
                              ),
                              IconButton(
                                tooltip: 'Remove from saved',
                                icon: const Icon(Icons.bookmark_remove_outlined),
                                onPressed: () => _confirmRemove(outfit),
                              ),
                            ],
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}
