import 'package:flutter/material.dart';

import 'package:swipewardrobe/core/logic/wardrobe_filter.dart';
import 'package:swipewardrobe/core/models/garment.dart';
import 'package:swipewardrobe/state/app_state.dart';
import 'package:swipewardrobe/widgets/common.dart';

import 'add_garment_screen.dart';
import 'digital_closet_screen.dart';
import 'garment_details_screen.dart';

/// The digital wardrobe: search, category chips, favourites toggle,
/// sorting, and the garment list. Everything is driven by
/// [filterGarments] over the real active wardrobe.
class WardrobeScreen extends StatefulWidget {
  const WardrobeScreen({super.key, required this.state});

  final AppState state;

  @override
  State<WardrobeScreen> createState() => _WardrobeScreenState();
}

class _WardrobeScreenState extends State<WardrobeScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';
  GarmentCategory? _category;
  bool _favoritesOnly = false;
  WardrobeSort _sort = WardrobeSort.newest;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _openAdd() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AddGarmentScreen(state: widget.state),
      ),
    );
  }

  void _openDetails(Garment garment) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            GarmentDetailsScreen(state: widget.state, garmentId: garment.id),
      ),
    );
  }

  void _clearFilters() {
    setState(() {
      _query = '';
      _searchController.clear();
      _category = null;
      _favoritesOnly = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Wardrobe'),
        actions: [
          IconButton(
            tooltip: 'Digital closet',
            icon: const Icon(Icons.door_sliding_outlined),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => DigitalClosetScreen(state: widget.state),
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _openAdd,
        tooltip: 'Add garment',
        child: const Icon(Icons.add),
      ),
      body: ListenableBuilder(
        listenable: widget.state,
        builder: (context, _) {
          final active = widget.state.activeGarments;

          if (active.isEmpty) {
            return EmptyState(
              icon: Icons.checkroom,
              title: 'Your wardrobe is empty',
              message:
                  'Photograph or add the clothes you own, and outfits '
                  'will be styled from them.',
              action: FilledButton.icon(
                onPressed: _openAdd,
                icon: const Icon(Icons.add),
                label: const Text('Add your first garment'),
              ),
            );
          }

          // Only offer category chips for categories actually present.
          final presentCategories = <GarmentCategory>{
            for (final garment in active) garment.category,
          };

          final results = filterGarments(
            active,
            query: _query,
            category: _category,
            favoritesOnly: _favoritesOnly,
            sort: _sort,
          );

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                child: TextField(
                  controller: _searchController,
                  onChanged: (value) => setState(() => _query = value),
                  decoration: InputDecoration(
                    hintText: 'Search name, brand, colour, material…',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _query.isEmpty
                        ? null
                        : IconButton(
                            icon: const Icon(Icons.clear),
                            onPressed: _clearFilters,
                          ),
                    border: const OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
              SizedBox(
                height: 52,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: ChoiceChip(
                        label: const Text('All'),
                        selected: _category == null,
                        onSelected: (_) => setState(() => _category = null),
                      ),
                    ),
                    for (final category in GarmentCategory.values)
                      if (presentCategories.contains(category))
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: ChoiceChip(
                            avatar: Icon(categoryIcon(category), size: 18),
                            label: Text(categoryLabel(category)),
                            selected: _category == category,
                            onSelected: (selected) => setState(
                              () => _category = selected ? category : null,
                            ),
                          ),
                        ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: FilterChip(
                        avatar: const Icon(Icons.favorite, size: 18),
                        label: const Text('Favorites'),
                        selected: _favoritesOnly,
                        onSelected: (selected) =>
                            setState(() => _favoritesOnly = selected),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
                child: Row(
                  children: [
                    Text('${results.length} pieces'),
                    const Spacer(),
                    const Text('Sort: '),
                    DropdownButton<WardrobeSort>(
                      value: _sort,
                      underline: const SizedBox.shrink(),
                      items: const [
                        DropdownMenuItem(
                          value: WardrobeSort.newest,
                          child: Text('Newest'),
                        ),
                        DropdownMenuItem(
                          value: WardrobeSort.mostWorn,
                          child: Text('Most worn'),
                        ),
                        DropdownMenuItem(
                          value: WardrobeSort.nameAZ,
                          child: Text('A–Z'),
                        ),
                      ],
                      onChanged: (value) {
                        if (value != null) setState(() => _sort = value);
                      },
                    ),
                  ],
                ),
              ),
              Expanded(
                child: results.isEmpty
                    ? EmptyState(
                        icon: Icons.search_off,
                        title: 'No matches',
                        message:
                            'Nothing in your wardrobe matches the current '
                            'search and filters.',
                        action: OutlinedButton(
                          onPressed: _clearFilters,
                          child: const Text('Clear filters'),
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.only(bottom: 88),
                        itemCount: results.length,
                        itemBuilder: (context, index) {
                          final garment = results[index];
                          return GarmentTile(
                            garment: garment,
                            onTap: () => _openDetails(garment),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}
