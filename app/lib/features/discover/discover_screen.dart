import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:swipewardrobe/core/data/local_store.dart';
import 'package:swipewardrobe/core/logic/recommendation_engine.dart';
import 'package:swipewardrobe/core/models/outfit.dart';
import 'package:swipewardrobe/state/app_state.dart';
import 'package:swipewardrobe/widgets/common.dart';

import '../outfit_studio/outfit_studio_screen.dart';

/// One swiped card, kept so the swipe can be undone.
class _SwipeEntry {
  const _SwipeEntry({required this.outfitId, required this.key});

  final String outfitId;
  final String key;
}

/// Discover — "Swipe Your Style".
///
/// Outfit cards are generated on-device from the user's actual
/// wardrobe by the rule-based recommendation engine. Every swipe is
/// persisted (the outfit is stored with its liked/disliked flag and a
/// swipe-log entry), so passes and likes genuinely shape future decks:
/// stored combinations are excluded from new suggestions.
class DiscoverScreen extends StatefulWidget {
  const DiscoverScreen({super.key, required this.state});

  final AppState state;

  @override
  State<DiscoverScreen> createState() => _DiscoverScreenState();
}

class _DiscoverScreenState extends State<DiscoverScreen> {
  static const List<String> _occasions = <String>[
    'Casual',
    'Work',
    'Formal',
    'Party',
    'Festive',
    'Travel',
  ];

  int _seed = DateTime.now().microsecondsSinceEpoch;
  String? _occasion;

  /// Garment-id keys of cards already swiped in this deck.
  final Set<String> _swipedKeys = <String>{};

  /// Swiped outfits, most recent last — the undo stack.
  final List<_SwipeEntry> _history = <_SwipeEntry>[];

  /// Outfits created from the bookmark button, keyed by combination,
  /// so a later swipe reuses the same record instead of duplicating it.
  final Map<String, Outfit> _pendingSaved = <String, Outfit>{};

  AppState get state => widget.state;

  String _keyFor(OutfitSuggestion suggestion) =>
      suggestion.garmentIds.join(',');

  List<OutfitSuggestion> _deck() {
    final all = state.suggestions(
      occasion: _occasion,
      seed: _seed,
      limit: 10,
    );
    return all.where((s) => !_swipedKeys.contains(_keyFor(s))).toList();
  }

  Future<void> _persistSwipe(
    OutfitSuggestion suggestion,
    bool liked,
  ) async {
    final key = _keyFor(suggestion);
    final cached = _pendingSaved.remove(key);
    final outfit = cached ??
        outfitFromSuggestion(suggestion, occasion: _occasion ?? '');
    await state.saveOutfit(outfit);
    await state.setOutfitFlags(
      outfit.id,
      liked: liked,
      disliked: !liked,
    );
    await state.recordSwipe(
      outfit.id,
      liked ? SwipeDirection.right : SwipeDirection.left,
      outfitTitle: outfit.title,
    );
  }

  void _swipe(OutfitSuggestion suggestion, bool liked) {
    HapticFeedback.lightImpact();
    final key = _keyFor(suggestion);
    final cached = _pendingSaved[key];
    final outfit = cached ??
        outfitFromSuggestion(suggestion, occasion: _occasion ?? '');
    _pendingSaved[key] = outfit;
    setState(() {
      _swipedKeys.add(key);
      _history.add(_SwipeEntry(outfitId: outfit.id, key: key));
    });
    _persistSwipe(suggestion, liked);
  }

  Future<void> _saveCurrent(OutfitSuggestion suggestion) async {
    HapticFeedback.lightImpact();
    final key = _keyFor(suggestion);
    final outfit = _pendingSaved[key] ??
        outfitFromSuggestion(suggestion, occasion: _occasion ?? '');
    _pendingSaved[key] = outfit;
    await state.saveOutfit(outfit);
    await state.setOutfitFlags(outfit.id, saved: true);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Outfit saved')),
    );
  }

  Future<void> _undo() async {
    if (_history.isEmpty) return;
    HapticFeedback.lightImpact();
    final entry = _history.removeLast();
    setState(() => _swipedKeys.remove(entry.key));
    await state.setOutfitFlags(entry.outfitId, liked: false, disliked: false);
  }

  void _shuffle() {
    HapticFeedback.lightImpact();
    setState(() {
      _seed = DateTime.now().microsecondsSinceEpoch;
      _swipedKeys.clear();
      _history.clear();
      _pendingSaved.clear();
    });
  }

  Future<void> _openInStudio(OutfitSuggestion suggestion) async {
    final key = _keyFor(suggestion);
    final outfit = _pendingSaved[key] ??
        outfitFromSuggestion(suggestion, occasion: _occasion ?? '');
    _pendingSaved[key] = outfit;
    await state.saveOutfit(outfit);
    if (!mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => OutfitStudioScreen(state: state, outfit: outfit),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        if (state.activeGarments.isEmpty) {
          return const EmptyState(
            icon: Icons.checkroom,
            title: 'Your wardrobe is empty',
            message: 'Add some garments first — Discover builds outfit '
                'cards from the clothes you actually own.',
          );
        }

        final deck = _deck();
        final current = deck.isEmpty ? null : deck.first;

        return Column(
          children: [
            SizedBox(
              height: 52,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                children: [
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: const Text('All'),
                      selected: _occasion == null,
                      onSelected: (_) => setState(() => _occasion = null),
                    ),
                  ),
                  for (final occasion in _occasions)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(occasion),
                        selected: _occasion == occasion,
                        onSelected: (selected) => setState(
                          () => _occasion = selected ? occasion : null,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Expanded(
              child: current == null
                  ? EmptyState(
                      icon: Icons.style_outlined,
                      title: 'No new combinations',
                      message: 'You have swiped through every combination '
                          'for this filter. Shuffle for a fresh deck.',
                      action: FilledButton.icon(
                        onPressed: _shuffle,
                        icon: const Icon(Icons.shuffle),
                        label: const Text('Shuffle new deck'),
                      ),
                    )
                  : SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                      child: _buildCard(current),
                    ),
            ),
            if (current != null) _buildActions(current),
          ],
        );
      },
    );
  }

  Widget _buildCard(OutfitSuggestion suggestion) {
    final theme = Theme.of(context);
    return Dismissible(
      key: ValueKey<String>('deck-${_keyFor(suggestion)}-$_seed'),
      direction: DismissDirection.horizontal,
      background: Container(
        alignment: Alignment.centerLeft,
        padding: const EdgeInsets.only(left: 24),
        decoration: BoxDecoration(
          color: theme.colorScheme.primaryContainer,
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Icon(Icons.favorite, size: 32),
      ),
      secondaryBackground: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 24),
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Icon(Icons.close, size: 32),
      ),
      onDismissed: (direction) {
        _swipe(suggestion, direction == DismissDirection.startToEnd);
      },
      child: Card(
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
                child: OutlinedButton.icon(
                  onPressed: () => _openInStudio(suggestion),
                  icon: const Icon(Icons.open_in_full_outlined),
                  label: const Text('View in Studio'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildActions(OutfitSuggestion current) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            IconButton.filledTonal(
              tooltip: 'Pass',
              onPressed: () => _swipe(current, false),
              icon: const Icon(Icons.close),
            ),
            IconButton.filledTonal(
              tooltip: 'Undo last swipe',
              onPressed: _history.isEmpty ? null : _undo,
              icon: const Icon(Icons.undo),
            ),
            IconButton.filledTonal(
              tooltip: 'Save outfit',
              onPressed: () => _saveCurrent(current),
              icon: const Icon(Icons.bookmark_border),
            ),
            IconButton.filled(
              tooltip: 'Like outfit',
              onPressed: () => _swipe(current, true),
              icon: const Icon(Icons.favorite),
            ),
          ],
        ),
      ),
    );
  }
}
