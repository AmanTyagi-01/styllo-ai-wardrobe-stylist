import 'package:flutter/material.dart';

import 'package:swipewardrobe/core/logic/recommendation_engine.dart';
import 'package:swipewardrobe/core/models/garment.dart';
import 'package:swipewardrobe/core/models/outfit.dart';
import 'package:swipewardrobe/state/app_state.dart';
import 'package:swipewardrobe/widgets/common.dart';

import 'studio_screens.dart';

/// Outfit Studio — inspect and edit one outfit piece by piece.
///
/// Every change is persisted immediately through [AppState.saveOutfit].
/// The preview shows the user's actual garment photos; there is no
/// virtual try-on in this build and the screen says so.
class OutfitStudioScreen extends StatefulWidget {
  const OutfitStudioScreen({
    super.key,
    required this.state,
    required this.outfit,
  });

  final AppState state;
  final Outfit outfit;

  @override
  State<OutfitStudioScreen> createState() => _OutfitStudioScreenState();
}

class _OutfitStudioScreenState extends State<OutfitStudioScreen> {
  late Outfit _outfit;
  List<OutfitSuggestion> _alternatives = <OutfitSuggestion>[];

  AppState get state => widget.state;

  @override
  void initState() {
    super.initState();
    _outfit = widget.outfit;
  }

  void _snack(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _apply(Outfit updated) async {
    await state.saveOutfit(updated);
    if (!mounted) return;
    setState(() => _outfit = updated);
  }

  Future<void> _replace(Garment current) async {
    // Full-screen replace flow (Stitch 55–58) ending in the
    // Preview & Undo step (59). The screen persists on "Keep".
    final updated = await Navigator.of(context).push<Outfit>(
      MaterialPageRoute<Outfit>(
        builder: (_) => ReplaceGarmentScreen(
          state: state,
          outfit: _outfit,
          current: current,
        ),
      ),
    );
    if (updated != null && mounted) {
      setState(() => _outfit = updated);
    }
  }

  Future<void> _remove(Garment garment) async {
    if (_outfit.garmentIds.length <= 1) {
      _snack('An outfit needs at least one piece.');
      return;
    }
    final newIds =
        _outfit.garmentIds.where((id) => id != garment.id).toList();
    await _apply(_outfit.copyWith(garmentIds: newIds));
  }

  Future<void> _addItem() async {
    final available = state.activeGarments
        .where((g) => !_outfit.garmentIds.contains(g.id))
        .toList()
      ..sort((a, b) => a.category.name.compareTo(b.category.name));
    if (available.isEmpty) {
      _snack('Every piece in your wardrobe is already in this outfit.');
      return;
    }
    final picked = await showModalBottomSheet<Garment>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            const SectionHeader(
              title: 'Add a piece',
              subtitle: 'From your wardrobe',
            ),
            for (final garment in available)
              GarmentTile(
                garment: garment,
                onTap: () => Navigator.of(sheetContext).pop(garment),
              ),
          ],
        ),
      ),
    );
    if (picked == null) return;
    await _apply(
      _outfit.copyWith(garmentIds: [..._outfit.garmentIds, picked.id]),
    );
  }

  void _regenerate() {
    if (_outfit.garmentIds.isEmpty) return;
    setState(() {
      _alternatives = state.suggestions(
        mustIncludeIds: {_outfit.garmentIds.first},
        limit: 5,
      );
    });
  }

  Future<void> _useAlternative(OutfitSuggestion suggestion) async {
    await _apply(_outfit.copyWith(
      garmentIds: suggestion.garmentIds,
      rationale: suggestion.rationale,
    ));
    setState(() => _alternatives = <OutfitSuggestion>[]);
    _snack('Outfit updated');
  }

  Future<void> _markWorn() async {
    await state.markOutfitWorn(_outfit.id);
    if (!mounted) return;
    setState(() => _outfit = _outfit.copyWith(isWorn: true));
    _snack('Marked as worn — wear counts updated');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Outfit Studio')),
      body: ListenableBuilder(
        listenable: state,
        builder: (context, _) {
          final theme = Theme.of(context);
          final garments = _outfit.garmentIds
              .map(state.garmentById)
              .whereType<Garment>()
              .toList();

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              Text(_outfit.title, style: theme.textTheme.headlineSmall),
              if (_outfit.rationale.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(_outfit.rationale, style: theme.textTheme.bodyMedium),
              ],
              const SizedBox(height: 8),
              Text(
                'Preview uses your actual garment photos — virtual '
                'try-on is not part of this build.',
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(height: 16),
              const SectionHeader(title: 'Pieces in this outfit'),
              const SizedBox(height: 4),
              for (final garment in garments)
                Row(
                  children: [
                    Expanded(
                      child: GarmentTile(garment: garment, onTap: () {}),
                    ),
                    PopupMenuButton<String>(
                      tooltip: 'Edit piece',
                      onSelected: (value) {
                        if (value == 'replace') _replace(garment);
                        if (value == 'remove') _remove(garment);
                      },
                      itemBuilder: (_) => const [
                        PopupMenuItem<String>(
                          value: 'replace',
                          child: Text('Replace'),
                        ),
                        PopupMenuItem<String>(
                          value: 'remove',
                          child: Text('Remove'),
                        ),
                      ],
                    ),
                  ],
                ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: _addItem,
                icon: const Icon(Icons.add),
                label: const Text('Add item'),
              ),
              const SizedBox(height: 20),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilledButton.icon(
                    onPressed: () => _snack('Saved'),
                    icon: const Icon(Icons.check),
                    label: const Text('Save changes'),
                  ),
                  OutlinedButton.icon(
                    onPressed: _markWorn,
                    icon: const Icon(Icons.checkroom),
                    label: const Text('Mark as worn'),
                  ),
                  OutlinedButton.icon(
                    onPressed: _regenerate,
                    icon: const Icon(Icons.auto_fix_high_outlined),
                    label: const Text('Regenerate alternatives'),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => ModelViewScreen(
                          state: state,
                          outfit: _outfit,
                        ),
                      ),
                    ),
                    icon: const Icon(Icons.accessibility_new_outlined),
                    label: const Text('Model view'),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => OutfitRevealScreen(
                          state: state,
                          outfit: _outfit,
                        ),
                      ),
                    ),
                    icon: const Icon(Icons.celebration_outlined),
                    label: const Text('Reveal outfit'),
                  ),
                ],
              ),
              if (_alternatives.isNotEmpty) ...[
                const SizedBox(height: 24),
                const SectionHeader(
                  title: 'Alternatives',
                  subtitle: 'Built around the first piece of this outfit',
                ),
                const SizedBox(height: 8),
                for (final suggestion in _alternatives)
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
                            padding:
                                const EdgeInsets.fromLTRB(8, 4, 8, 8),
                            child: Align(
                              alignment: Alignment.centerRight,
                              child: FilledButton(
                                onPressed: () => _useAlternative(suggestion),
                                child: const Text('Use this'),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ],
          );
        },
      ),
    );
  }
}
