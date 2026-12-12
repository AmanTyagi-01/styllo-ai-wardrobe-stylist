/// Outfit Studio screens (Stitch 53–60):
/// Model View (53), Outfit Detail (54, also Saved Detail 62),
/// Replace Top/Bottom/Footwear/Accessories (55–58),
/// Preview & Undo (59), Updated Outfit — Model Reveal (60).
///
/// Previews always use the user's actual garment photos. There is no
/// virtual try-on in this build and the screens say so.
library;

import 'dart:io';

import 'package:flutter/material.dart';

import 'package:swipewardrobe/core/models/garment.dart';
import 'package:swipewardrobe/core/models/outfit.dart';
import 'package:swipewardrobe/state/app_state.dart';
import 'package:swipewardrobe/widgets/common.dart';

import '../wardrobe/garment_details_screen.dart';
import 'outfit_studio_screen.dart';

/// Large image for one garment (photo when present, styled
/// placeholder otherwise).
Widget bigGarmentImage(Garment garment, {double height = 220}) {
  final path = garment.imagePath;
  final placeholder = Container(
    color: ThemeData().colorScheme.surfaceContainerHighest,
    child: Center(
      child: Icon(categoryIcon(garment.category), size: 56),
    ),
  );
  Widget image;
  if (path == null || path.isEmpty) {
    image = placeholder;
  } else if (path.startsWith('http')) {
    image = Image.network(
      path,
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) => placeholder,
    );
  } else {
    image = Image.file(
      File(path),
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) => placeholder,
    );
  }
  return SizedBox(height: height, width: double.infinity, child: image);
}

/// Display order for a schematic outfit presentation: layers first,
/// then top/dress, bottom, footwear, accessories.
int _slotOrder(GarmentCategory category) {
  switch (category) {
    case GarmentCategory.jackets:
    case GarmentCategory.coats:
      return 0;
    case GarmentCategory.dresses:
    case GarmentCategory.tops:
    case GarmentCategory.shirts:
    case GarmentCategory.tshirts:
      return 1;
    case GarmentCategory.trousers:
    case GarmentCategory.jeans:
    case GarmentCategory.skirts:
      return 2;
    case GarmentCategory.footwear:
      return 3;
    case GarmentCategory.accessories:
    case GarmentCategory.bags:
    case GarmentCategory.other:
      return 4;
  }
}

List<Garment> orderedGarments(AppState state, Outfit outfit) {
  final garments = outfit.garmentIds
      .map(state.garmentById)
      .whereType<Garment>()
      .toList()
    ..sort((a, b) => _slotOrder(a.category).compareTo(_slotOrder(b.category)));
  return garments;
}

// =============================================================================
// 53 — Model View
// =============================================================================

/// Schematic "on the model" presentation of an outfit: the pieces
/// stacked in wearing order, using the user's own garment photos.
class ModelViewScreen extends StatelessWidget {
  const ModelViewScreen({
    super.key,
    required this.state,
    required this.outfit,
  });

  final AppState state;
  final Outfit outfit;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final garments = orderedGarments(state, outfit);
    return Scaffold(
      appBar: AppBar(title: const Text('Model view')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          Text(outfit.title, style: theme.textTheme.headlineSmall),
          const SizedBox(height: 8),
          Text(
            'A schematic preview in wearing order, using your '
            'actual garment photos. It is not a body-accurate '
            'virtual try-on — that needs a dedicated AI service, '
            'which is not configured in this build.',
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: 16),
          for (final garment in garments)
            Card(
              clipBehavior: Clip.antiAlias,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  bigGarmentImage(garment),
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: Text(
                      '${garment.name} · '
                      '${categoryLabel(garment.category)}',
                      style: theme.textTheme.titleMedium,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

// =============================================================================
// 54 / 62 — Outfit Detail
// =============================================================================

/// Read-oriented outfit detail with the main actions. Used from
/// Saved Outfits (62), History and the Studio (54).
class OutfitDetailScreen extends StatelessWidget {
  const OutfitDetailScreen({
    super.key,
    required this.state,
    required this.outfitId,
  });

  final AppState state;
  final String outfitId;

  Outfit? _live() {
    for (final outfit in state.outfits) {
      if (outfit.id == outfitId) return outfit;
    }
    return null;
  }

  Future<void> _delete(BuildContext context, Outfit outfit) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete this outfit?'),
        content: const Text(
          'The outfit is removed. The garments stay in your '
          'wardrobe.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await state.deleteOutfit(outfit.id);
    if (context.mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Outfit detail')),
      body: ListenableBuilder(
        listenable: state,
        builder: (context, _) {
          final outfit = _live();
          if (outfit == null) {
            return const EmptyState(
              icon: Icons.search_off,
              title: 'Outfit not found',
              message: 'This outfit no longer exists.',
            );
          }
          final theme = Theme.of(context);
          final garments = orderedGarments(state, outfit);
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            children: [
              Text(outfit.title, style: theme.textTheme.headlineSmall),
              if (outfit.occasion.isNotEmpty || outfit.style.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    [
                      if (outfit.occasion.isNotEmpty) outfit.occasion,
                      if (outfit.style.isNotEmpty) outfit.style,
                    ].join(' · '),
                    style: theme.textTheme.bodyMedium,
                  ),
                ),
              if (outfit.rationale.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(outfit.rationale),
              ],
              const SectionHeader(title: 'Pieces'),
              for (final garment in garments)
                GarmentTile(
                  garment: garment,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => GarmentDetailsScreen(
                        state: state,
                        garmentId: garment.id,
                      ),
                    ),
                  ),
                ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilledButton.icon(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => OutfitStudioScreen(
                          state: state,
                          outfit: outfit,
                        ),
                      ),
                    ),
                    icon: const Icon(Icons.edit_outlined),
                    label: const Text('Open in Studio'),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => ModelViewScreen(
                          state: state,
                          outfit: outfit,
                        ),
                      ),
                    ),
                    icon: const Icon(Icons.accessibility_new_outlined),
                    label: const Text('Model view'),
                  ),
                  OutlinedButton.icon(
                    onPressed: () async {
                      await state.markOutfitWorn(outfit.id);
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Marked as worn'),
                        ),
                      );
                    },
                    icon: const Icon(Icons.checkroom),
                    label: const Text('Mark as worn'),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => state.setOutfitFlags(
                      outfit.id,
                      saved: !outfit.isSaved,
                    ),
                    icon: Icon(
                      outfit.isSaved
                          ? Icons.bookmark
                          : Icons.bookmark_border,
                    ),
                    label: Text(outfit.isSaved ? 'Saved' : 'Save'),
                  ),
                  TextButton.icon(
                    onPressed: () => _delete(context, outfit),
                    icon: Icon(
                      Icons.delete_outline,
                      color: theme.colorScheme.error,
                    ),
                    label: Text(
                      'Delete outfit',
                      style: TextStyle(color: theme.colorScheme.error),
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
// 55–58 — Replace (per category)  ·  59 — Preview & Undo
// =============================================================================

/// Full-screen replacement picker for one outfit slot. Picking a
/// candidate moves to the Preview & Undo step (59); nothing is
/// persisted until the user keeps the change.
class ReplaceGarmentScreen extends StatefulWidget {
  const ReplaceGarmentScreen({
    super.key,
    required this.state,
    required this.outfit,
    required this.current,
  });

  final AppState state;
  final Outfit outfit;
  final Garment current;

  @override
  State<ReplaceGarmentScreen> createState() => _ReplaceGarmentScreenState();
}

class _ReplaceGarmentScreenState extends State<ReplaceGarmentScreen> {
  Garment? _candidate;

  AppState get state => widget.state;

  String get _title {
    switch (widget.current.category) {
      case GarmentCategory.tops:
      case GarmentCategory.shirts:
      case GarmentCategory.tshirts:
        return 'Replace top';
      case GarmentCategory.trousers:
      case GarmentCategory.jeans:
      case GarmentCategory.skirts:
        return 'Replace bottom';
      case GarmentCategory.footwear:
        return 'Replace footwear';
      case GarmentCategory.accessories:
      case GarmentCategory.bags:
        return 'Replace accessories';
      default:
        return 'Replace ${categoryLabel(widget.current.category)}';
    }
  }

  Future<void> _keep() async {
    final candidate = _candidate!;
    final newIds = widget.outfit.garmentIds
        .map((id) => id == widget.current.id ? candidate.id : id)
        .toList();
    final updated = widget.outfit.copyWith(garmentIds: newIds);
    await state.saveOutfit(updated);
    if (!mounted) return;
    Navigator.of(context).pop(updated);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final candidate = _candidate;
    if (candidate != null) {
      // 59 — Preview & Undo
      return Scaffold(
        appBar: AppBar(title: const Text('Preview change')),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          children: [
            const SectionHeader(title: 'Before'),
            GarmentTile(garment: widget.current, onTap: () {}),
            const SectionHeader(title: 'After'),
            GarmentTile(garment: candidate, onTap: () {}),
            const SizedBox(height: 8),
            Text(
              'Nothing is saved until you keep the change.',
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                OutlinedButton.icon(
                  onPressed: () => setState(() => _candidate = null),
                  icon: const Icon(Icons.undo),
                  label: const Text('Undo — pick another'),
                ),
                const Spacer(),
                FilledButton.icon(
                  onPressed: _keep,
                  icon: const Icon(Icons.check),
                  label: const Text('Keep change'),
                ),
              ],
            ),
          ],
        ),
      );
    }

    final candidates = state.activeGarments
        .where((g) =>
            g.category == widget.current.category &&
            g.id != widget.current.id)
        .toList();
    return Scaffold(
      appBar: AppBar(title: Text(_title)),
      body: candidates.isEmpty
          ? EmptyState(
              icon: Icons.checkroom_outlined,
              title: 'Nothing to swap in',
              message: 'There is no other '
                  '${categoryLabel(widget.current.category).toLowerCase()} '
                  'piece in your wardrobe yet.',
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              children: [
                const SectionHeader(
                  title: 'Currently wearing',
                ),
                GarmentTile(garment: widget.current, onTap: () {}),
                const SectionHeader(
                  title: 'Swap in',
                  subtitle: 'Same category, from your wardrobe',
                ),
                for (final garment in candidates)
                  GarmentTile(
                    garment: garment,
                    onTap: () => setState(() => _candidate = garment),
                  ),
              ],
            ),
    );
  }
}

// =============================================================================
// 60 — Updated Outfit — Model Reveal
// =============================================================================

/// Full-screen reveal of the outfit as it now stands, with the two
/// primary actions: wear it or save it.
class OutfitRevealScreen extends StatelessWidget {
  const OutfitRevealScreen({
    super.key,
    required this.state,
    required this.outfit,
  });

  final AppState state;
  final Outfit outfit;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final garments = orderedGarments(state, outfit);
    return Scaffold(
      appBar: AppBar(title: const Text('Your updated outfit')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          Text(
            outfit.title,
            style: theme.textTheme.headlineSmall,
            textAlign: TextAlign.center,
          ),
          if (outfit.rationale.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              outfit.rationale,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium,
            ),
          ],
          const SizedBox(height: 16),
          for (final garment in garments)
            Card(
              clipBehavior: Clip.antiAlias,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  bigGarmentImage(garment, height: 180),
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: Text(
                      '${garment.name} · '
                      '${categoryLabel(garment.category)}',
                      style: theme.textTheme.titleMedium,
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () async {
                    await state.setOutfitFlags(outfit.id, saved: true);
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Outfit saved')),
                    );
                  },
                  icon: const Icon(Icons.bookmark_border),
                  label: const Text('Save'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton.icon(
                  onPressed: () async {
                    await state.markOutfitWorn(outfit.id);
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Marked as worn')),
                    );
                    Navigator.of(context).pop();
                  },
                  icon: const Icon(Icons.checkroom),
                  label: const Text('Wear this'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
