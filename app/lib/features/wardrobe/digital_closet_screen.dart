import 'dart:io';

import 'package:flutter/material.dart';

import 'package:swipewardrobe/core/models/garment.dart';
import 'package:swipewardrobe/state/app_state.dart';
import 'package:swipewardrobe/widgets/common.dart';

import 'garment_details_screen.dart';

/// Digital Closet (Stitch 107, marked optional in the design).
///
/// A shelf-by-shelf view of the wardrobe: one rail per category
/// with the user's actual garment photos. It is a 2D presentation —
/// a true 3D closet needs a 3D engine, which is out of scope for
/// this build, and the screen does not pretend otherwise.
class DigitalClosetScreen extends StatelessWidget {
  const DigitalClosetScreen({super.key, required this.state});

  final AppState state;

  Widget _thumb(BuildContext context, Garment garment) {
    final path = garment.imagePath;
    Widget image;
    if (path == null || path.isEmpty) {
      image = Container(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        child: Center(child: Icon(categoryIcon(garment.category))),
      );
    } else if (path.startsWith('http')) {
      image = Image.network(
        path,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) =>
            Center(child: Icon(categoryIcon(garment.category))),
      );
    } else {
      image = Image.file(
        File(path),
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) =>
            Center(child: Icon(categoryIcon(garment.category))),
      );
    }
    return Padding(
      padding: const EdgeInsets.only(right: 10),
      child: InkWell(
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => GarmentDetailsScreen(
              state: state,
              garmentId: garment.id,
            ),
          ),
        ),
        child: Column(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: SizedBox(width: 84, height: 104, child: image),
            ),
            const SizedBox(height: 6),
            SizedBox(
              width: 84,
              child: Text(
                garment.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.labelSmall,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Digital closet')),
      body: ListenableBuilder(
        listenable: state,
        builder: (context, _) {
          if (state.activeGarments.isEmpty) {
            return const EmptyState(
              icon: Icons.door_sliding_outlined,
              title: 'Your closet is empty',
              message: 'Add garments and they will appear here, '
                  'arranged shelf by shelf.',
            );
          }
          final byCategory = <GarmentCategory, List<Garment>>{};
          for (final garment in state.activeGarments) {
            byCategory
                .putIfAbsent(garment.category, () => <Garment>[])
                .add(garment);
          }
          final categories = byCategory.keys.toList()
            ..sort((a, b) => a.name.compareTo(b.name));
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            children: [
              const Text(
                'Your wardrobe, shelf by shelf. This is a 2D view — '
                'a full 3D closet needs a 3D engine and is not '
                'part of this build.',
              ),
              for (final category in categories) ...[
                SectionHeader(
                  title: categoryLabel(category),
                  subtitle: '${byCategory[category]!.length} pieces',
                ),
                SizedBox(
                  height: 140,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [
                      for (final garment in byCategory[category]!)
                        _thumb(context, garment),
                    ],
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
