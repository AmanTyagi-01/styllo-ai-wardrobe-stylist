import 'dart:io';

import 'package:flutter/material.dart';

import 'package:swipewardrobe/core/models/garment.dart';
import 'package:swipewardrobe/state/app_state.dart';
import 'package:swipewardrobe/widgets/common.dart';

import 'add_garment_screen.dart';

/// Full details for one garment, with favourite / edit / delete
/// actions and outfit suggestions built around this piece.
class GarmentDetailsScreen extends StatelessWidget {
  const GarmentDetailsScreen({
    super.key,
    required this.state,
    required this.garmentId,
  });

  final AppState state;
  final String garmentId;

  String _formatDate(DateTime date) =>
      '${date.day}/${date.month}/${date.year}';

  Widget _imageArea(BuildContext context, Garment garment) {
    final theme = Theme.of(context);
    final path = garment.imagePath;
    const height = 260.0;

    Widget placeholder() {
      return Container(
        height: height,
        width: double.infinity,
        color: theme.colorScheme.surfaceContainerHighest,
        child: Icon(
          categoryIcon(garment.category),
          size: 96,
          color: theme.colorScheme.onSurfaceVariant,
        ),
      );
    }

    if (path == null || path.isEmpty) return placeholder();

    if (path.startsWith('http://') || path.startsWith('https://')) {
      return Image.network(
        path,
        height: height,
        width: double.infinity,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => placeholder(),
      );
    }

    return Image.file(
      File(path),
      height: height,
      width: double.infinity,
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) => placeholder(),
    );
  }

  Widget _attributeRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 130,
            child: Text(
              label,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context, Garment garment) async {
    // Delete or Archive Garment (Stitch 32) is a full screen now.
    final navigator = Navigator.of(context);
    final removed = await navigator.push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => DeleteArchiveGarmentScreen(
          state: state,
          garment: garment,
        ),
      ),
    );
    if (removed == true) navigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Garment details')),
      body: ListenableBuilder(
        listenable: state,
        builder: (context, _) {
          final garment = state.garmentById(garmentId);
          if (garment == null) {
            return EmptyState(
              icon: Icons.help_outline,
              title: 'Garment not found',
              message: 'This piece is no longer in your wardrobe.',
              action: OutlinedButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Back to wardrobe'),
              ),
            );
          }

          final theme = Theme.of(context);
          final suggestions = state.suggestions(
            mustIncludeIds: {garment.id},
            limit: 3,
          );

          return ListView(
            padding: const EdgeInsets.only(bottom: 32),
            children: [
              _imageArea(context, garment),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            garment.name,
                            style: theme.textTheme.headlineSmall?.copyWith(
                              fontFamily: 'serif',
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: garment.isFavorite
                              ? 'Remove from favorites'
                              : 'Add to favorites',
                          icon: Icon(
                            garment.isFavorite
                                ? Icons.favorite
                                : Icons.favorite_border,
                            color: garment.isFavorite
                                ? theme.colorScheme.primary
                                : null,
                          ),
                          onPressed: () =>
                              state.toggleGarmentFavorite(garment.id),
                        ),
                      ],
                    ),
                    Text(
                      categoryLabel(garment.category),
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 12),
                    _attributeRow('Primary color', garment.primaryColor),
                    if (garment.secondaryColors.isNotEmpty)
                      _attributeRow('Secondary colors',
                          garment.secondaryColors.join(', ')),
                    if (garment.pattern.isNotEmpty)
                      _attributeRow('Pattern', garment.pattern),
                    if (garment.material.isNotEmpty)
                      _attributeRow('Material', garment.material),
                    if (garment.brand.isNotEmpty)
                      _attributeRow('Brand', garment.brand),
                    if (garment.seasons.isNotEmpty)
                      _attributeRow('Seasons', garment.seasons.join(', ')),
                    if (garment.occasions.isNotEmpty)
                      _attributeRow(
                          'Occasions', garment.occasions.join(', ')),
                    if (garment.styleTags.isNotEmpty)
                      _attributeRow(
                          'Style tags', garment.styleTags.join(', ')),
                    _attributeRow('Wear count', '${garment.wearCount}'),
                    if (garment.notes.isNotEmpty)
                      _attributeRow('Notes', garment.notes),
                    _attributeRow('Added', _formatDate(garment.createdAt)),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () {
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => AddGarmentScreen(
                                    state: state,
                                    editing: garment,
                                  ),
                                ),
                              );
                            },
                            icon: const Icon(Icons.edit_outlined),
                            label: const Text('Edit'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => _confirmDelete(context, garment),
                            icon: const Icon(Icons.delete_outline),
                            label: const Text('Delete'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    const SectionHeader(
                      title: 'Build an outfit with this piece',
                      subtitle: 'Combinations from your own wardrobe',
                    ),
                    const SizedBox(height: 8),
                    if (suggestions.isEmpty)
                      Text(
                        'Add a compatible bottom and footwear to build '
                        'outfits with this piece.',
                        style: theme.textTheme.bodyMedium,
                      )
                    else
                      for (final suggestion in suggestions)
                        Card(
                          margin: const EdgeInsets.only(bottom: 12),
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  suggestion.garments
                                      .map((g) => g.name)
                                      .join('  •  '),
                                  style: theme.textTheme.titleSmall,
                                ),
                                const SizedBox(height: 6),
                                Text(suggestion.rationale),
                                const SizedBox(height: 12),
                                Align(
                                  alignment: Alignment.centerRight,
                                  child: FilledButton.icon(
                                    onPressed: () {
                                      state.saveOutfit(
                                          outfitFromSuggestion(suggestion));
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                        const SnackBar(
                                            content: Text('Outfit saved')),
                                      );
                                    },
                                    icon: const Icon(
                                        Icons.bookmark_add_outlined),
                                    label: const Text('Save outfit'),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Delete or Archive Garment (Stitch 32).
///
/// Archive keeps the garment and its history but removes it from
/// the active wardrobe and outfit building; Delete removes it
/// permanently (and from any outfits that referenced it).
class DeleteArchiveGarmentScreen extends StatelessWidget {
  const DeleteArchiveGarmentScreen({
    super.key,
    required this.state,
    required this.garment,
  });

  final AppState state;
  final Garment garment;

  Future<void> _archive(BuildContext context) async {
    await state.updateGarment(garment.copyWith(
      isArchived: true,
      updatedAt: DateTime.now(),
    ));
    if (!context.mounted) return;
    Navigator.of(context).pop(true);
  }

  Future<void> _delete(BuildContext context) async {
    await state.deleteGarment(garment.id);
    if (!context.mounted) return;
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Remove garment')),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            GarmentTile(garment: garment, onTap: () {}),
            const SizedBox(height: 20),
            Text(
              'Archive or delete "${garment.name}"?',
              style: theme.textTheme.headlineSmall,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            const Text(
              'Archiving keeps the piece and its wear history, '
              'but hides it from your active wardrobe and outfit '
              'building. Deleting is permanent.',
              textAlign: TextAlign.center,
            ),
            const Spacer(),
            OutlinedButton.icon(
              onPressed: () => _archive(context),
              icon: const Icon(Icons.archive_outlined),
              label: const Text('Archive garment'),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: theme.colorScheme.error,
              ),
              onPressed: () => _delete(context),
              icon: const Icon(Icons.delete_outline),
              label: const Text('Delete permanently'),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancel'),
            ),
          ],
        ),
      ),
    );
  }
}
