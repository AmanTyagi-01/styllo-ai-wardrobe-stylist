import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:swipewardrobe/core/models/outfit.dart';
import 'package:swipewardrobe/state/app_state.dart';
import 'package:swipewardrobe/widgets/common.dart';

/// Outfit planner: assign outfits to the next 14 days.
///
/// Plans are a small local convenience, stored by this screen in
/// SharedPreferences as a JSON map of `yyyy-MM-dd` → outfit id. The
/// outfits themselves live in [AppState] as usual.
class PlannerScreen extends StatefulWidget {
  const PlannerScreen({super.key, required this.state});

  final AppState state;

  @override
  State<PlannerScreen> createState() => _PlannerScreenState();
}

class _PlannerScreenState extends State<PlannerScreen> {
  static const String _prefsKey = 'planner_entries_v1';
  static const List<String> _weekdays = <String>[
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];
  static const List<String> _months = <String>[
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  /// date key (`yyyy-MM-dd`) → outfit id.
  Map<String, String> _entries = <String, String>{};

  AppState get state => widget.state;

  @override
  void initState() {
    super.initState();
    _load();
  }

  String _keyFor(DateTime date) {
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '${date.year}-$month-$day';
  }

  String _labelFor(DateTime date) {
    final weekday = _weekdays[date.weekday - 1];
    final month = _months[date.month - 1];
    return '$weekday, ${date.day} $month';
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_prefsKey);
    if (raw == null || raw.isEmpty) return;
    try {
      final decoded = jsonDecode(raw) as Map<dynamic, dynamic>;
      if (!mounted) return;
      setState(() {
        _entries = decoded.map(
          (key, value) => MapEntry(key.toString(), value.toString()),
        );
      });
    } on FormatException {
      // Corrupt local plan data: start fresh rather than crash.
    }
  }

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefsKey, jsonEncode(_entries));
  }

  Outfit? _outfitById(String? id) {
    if (id == null) return null;
    for (final outfit in state.outfits) {
      if (outfit.id == id) return outfit;
    }
    return null;
  }

  Future<void> _assign(DateTime date) async {
    final key = _keyFor(date);
    final choices = <Outfit>[];
    final seen = <String>{};
    for (final outfit in [...state.savedOutfits, ...state.outfits]) {
      if (seen.add(outfit.id)) choices.add(outfit);
    }

    final picked = await showModalBottomSheet<String>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            SectionHeader(
              title: 'Plan for ${_labelFor(date)}',
              subtitle: 'Pick an outfit from your collection',
            ),
            if (_entries.containsKey(key))
              ListTile(
                leading: const Icon(Icons.clear),
                title: const Text('Clear plan for this day'),
                onTap: () => Navigator.of(sheetContext).pop(''),
              ),
            if (choices.isEmpty)
              const Padding(
                padding: EdgeInsets.all(16),
                child: Text('No outfits yet — build one from Create '
                    'or Discover first.'),
              ),
            for (final outfit in choices)
              ListTile(
                leading: const Icon(Icons.checkroom_outlined),
                title: Text(outfit.title),
                subtitle: outfit.occasion.isEmpty
                    ? null
                    : Text(outfit.occasion),
                onTap: () => Navigator.of(sheetContext).pop(outfit.id),
              ),
          ],
        ),
      ),
    );
    if (picked == null) return;
    setState(() {
      if (picked.isEmpty) {
        _entries.remove(key);
      } else {
        _entries[key] = picked;
      }
    });
    await _persist();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Planner')),
      body: ListenableBuilder(
        listenable: state,
        builder: (context, _) {
          final now = DateTime.now();
          final today = DateTime(now.year, now.month, now.day);
          final days = List<DateTime>.generate(
            14,
            (i) => today.add(Duration(days: i)),
          );

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            children: [
              const SectionHeader(
                title: 'Next 14 days',
                subtitle: 'Tap a day to plan an outfit for it',
              ),
              const SizedBox(height: 8),
              for (final day in days)
                _dayRow(day, today),
              const SizedBox(height: 8),
              Text(
                'Plans are stored on this device. A month view arrives '
                'with calendar sync in a later build.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _dayRow(DateTime day, DateTime today) {
    final key = _keyFor(day);
    final outfit = _outfitById(_entries[key]);
    final isToday = _keyFor(today) == key;
    final canMarkWorn = outfit != null && !day.isAfter(today);

    return Card(
      child: ListTile(
        title: Text(isToday ? '${_labelFor(day)} · Today' : _labelFor(day)),
        subtitle: Text(outfit?.title ?? 'No outfit planned'),
        trailing: canMarkWorn
            ? TextButton(
                onPressed: () async {
                  await state.markOutfitWorn(outfit.id);
                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Marked as worn')),
                  );
                },
                child: const Text('Mark worn'),
              )
            : const Icon(Icons.chevron_right),
        onTap: () => _assign(day),
      ),
    );
  }
}
