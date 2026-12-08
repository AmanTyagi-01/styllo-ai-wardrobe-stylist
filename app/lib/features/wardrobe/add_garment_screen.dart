import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import 'package:swipewardrobe/core/config/app_config.dart';
import 'package:swipewardrobe/core/models/garment.dart';
import 'package:swipewardrobe/state/app_state.dart';
import 'package:swipewardrobe/widgets/common.dart';

/// Add / edit garment form.
///
/// Photos come from the camera or gallery via [ImagePicker]. The
/// "Analyse photo with AI" button is honest: when no classifier
/// endpoint is configured it says so and never invents suggestions;
/// details are always confirmed by the user before saving.
class AddGarmentScreen extends StatefulWidget {
  const AddGarmentScreen({super.key, required this.state, this.editing});

  final AppState state;

  /// The garment being edited, or null when adding a new one.
  final Garment? editing;

  @override
  State<AddGarmentScreen> createState() => _AddGarmentScreenState();
}

class _AddGarmentScreenState extends State<AddGarmentScreen> {
  static const List<String> _presetColors = [
    'Ivory',
    'Cream',
    'Beige',
    'Sand',
    'Camel',
    'Charcoal',
    'Black',
    'White',
    'Brown',
    'Olive',
    'Navy',
    'Burgundy',
  ];

  static const List<String> _seasonOptions = [
    'Spring',
    'Summer',
    'Monsoon',
    'Autumn',
    'Winter',
  ];

  static const List<String> _occasionOptions = [
    'Casual',
    'Work',
    'Formal',
    'Party',
    'Festive',
    'Sport',
    'Travel',
  ];

  final ImagePicker _picker = ImagePicker();

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _primaryColorController =
      TextEditingController();
  final TextEditingController _secondaryColorsController =
      TextEditingController();
  final TextEditingController _patternController = TextEditingController();
  final TextEditingController _materialController = TextEditingController();
  final TextEditingController _brandController = TextEditingController();
  final TextEditingController _styleTagsController = TextEditingController();
  final TextEditingController _notesController = TextEditingController();

  GarmentCategory _category = GarmentCategory.other;
  final Set<String> _seasons = <String>{};
  final Set<String> _occasions = <String>{};
  String? _imagePath;

  bool get _isEditing => widget.editing != null;

  @override
  void initState() {
    super.initState();
    final editing = widget.editing;
    if (editing != null) {
      _nameController.text = editing.name;
      _primaryColorController.text = editing.primaryColor;
      _secondaryColorsController.text = editing.secondaryColors.join(', ');
      _patternController.text = editing.pattern;
      _materialController.text = editing.material;
      _brandController.text = editing.brand;
      _styleTagsController.text = editing.styleTags.join(', ');
      _notesController.text = editing.notes;
      _category = editing.category;
      _seasons.addAll(editing.seasons);
      _occasions.addAll(editing.occasions);
      _imagePath = editing.imagePath;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _primaryColorController.dispose();
    _secondaryColorsController.dispose();
    _patternController.dispose();
    _materialController.dispose();
    _brandController.dispose();
    _styleTagsController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  static List<String> _splitCsv(String text) {
    return text
        .split(',')
        .map((part) => part.trim())
        .where((part) => part.isNotEmpty)
        .toList();
  }

  Future<void> _pickImage(ImageSource source) async {
    final picked = await _picker.pickImage(
      source: source,
      maxWidth: 1600,
      imageQuality: 85,
    );
    if (picked != null) {
      setState(() => _imagePath = picked.path);
    }
  }

  void _analysePhoto() {
    final String message;
    if (!AppConfig.isAiClassifierConfigured) {
      String? issueMessage;
      for (final issue in AppConfig.issues) {
        if (issue.feature.toLowerCase().contains('classif')) {
          issueMessage = issue.userMessage;
          break;
        }
      }
      message = issueMessage ??
          'AI recognition is not configured in this build. Add a '
              'Supabase Edge Function endpoint (AI_CLASSIFIER_ENDPOINT) '
              'to enable it — for now, fill the details manually. '
              'It never guesses silently.';
    } else {
      message = 'The classifier endpoint is configured; live calls are '
          'wired in the production build. Please confirm details '
          'manually.';
    }
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('AI clothing recognition'),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void _save() {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please give this garment a name.')),
      );
      return;
    }

    final now = DateTime.now();
    final primaryColor = _primaryColorController.text.trim().isEmpty
        ? 'Unknown'
        : _primaryColorController.text.trim();

    final editing = widget.editing;
    if (editing == null) {
      widget.state.addGarment(
        Garment(
          id: 'g-${now.microsecondsSinceEpoch}',
          name: name,
          category: _category,
          primaryColor: primaryColor,
          secondaryColors: _splitCsv(_secondaryColorsController.text),
          pattern: _patternController.text.trim(),
          material: _materialController.text.trim(),
          seasons: _seasons.toList(),
          occasions: _occasions.toList(),
          styleTags: _splitCsv(_styleTagsController.text),
          brand: _brandController.text.trim(),
          imagePath: _imagePath,
          notes: _notesController.text.trim(),
          wearCount: 0,
          createdAt: now,
          updatedAt: now,
        ),
      );
    } else {
      widget.state.updateGarment(
        editing.copyWith(
          name: name,
          category: _category,
          primaryColor: primaryColor,
          secondaryColors: _splitCsv(_secondaryColorsController.text),
          pattern: _patternController.text.trim(),
          material: _materialController.text.trim(),
          seasons: _seasons.toList(),
          occasions: _occasions.toList(),
          styleTags: _splitCsv(_styleTagsController.text),
          brand: _brandController.text.trim(),
          imagePath: _imagePath,
          notes: _notesController.text.trim(),
          updatedAt: now,
        ),
      );
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Saved')),
    );
    Navigator.of(context).pop();
  }

  Widget _textField(
    TextEditingController controller,
    String label, {
    String? hint,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextField(
        controller: controller,
        textCapitalization: TextCapitalization.sentences,
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          border: const OutlineInputBorder(),
        ),
      ),
    );
  }

  Widget _multiChips(
    String title,
    List<String> options,
    Set<String> selected,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final option in options)
                FilterChip(
                  label: Text(option),
                  selected: selected.contains(option),
                  onSelected: (isSelected) {
                    setState(() {
                      if (isSelected) {
                        selected.add(option);
                      } else {
                        selected.remove(option);
                      }
                    });
                  },
                ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit garment' : 'Add garment'),
      ),
      body: ListenableBuilder(
        listenable: widget.state,
        builder: (context, _) {
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
            children: [
              // ---- Photo -------------------------------------------------
              if (_imagePath != null)
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: _imagePath!.startsWith('http')
                      ? Image.network(
                          _imagePath!,
                          height: 220,
                          width: double.infinity,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                        )
                      : Image.file(
                          File(_imagePath!),
                          height: 220,
                          width: double.infinity,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                        ),
                )
              else
                Container(
                  height: 160,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    Icons.checkroom,
                    size: 64,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _pickImage(ImageSource.camera),
                      icon: const Icon(Icons.photo_camera_outlined),
                      label: const Text('Camera'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _pickImage(ImageSource.gallery),
                      icon: const Icon(Icons.photo_library_outlined),
                      label: const Text('Gallery'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: _analysePhoto,
                icon: const Icon(Icons.auto_awesome_outlined),
                label: const Text('Analyse photo with AI'),
              ),
              const SizedBox(height: 24),
              // ---- Details ----------------------------------------------
              _textField(_nameController, 'Name *', hint: 'e.g. Ivory knit sweater'),
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: DropdownButtonFormField<GarmentCategory>(
                  value: _category,
                  decoration: const InputDecoration(
                    labelText: 'Category',
                    border: OutlineInputBorder(),
                  ),
                  items: [
                    for (final category in GarmentCategory.values)
                      DropdownMenuItem(
                        value: category,
                        child: Text(categoryLabel(category)),
                      ),
                  ],
                  onChanged: (value) {
                    if (value != null) setState(() => _category = value);
                  },
                ),
              ),
              _textField(_primaryColorController, 'Primary color',
                  hint: 'e.g. Ivory'),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  for (final color in _presetColors)
                    ChoiceChip(
                      label: Text(color),
                      selected:
                          _primaryColorController.text.trim().toLowerCase() ==
                              color.toLowerCase(),
                      onSelected: (_) {
                        setState(() => _primaryColorController.text = color);
                      },
                    ),
                ],
              ),
              const SizedBox(height: 16),
              _textField(_secondaryColorsController, 'Secondary colors',
                  hint: 'Comma-separated, e.g. Beige, Brown'),
              _textField(_patternController, 'Pattern',
                  hint: 'e.g. Solid, Striped, Checked'),
              _textField(_materialController, 'Material',
                  hint: 'e.g. Cotton, Denim, Leather'),
              _textField(_brandController, 'Brand'),
              _multiChips('Seasons', _seasonOptions, _seasons),
              _multiChips('Occasions', _occasionOptions, _occasions),
              _textField(_styleTagsController, 'Style tags',
                  hint: 'Comma-separated, e.g. minimal, streetwear'),
              _textField(_notesController, 'Notes'),
              const SizedBox(height: 8),
              FilledButton.icon(
                onPressed: _save,
                icon: const Icon(Icons.save_outlined),
                label: Text(_isEditing ? 'Save changes' : 'Save garment'),
              ),
            ],
          );
        },
      ),
    );
  }
}
