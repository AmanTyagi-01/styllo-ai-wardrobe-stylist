/// AI Stylist screens (Stitch 89–95):
/// Stylist Home (89) with Suggested Prompts (91), Chat (90, the
/// StylistScreen), Outfit Response (92, inside the chat),
/// Compare Outfits (93), Saved Conversation (94), Upload Photo (95).
///
/// The stylist is the honest on-device, rule-based stylist: it
/// answers from the user's real wardrobe and says so. Cloud AI
/// activates only when an endpoint is configured.
library;

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import 'package:swipewardrobe/core/config/app_config.dart';
import 'package:swipewardrobe/core/logic/color_compatibility.dart';
import 'package:swipewardrobe/core/models/outfit.dart';
import 'package:swipewardrobe/state/app_state.dart';
import 'package:swipewardrobe/widgets/common.dart';

import '../inspiration/inspired_by_screen.dart';
import '../outfit_studio/studio_screens.dart';
import 'stylist_screen.dart';

// =============================================================================
// 89 + 91 — Stylist Home & Suggested Prompts
// =============================================================================

class StylistHomeScreen extends StatelessWidget {
  const StylistHomeScreen({super.key, required this.state});

  final AppState state;

  static const List<String> _prompts = <String>[
    'What should I wear today?',
    'Build me a work outfit',
    'Build me a party outfit',
    'What goes with beige?',
    'Show my most worn pieces',
  ];

  void _openChat(BuildContext context, [String? prompt]) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => StylistScreen(state: state, initialPrompt: prompt),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('AI Stylist')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          const Icon(Icons.auto_awesome_outlined, size: 48),
          const SizedBox(height: 12),
          Text(
            'Your stylist',
            style: theme.textTheme.headlineSmall,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            AppConfig.isAiStylistConfigured
                ? 'A cloud AI endpoint is configured for this '
                    'build; this screen still routes to the '
                    'on-device stylist, which answers only from '
                    'your wardrobe.'
                : 'This stylist runs on-device with wardrobe '
                    'rules — it answers only from the clothes you '
                    'own and never invents pieces. Cloud AI '
                    'activates when an endpoint is configured.',
            textAlign: TextAlign.center,
          ),
          const SectionHeader(
            title: 'Suggested prompts',
            subtitle: 'Tap one to start the chat',
          ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final prompt in _prompts)
                ActionChip(
                  label: Text(prompt),
                  onPressed: () => _openChat(context, prompt),
                ),
            ],
          ),
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: () => _openChat(context),
            icon: const Icon(Icons.chat_bubble_outline),
            label: const Text('Open stylist chat'),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => CompareOutfitsScreen(state: state),
              ),
            ),
            icon: const Icon(Icons.compare_arrows),
            label: const Text('Compare two outfits'),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => StylistUploadScreen(state: state),
              ),
            ),
            icon: const Icon(Icons.photo_camera_outlined),
            label: const Text('Style from a photo'),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => StylistSavedScreen(state: state),
              ),
            ),
            icon: const Icon(Icons.bookmark_border),
            label: const Text('Saved from the stylist'),
          ),
        ],
      ),
    );
  }
}

// =============================================================================
// 93 — Compare Outfits
// =============================================================================

class CompareOutfitsScreen extends StatefulWidget {
  const CompareOutfitsScreen({super.key, required this.state});

  final AppState state;

  @override
  State<CompareOutfitsScreen> createState() => _CompareOutfitsScreenState();
}

class _CompareOutfitsScreenState extends State<CompareOutfitsScreen> {
  String? _aId;
  String? _bId;

  AppState get state => widget.state;

  List<Outfit> get _pool => state.outfits
      .where((o) => o.isSaved || o.isLiked || o.isWorn)
      .toList();

  Outfit? _byId(String? id) {
    for (final outfit in state.outfits) {
      if (outfit.id == id) return outfit;
    }
    return null;
  }

  Set<String> _colorsOf(Outfit outfit) {
    final colors = <String>{};
    for (final id in outfit.garmentIds) {
      final garment = state.garmentById(id);
      if (garment != null) colors.add(garment.primaryColor);
    }
    return colors;
  }

  Widget _picker(String label, String? value, ValueChanged<String?> onChanged) {
    return DropdownButtonFormField<String>(
      value: value,
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
      ),
      items: [
        for (final outfit in _pool)
          DropdownMenuItem<String>(
            value: outfit.id,
            child: Text(
              outfit.title,
              overflow: TextOverflow.ellipsis,
            ),
          ),
      ],
      onChanged: onChanged,
    );
  }

  Widget _column(Outfit outfit) {
    final garments = orderedGarments(state, outfit);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          outfit.title,
          style: Theme.of(context).textTheme.titleMedium,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 8),
        for (final garment in garments)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Chip(
              avatar: Icon(categoryIcon(garment.category), size: 16),
              label: Text(
                '${garment.name} (${garment.primaryColor})',
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
        if (outfit.rationale.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(outfit.rationale,
              style: Theme.of(context).textTheme.bodySmall),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Compare outfits')),
      body: ListenableBuilder(
        listenable: state,
        builder: (context, _) {
          if (_pool.length < 2) {
            return const EmptyState(
              icon: Icons.compare_arrows,
              title: 'Not enough outfits yet',
              message: 'Save or like at least two outfits and you '
                  'can compare them here.',
            );
          }
          final a = _byId(_aId);
          final b = _byId(_bId);
          final shared = (a != null && b != null)
              ? _colorsOf(a).intersection(_colorsOf(b))
              : <String>{};
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            children: [
              _picker('Outfit A', _aId,
                  (value) => setState(() => _aId = value)),
              const SizedBox(height: 12),
              _picker('Outfit B', _bId,
                  (value) => setState(() => _bId = value)),
              const SizedBox(height: 20),
              if (a != null && b != null) ...[
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: _column(a)),
                    const SizedBox(width: 16),
                    Expanded(child: _column(b)),
                  ],
                ),
                const SectionHeader(title: 'How they relate'),
                Text(
                  shared.isEmpty
                      ? 'No shared colours between the two outfits.'
                      : 'Shared colours: ${shared.join(', ')}.',
                ),
                const SizedBox(height: 6),
                Text(
                  _colorsOf(a).isNotEmpty && _colorsOf(b).isNotEmpty
                      ? 'Colour check (first pieces): '
                          '${_colorsOf(a).first} with ${_colorsOf(b).first} — '
                          '${areColorsCompatible(_colorsOf(a).first, _colorsOf(b).first).reason}'
                      : '',
                ),
              ] else
                const Text('Pick two outfits to compare them.'),
            ],
          );
        },
      ),
    );
  }
}

// =============================================================================
// 94 — Saved Conversation (saved stylist results)
// =============================================================================

/// Chat transcripts are not stored; what the stylist produced and
/// the user kept — saved outfits — is. This screen is honest about
/// that distinction.
class StylistSavedScreen extends StatelessWidget {
  const StylistSavedScreen({super.key, required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Saved from the stylist')),
      body: ListenableBuilder(
        listenable: state,
        builder: (context, _) {
          final saved = state.savedOutfits;
          if (saved.isEmpty) {
            return const EmptyState(
              icon: Icons.bookmark_border,
              title: 'Nothing saved yet',
              message: 'Chat conversations themselves are not '
                  'stored. Outfits you save from the stylist or '
                  'Create appear here and in Saved Outfits.',
            );
          }
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            children: [
              const Padding(
                padding: EdgeInsets.only(bottom: 8),
                child: Text(
                  'Chat history is not stored — these are the '
                  'outfits you kept.',
                ),
              ),
              for (final outfit in saved)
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
          );
        },
      ),
    );
  }
}

// =============================================================================
// 95 — Stylist — Upload Photo
// =============================================================================

/// Upload a photo to style from. Honest routing: without a vision
/// endpoint the stylist cannot see the photo, so the photo is handed
/// to the Inspired By flow, where matching is done by the categories
/// and colours the user picks.
class StylistUploadScreen extends StatefulWidget {
  const StylistUploadScreen({super.key, required this.state});

  final AppState state;

  @override
  State<StylistUploadScreen> createState() => _StylistUploadScreenState();
}

class _StylistUploadScreenState extends State<StylistUploadScreen> {
  final ImagePicker _picker = ImagePicker();
  String? _imagePath;

  Future<void> _pick(ImageSource source) async {
    final file = await _picker.pickImage(source: source);
    if (file != null) setState(() => _imagePath = file.path);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Style from a photo')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          if (_imagePath != null)
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.file(
                File(_imagePath!),
                height: 240,
                width: double.infinity,
                fit: BoxFit.cover,
              ),
            )
          else
            Container(
              height: 180,
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Center(
                child: Icon(Icons.image_outlined, size: 44),
              ),
            ),
          const SizedBox(height: 12),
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
          const SizedBox(height: 16),
          const Text(
            'The stylist cannot actually see photos in this build — '
            'visual AI needs a configured endpoint, and nothing is '
            'faked. The photo flow continues in Inspired By, where '
            'you mark the pieces and colours and the engine builds '
            'the look from your wardrobe.',
          ),
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => InspiredByScreen(state: widget.state),
              ),
            ),
            icon: const Icon(Icons.auto_awesome_outlined),
            label: const Text('Continue in Inspired By'),
          ),
        ],
      ),
    );
  }
}
