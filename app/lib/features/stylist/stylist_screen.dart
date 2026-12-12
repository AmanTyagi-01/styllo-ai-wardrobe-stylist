import 'package:flutter/material.dart';

import 'package:swipewardrobe/core/config/app_config.dart';
import 'package:swipewardrobe/core/logic/color_compatibility.dart';
import 'package:swipewardrobe/core/logic/recommendation_engine.dart';
import 'package:swipewardrobe/state/app_state.dart';

/// One chat bubble. Assistant messages may carry a suggested outfit
/// the user can save.
class _Msg {
  const _Msg(this.text, {this.isUser = false, this.suggestion});

  final String text;
  final bool isUser;
  final OutfitSuggestion? suggestion;
}

/// Stylist chat.
///
/// In this build the stylist is an on-device, rule-based assistant:
/// it builds real outfits from the user's wardrobe with the same
/// recommendation engine as Discover, checks colour pairings with
/// the colour rules, and reports real wear counts. It is labelled
/// honestly and never presented as cloud AI.
class StylistScreen extends StatefulWidget {
  const StylistScreen({super.key, required this.state, this.initialPrompt});

  final AppState state;

  /// When set (from the Stylist Home prompt chips, Stitch 91), this
  /// message is sent automatically once the chat opens.
  final String? initialPrompt;

  @override
  State<StylistScreen> createState() => _StylistScreenState();
}

class _StylistScreenState extends State<StylistScreen> {
  static const List<String> _prompts = <String>[
    'What should I wear today?',
    'Build me a work outfit',
    'Build me a party outfit',
    'What goes with beige?',
    'Show my most worn pieces',
  ];

  static const List<String> _knownColors = <String>[
    'black', 'white', 'ivory', 'cream', 'beige', 'brown', 'navy',
    'blue', 'grey', 'gray', 'red', 'pink', 'green', 'olive', 'khaki',
    'camel', 'tan', 'gold', 'silver', 'purple', 'lavender', 'maroon',
    'burgundy', 'teal', 'orange', 'yellow', 'mustard', 'rust',
    'peach', 'mint', 'blush', 'charcoal', 'sand', 'taupe', 'stone',
    'emerald', 'wine', 'plum', 'coral', 'turquoise', 'violet',
    'indigo', 'chocolate', 'coffee', 'ruby', 'lilac', 'rose',
  ];

  final TextEditingController _controller = TextEditingController();
  final List<_Msg> _messages = <_Msg>[
    const _Msg(
      'Hi! I style outfits from your own wardrobe. Ask me for an '
      'outfit by occasion, what pairs with a colour, or your most '
      'worn pieces.',
    ),
  ];

  AppState get state => widget.state;

  @override
  void initState() {
    super.initState();
    final prompt = widget.initialPrompt;
    if (prompt != null && prompt.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _send(prompt);
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _send(String raw) {
    final text = raw.trim();
    if (text.isEmpty) return;
    _controller.clear();
    setState(() {
      _messages.add(_Msg(text, isUser: true));
      _messages.add(_replyFor(text));
    });
  }

  _Msg _replyFor(String raw) {
    final text = raw.toLowerCase();

    // Occasion outfit requests.
    final occasion = _occasionIn(text);
    if (occasion != null) {
      return _outfitReply(occasion);
    }

    // Colour pairing questions.
    if (text.contains('goes with') ||
        text.contains('pair') ||
        text.contains('match')) {
      final color = _colorIn(text);
      if (color != null) return _colorReply(color);
    }
    if (text.contains('with')) {
      final color = _colorIn(text);
      if (color != null) return _colorReply(color);
    }

    // Most worn pieces.
    if (text.contains('most worn') || text.contains('worn most')) {
      final worn = state.activeGarments.toList()
        ..sort((a, b) => b.wearCount.compareTo(a.wearCount));
      final top = worn.where((g) => g.wearCount > 0).take(3).toList();
      if (top.isEmpty) {
        return const _Msg('Nothing has been worn yet — mark an outfit '
            'as worn and I can rank your most reached-for pieces.');
      }
      final lines = top
          .map((g) => '• ${g.name} — worn ${g.wearCount} '
              '${g.wearCount == 1 ? 'time' : 'times'}')
          .join('\n');
      return _Msg('Your most worn pieces:\n$lines');
    }

    // "Today" / generic outfit asks.
    if (text.contains('today') ||
        text.contains('outfit') ||
        text.contains('wear')) {
      return _outfitReply(null);
    }

    return const _Msg(
      'I can build outfits by occasion (try "work outfit"), check '
      'what pairs with a colour ("what goes with navy?"), or show '
      'your most worn pieces.',
    );
  }

  String? _occasionIn(String text) {
    if (text.contains('formal')) return 'Formal';
    if (text.contains('work') || text.contains('office')) return 'Work';
    if (text.contains('party')) return 'Party';
    if (text.contains('festive') || text.contains('wedding')) {
      return 'Festive';
    }
    if (text.contains('travel')) return 'Travel';
    if (text.contains('casual')) return 'Casual';
    return null;
  }

  String? _colorIn(String text) {
    for (final color in _knownColors) {
      if (RegExp('\\b$color\\b').hasMatch(text)) return color;
    }
    return null;
  }

  _Msg _outfitReply(String? occasion) {
    final results = state.suggestions(occasion: occasion, limit: 1);
    if (results.isEmpty) {
      return _Msg(
        'I could not build a complete outfit'
        '${occasion == null ? '' : ' for $occasion'} from your '
        'wardrobe yet — a top, a bottom and footwear are needed. '
        'Add a few more pieces and ask again.',
      );
    }
    final suggestion = results.first;
    final names = suggestion.garments.map((g) => g.name).join(', ');
    return _Msg(
      'Here is ${occasion == null ? 'an outfit' : 'a $occasion outfit'} '
      'from your wardrobe: $names.\n\n${suggestion.rationale}',
      suggestion: suggestion,
    );
  }

  _Msg _colorReply(String color) {
    final matches = <String>[];
    for (final garment in state.activeGarments) {
      final result = areColorsCompatible(color, garment.primaryColor);
      if (result.compatible) {
        matches.add('• ${garment.name} (${garment.primaryColor}) — '
            '${result.reason}');
      }
      if (matches.length >= 4) break;
    }
    if (matches.isEmpty) {
      return _Msg('Nothing in your wardrobe pairs with $color under '
          'the colour rules — it may clash with the pieces you own.');
    }
    return _Msg('From your wardrobe, these pair with $color:\n'
        '${matches.join('\n')}');
  }

  Future<void> _saveSuggestion(OutfitSuggestion suggestion) async {
    await state.saveOutfit(outfitFromSuggestion(suggestion));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Outfit saved')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Stylist')),
      body: ListenableBuilder(
        listenable: state,
        builder: (context, _) {
          final theme = Theme.of(context);
          return Column(
            children: [
              Container(
                width: double.infinity,
                color: theme.colorScheme.surfaceContainerHighest,
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
                child: Text(
                  AppConfig.isAiStylistConfigured
                      ? 'Cloud AI stylist endpoint is configured; this '
                          'build answers with the on-device stylist so '
                          'nothing is faked.'
                      : 'On-device stylist — answers from your actual '
                          'wardrobe using styling rules. Connect an AI '
                          'endpoint (see Profile → Setup status) for the '
                          'full AI stylist.',
                  style: theme.textTheme.bodySmall,
                ),
              ),
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                  itemCount: _messages.length,
                  itemBuilder: (context, index) =>
                      _bubble(_messages[index]),
                ),
              ),
              SizedBox(
                height: 44,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
                  children: [
                    for (final prompt in _prompts)
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ActionChip(
                          label: Text(prompt),
                          onPressed: () => _send(prompt),
                        ),
                      ),
                  ],
                ),
              ),
              SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 8, 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _controller,
                          decoration: const InputDecoration(
                            hintText: 'Ask your stylist…',
                            border: OutlineInputBorder(),
                          ),
                          onSubmitted: _send,
                        ),
                      ),
                      IconButton.filled(
                        tooltip: 'Send',
                        onPressed: () => _send(_controller.text),
                        icon: const Icon(Icons.send),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _bubble(_Msg message) {
    final theme = Theme.of(context);
    final alignment =
        message.isUser ? Alignment.centerRight : Alignment.centerLeft;
    final color = message.isUser
        ? theme.colorScheme.primaryContainer
        : theme.colorScheme.surfaceContainerHighest;

    return Align(
      alignment: alignment,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 320),
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(message.text, style: theme.textTheme.bodyMedium),
            if (message.suggestion != null)
              TextButton(
                onPressed: () => _saveSuggestion(message.suggestion!),
                child: const Text('Save this outfit'),
              ),
          ],
        ),
      ),
    );
  }
}
