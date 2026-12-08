/// Inspired By flow (Stitch 96–100):
/// Upload (96) → Analysis (97) → Original vs Your Version (98) →
/// Missing Items (99) → Saved (100).
///
/// Matching is honest and simple: the user picks the categories and
/// colours they like in the reference, and the outfit engine builds
/// combinations from their actual garments, ranked by overlap with
/// those picks. There is no visual-AI matching in this build.
library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:swipewardrobe/core/config/app_config.dart';
import 'package:swipewardrobe/core/logic/recommendation_engine.dart';
import 'package:swipewardrobe/core/models/garment.dart';
import 'package:swipewardrobe/state/app_state.dart';
import 'package:swipewardrobe/widgets/common.dart';

import '../outfit_studio/outfit_studio_screen.dart';

const List<String> _palette = <String>[
  'Black', 'White', 'Ivory', 'Beige', 'Brown', 'Navy', 'Grey',
  'Red', 'Pink', 'Green', 'Olive', 'Camel', 'Gold', 'Burgundy',
  'Mustard', 'Lavender',
];

/// What the user marked in the reference look.
class InspirationDraft {
  const InspirationDraft({
    required this.imagePath,
    required this.categories,
    required this.colors,
  });

  final String? imagePath;
  final Set<GarmentCategory> categories;
  final Set<String> colors;
}

int _score(InspirationDraft draft, OutfitSuggestion suggestion) {
  var score = 0;
  for (final garment in suggestion.garments) {
    if (draft.categories.contains(garment.category)) score++;
    if (draft.colors.any(
      (c) => c.toLowerCase() == garment.primaryColor.toLowerCase(),
    )) {
      score++;
    }
  }
  return score;
}

List<GarmentCategory> _missingCategories(
  AppState state,
  InspirationDraft draft,
) {
  return draft.categories
      .where(
        (category) =>
            !state.activeGarments.any((g) => g.category == category),
      )
      .toList();
}

// =============================================================================
// 96 — Upload
// =============================================================================

class InspiredByScreen extends StatefulWidget {
  const InspiredByScreen({super.key, required this.state});

  final AppState state;

  @override
  State<InspiredByScreen> createState() => _InspiredByScreenState();
}

class _InspiredByScreenState extends State<InspiredByScreen> {
  final ImagePicker _picker = ImagePicker();
  String? _imagePath;
  final Set<GarmentCategory> _categories = <GarmentCategory>{};
  final Set<String> _colors = <String>{};

  AppState get state => widget.state;

  Future<void> _pick(ImageSource source) async {
    final file = await _picker.pickImage(source: source);
    if (file == null) return;
    setState(() => _imagePath = file.path);
  }

  void _analyse() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => InspiredAnalysisScreen(
          state: state,
          draft: InspirationDraft(
            imagePath: _imagePath,
            categories: Set<GarmentCategory>.of(_categories),
            colors: Set<String>.of(_colors),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Inspired By'),
        actions: [
          IconButton(
            tooltip: 'Saved inspirations',
            icon: const Icon(Icons.bookmark_border),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const SavedInspirationsScreen(),
              ),
            ),
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: state,
        builder: (context, _) {
          final theme = Theme.of(context);
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            children: [
              const SectionHeader(
                title: '1 · Add a reference photo',
                subtitle: 'A look you want to recreate',
              ),
              const SizedBox(height: 8),
              if (_imagePath != null)
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.file(
                    File(_imagePath!),
                    height: 220,
                    width: double.infinity,
                    fit: BoxFit.cover,
                  ),
                )
              else
                Container(
                  height: 160,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Center(
                    child: Icon(Icons.image_outlined, size: 40),
                  ),
                ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [
                  OutlinedButton.icon(
                    onPressed: () => _pick(ImageSource.gallery),
                    icon: const Icon(Icons.photo_library_outlined),
                    label: const Text('Gallery'),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => _pick(ImageSource.camera),
                    icon: const Icon(Icons.photo_camera_outlined),
                    label: const Text('Camera'),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                AppConfig.isAiClassifierConfigured
                    ? 'A recognition endpoint is configured; this build '
                        'still matches by the categories and colours '
                        'you select below — no visual AI matching is '
                        'performed.'
                    : 'Matching is by category and colour from your '
                        'wardrobe — not visual AI in this build.',
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(height: 20),
              const SectionHeader(
                title: '2 · What do you like about it?',
                subtitle: 'Pick the pieces and colours you see',
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final category in GarmentCategory.values)
                    FilterChip(
                      label: Text(categoryLabel(category)),
                      selected: _categories.contains(category),
                      onSelected: (selected) => setState(() {
                        if (selected) {
                          _categories.add(category);
                        } else {
                          _categories.remove(category);
                        }
                      }),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final color in _palette)
                    FilterChip(
                      label: Text(color),
                      selected: _colors.contains(color),
                      onSelected: (selected) => setState(() {
                        if (selected) {
                          _colors.add(color);
                        } else {
                          _colors.remove(color);
                        }
                      }),
                    ),
                ],
              ),
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: _analyse,
                icon: const Icon(Icons.auto_fix_high_outlined),
                label: const Text('Analyse & build from my wardrobe'),
              ),
            ],
          );
        },
      ),
    );
  }
}

// =============================================================================
// 97 — Analysis
// =============================================================================

/// Brief analysis state, then routes to the comparison screen with
/// the ranked builds and the missing pieces computed.
class InspiredAnalysisScreen extends StatefulWidget {
  const InspiredAnalysisScreen({
    super.key,
    required this.state,
    required this.draft,
  });

  final AppState state;
  final InspirationDraft draft;

  @override
  State<InspiredAnalysisScreen> createState() =>
      _InspiredAnalysisScreenState();
}

class _InspiredAnalysisScreenState extends State<InspiredAnalysisScreen> {
  @override
  void initState() {
    super.initState();
    _run();
  }

  Future<void> _run() async {
    await Future<void>.delayed(const Duration(milliseconds: 800));
    if (!mounted) return;
    final all = widget.state.suggestions(limit: 8);
    final ranked = List<OutfitSuggestion>.of(all)
      ..sort((a, b) =>
          _score(widget.draft, b).compareTo(_score(widget.draft, a)));
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => InspiredComparisonScreen(
          state: widget.state,
          draft: widget.draft,
          results: ranked.take(3).toList(),
          missing: _missingCategories(widget.state, widget.draft),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const CircularProgressIndicator(),
                const SizedBox(height: 24),
                Text(
                  'Comparing the look to your wardrobe',
                  style: theme.textTheme.headlineSmall,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                const Text(
                  'Matching your picked categories and colours '
                  'against the clothes you own.',
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// =============================================================================
// 98 — Original vs Your Version  ·  99 — Missing Items
// =============================================================================

class InspiredComparisonScreen extends StatelessWidget {
  const InspiredComparisonScreen({
    super.key,
    required this.state,
    required this.draft,
    required this.results,
    required this.missing,
  });

  final AppState state;
  final InspirationDraft draft;
  final List<OutfitSuggestion> results;
  final List<GarmentCategory> missing;

  Future<void> _save(BuildContext context, OutfitSuggestion suggestion) async {
    final outfit = outfitFromSuggestion(suggestion);
    await state.saveOutfit(outfit);
    await state.setOutfitFlags(outfit.id, saved: true);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Outfit saved')),
    );
  }

  Future<void> _openInStudio(
    BuildContext context,
    OutfitSuggestion suggestion,
  ) async {
    final outfit = outfitFromSuggestion(suggestion);
    await state.saveOutfit(outfit);
    if (!context.mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => OutfitStudioScreen(state: state, outfit: outfit),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Original vs yours')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          const SectionHeader(title: 'The original look'),
          if (draft.imagePath != null)
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.file(
                File(draft.imagePath!),
                height: 200,
                width: double.infinity,
                fit: BoxFit.cover,
              ),
            ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final category in draft.categories)
                Chip(label: Text(categoryLabel(category))),
              for (final color in draft.colors) Chip(label: Text(color)),
            ],
          ),
          const SectionHeader(
            title: 'Your version',
            subtitle: 'Built only from garments you own',
          ),
          if (results.isEmpty)
            const Text(
              'No complete outfit could be built yet — a top, a '
              'bottom and footwear are needed.',
            ),
          for (final suggestion in results)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final garment in suggestion.garments)
                      GarmentTile(garment: garment, onTap: () {}),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
                      child: Text(suggestion.rationale),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(8, 4, 8, 8),
                      child: Wrap(
                        spacing: 8,
                        alignment: WrapAlignment.end,
                        children: [
                          OutlinedButton(
                            onPressed: () =>
                                _openInStudio(context, suggestion),
                            child: const Text('Open in Studio'),
                          ),
                          FilledButton(
                            onPressed: () => _save(context, suggestion),
                            child: const Text('Save outfit'),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => MissingItemsScreen(
                  state: state,
                  draft: draft,
                  missing: missing,
                ),
              ),
            ),
            icon: const Icon(Icons.shopping_bag_outlined),
            label: Text(
              missing.isEmpty
                  ? 'Missing pieces — none'
                  : 'Missing pieces (${missing.length})',
            ),
          ),
          Text(
            'Comparison is by your picked categories and colours — '
            'not a visual match.',
            style: theme.textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

/// What the look needs that the wardrobe does not have (99), with
/// the option to save the inspiration for later (100).
class MissingItemsScreen extends StatelessWidget {
  const MissingItemsScreen({
    super.key,
    required this.state,
    required this.draft,
    required this.missing,
  });

  final AppState state;
  final InspirationDraft draft;
  final List<GarmentCategory> missing;

  Future<void> _saveInspiration(BuildContext context) async {
    final prefs = await SharedPreferences.getInstance();
    final existing =
        prefs.getStringList('inspirations_v1') ?? <String>[];
    existing.add(
      jsonEncode(<String, Object?>{
        'imagePath': draft.imagePath,
        'categories': draft.categories.map((c) => c.name).toList(),
        'colors': draft.colors.toList(),
        'missing': missing.map((c) => c.name).toList(),
        'createdAt': DateTime.now().toIso8601String(),
      }),
    );
    await prefs.setStringList('inspirations_v1', existing);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Inspiration saved')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Missing items')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          if (missing.isEmpty)
            const EmptyState(
              icon: Icons.check_circle_outline,
              title: 'You own it all',
              message: 'Every category in this look already exists '
                  'in your wardrobe.',
            )
          else ...[
            const SectionHeader(
              title: 'You don\u2019t own these yet',
              subtitle: 'A honest shopping shortlist from the look',
            ),
            for (final category in missing)
              ListTile(
                leading: const Icon(Icons.shopping_bag_outlined),
                title: Text(categoryLabel(category)),
                subtitle: const Text('Not in your wardrobe'),
              ),
          ],
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: () => _saveInspiration(context),
            icon: const Icon(Icons.bookmark_border),
            label: const Text('Save this inspiration'),
          ),
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const SavedInspirationsScreen(),
              ),
            ),
            child: const Text('View saved inspirations'),
          ),
        ],
      ),
    );
  }
}

// =============================================================================
// 100 — Saved Inspirations
// =============================================================================

class SavedInspirationsScreen extends StatefulWidget {
  const SavedInspirationsScreen({super.key});

  @override
  State<SavedInspirationsScreen> createState() =>
      _SavedInspirationsScreenState();
}

class _SavedInspirationsScreenState extends State<SavedInspirationsScreen> {
  List<Map<String, Object?>> _items = <Map<String, Object?>>[];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList('inspirations_v1') ?? <String>[];
    if (!mounted) return;
    setState(() {
      _items = raw
          .map((e) =>
              (jsonDecode(e) as Map<dynamic, dynamic>).cast<String, Object?>())
          .toList()
          .reversed
          .toList();
    });
  }

  Future<void> _delete(int index) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList('inspirations_v1') ?? <String>[];
    // _items is reversed relative to storage.
    raw.removeAt(raw.length - 1 - index);
    await prefs.setStringList('inspirations_v1', raw);
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Saved inspirations')),
      body: _items.isEmpty
          ? const EmptyState(
              icon: Icons.bookmark_border,
              title: 'No saved inspirations',
              message: 'Save a look from Inspired By and it will '
                  'be kept here, with its missing pieces.',
            )
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              itemCount: _items.length,
              itemBuilder: (context, index) {
                final item = _items[index];
                final categories =
                    (item['categories'] as List<dynamic>? ?? <dynamic>[])
                        .join(', ');
                final missing =
                    (item['missing'] as List<dynamic>? ?? <dynamic>[]);
                final imagePath = item['imagePath'] as String?;
                return Card(
                  child: ListTile(
                    leading: imagePath == null
                        ? const Icon(Icons.image_outlined)
                        : ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: Image.file(
                              File(imagePath),
                              width: 48,
                              height: 48,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) =>
                                  const Icon(Icons.image_outlined),
                            ),
                          ),
                    title: Text(
                      categories.isEmpty ? 'Inspiration' : categories,
                    ),
                    subtitle: Text(
                      missing.isEmpty
                          ? 'You own everything in this look'
                          : 'Missing: ${missing.join(', ')}',
                    ),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () => _delete(index),
                    ),
                  ),
                );
              },
            ),
    );
  }
}
