/// Shared widgets and small helpers used across features.
library;

import 'dart:io';

import 'package:flutter/material.dart';

import '../core/models/garment.dart';
import '../core/models/outfit.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';

/// Human-readable label for a [GarmentCategory].
String categoryLabel(GarmentCategory category) {
  switch (category) {
    case GarmentCategory.tops:
      return 'Tops';
    case GarmentCategory.shirts:
      return 'Shirts';
    case GarmentCategory.tshirts:
      return 'T-Shirts';
    case GarmentCategory.trousers:
      return 'Trousers';
    case GarmentCategory.jeans:
      return 'Jeans';
    case GarmentCategory.skirts:
      return 'Skirts';
    case GarmentCategory.dresses:
      return 'Dresses';
    case GarmentCategory.jackets:
      return 'Jackets';
    case GarmentCategory.coats:
      return 'Coats';
    case GarmentCategory.footwear:
      return 'Footwear';
    case GarmentCategory.accessories:
      return 'Accessories';
    case GarmentCategory.bags:
      return 'Bags';
    case GarmentCategory.other:
      return 'Other';
  }
}

/// Material icon representing a [GarmentCategory].
IconData categoryIcon(GarmentCategory category) {
  switch (category) {
    case GarmentCategory.tops:
      return Icons.checkroom;
    case GarmentCategory.shirts:
      return Icons.dry_cleaning_outlined;
    case GarmentCategory.tshirts:
      return Icons.checkroom_outlined;
    case GarmentCategory.trousers:
      return Icons.straighten_outlined;
    case GarmentCategory.jeans:
      return Icons.content_cut_outlined;
    case GarmentCategory.skirts:
      return Icons.woman_outlined;
    case GarmentCategory.dresses:
      return Icons.woman_2_outlined;
    case GarmentCategory.jackets:
      return Icons.layers_outlined;
    case GarmentCategory.coats:
      return Icons.ac_unit_outlined;
    case GarmentCategory.footwear:
      return Icons.directions_walk_outlined;
    case GarmentCategory.accessories:
      return Icons.watch_outlined;
    case GarmentCategory.bags:
      return Icons.shopping_bag_outlined;
    case GarmentCategory.other:
      return Icons.more_horiz;
  }
}

/// A section title with an optional subtitle, in the editorial style.
class SectionHeader extends StatelessWidget {
  const SectionHeader({super.key, required this.title, this.subtitle});

  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 20, 4, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: theme.textTheme.headlineMedium),
          if (subtitle != null) ...[
            const SizedBox(height: 2),
            Text(
              subtitle!,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// A centred empty / placeholder state with an optional action.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.action,
  });

  final IconData icon;
  final String title;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 56,
              color: theme.colorScheme.secondary,
            ),
            const SizedBox(height: 16),
            Text(
              title,
              style: theme.textTheme.headlineSmall,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              message,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
            if (action != null) ...[
              const SizedBox(height: 20),
              action!,
            ],
          ],
        ),
      ),
    );
  }
}

/// Placeholder colours for garments without a photo, keyed loosely by
/// colour name so the tile still feels intentional.
const List<Color> _placeholderPalette = <Color>[
  AppColors.softCream,
  AppColors.beige,
  AppColors.sand,
  AppColors.champagne,
  AppColors.taupe,
  AppColors.stoneGrey,
];

Widget _garmentImage(Garment garment) {
  final path = garment.imagePath;
  final placeholder = Container(
    color: _placeholderPalette[
        garment.primaryColor.hashCode.abs() % _placeholderPalette.length],
    child: Center(
      child: Icon(
        categoryIcon(garment.category),
        color: AppColors.espresso,
        size: 28,
      ),
    ),
  );
  if (path == null || path.isEmpty) return placeholder;
  if (path.startsWith('http')) {
    return Image.network(
      path,
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) => placeholder,
    );
  }
  return Image.file(
    File(path),
    fit: BoxFit.cover,
    errorBuilder: (_, __, ___) => placeholder,
  );
}

/// A compact row card for one garment.
class GarmentTile extends StatelessWidget {
  const GarmentTile({super.key, required this.garment, this.onTap});

  final Garment garment;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: SizedBox(
                  width: 64,
                  height: 80,
                  child: _garmentImage(garment),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      garment.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${categoryLabel(garment.category)} • '
                      '${garment.primaryColor}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    if (garment.wearCount > 0) ...[
                      const SizedBox(height: 6),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Chip(
                          visualDensity: VisualDensity.compact,
                          label: Text('Worn ${garment.wearCount}×'),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (garment.isFavorite)
                const Icon(Icons.star, color: AppColors.warning, size: 20),
            ],
          ),
        ),
      ),
    );
  }
}

Widget _badge(BuildContext context, IconData icon, String label) {
  final theme = Theme.of(context);
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(
      color: theme.colorScheme.primaryContainer,
      borderRadius: BorderRadius.circular(12),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13, color: theme.colorScheme.onPrimaryContainer),
        const SizedBox(width: 4),
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: theme.colorScheme.onPrimaryContainer,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    ),
  );
}

/// A card summarising one outfit: title, its garments, the plain
/// rationale, and Saved / Worn / Liked badges.
class OutfitCard extends StatelessWidget {
  const OutfitCard({
    super.key,
    required this.outfit,
    required this.state,
    this.onTap,
  });

  final Outfit outfit;
  final AppState state;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final names = <String>[];
    for (final id in outfit.garmentIds) {
      final garment = state.garmentById(id);
      if (garment != null) names.add(garment.name);
    }
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                outfit.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleLarge,
              ),
              if (names.isNotEmpty) ...[
                const SizedBox(height: 8),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final name in names)
                        Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: Chip(
                            visualDensity: VisualDensity.compact,
                            label: Text(name),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
              if (outfit.rationale.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  outfit.rationale,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
              if (outfit.isSaved || outfit.isWorn || outfit.isLiked) ...[
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  children: [
                    if (outfit.isSaved)
                      _badge(context, Icons.bookmark, 'Saved'),
                    if (outfit.isWorn)
                      _badge(context, Icons.check_circle_outline, 'Worn'),
                    if (outfit.isLiked)
                      _badge(context, Icons.favorite, 'Liked'),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
