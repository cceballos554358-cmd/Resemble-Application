import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/costume_provider.dart';
import '../../theme/colors.dart';
import '../../theme/dimensions.dart';
import '../../theme/typography.dart';
import '../shared/widgets/category_chip.dart';
import '../shared/widgets/costume_card.dart';
import '../shared/widgets/empty_state.dart';
import 'costume_details_view.dart';

class ExploreView extends StatefulWidget {
  const ExploreView({super.key});

  @override
  State<ExploreView> createState() => _ExploreViewState();
}

class _ExploreViewState extends State<ExploreView> {
  final TextEditingController _searchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    final prov = Provider.of<CostumeProvider>(context, listen: false);
    _searchCtrl.text = prov.searchQuery;
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _showFilterModal(BuildContext context, CostumeProvider provider) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppDimensions.radiusLg),
        ),
      ),
      builder: (ctx) {
        String? selectedSize = provider.selectedSize;
        bool onlyAvailable = provider.onlyAvailable;
        double maxPrice = provider.maxPrice ?? 5000;

        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: const EdgeInsets.all(AppDimensions.xxl),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Filter Costumes',
                        style: context.appTypography.heading2,
                      ),
                      TextButton(
                        onPressed: () {
                          provider.resetFilters();
                          Navigator.pop(ctx);
                        },
                        child: const Text('Reset All'),
                      ),
                    ],
                  ),
                  const Divider(),
                  const SizedBox(height: AppDimensions.md),

                  // Size selection
                  Text('Size', style: context.appTypography.heading3),
                  const SizedBox(height: AppDimensions.sm),
                  Wrap(
                    spacing: AppDimensions.sm,
                    children: ['all', 'XS', 'S', 'M', 'L', 'XL', 'Standard']
                        .map((s) {
                          final isSel =
                              (selectedSize == null && s == 'all') ||
                              selectedSize == s;
                          return ChoiceChip(
                            label: Text(s.toUpperCase()),
                            selected: isSel,
                            onSelected: (val) {
                              setModalState(() {
                                selectedSize = s == 'all' ? null : s;
                              });
                            },
                          );
                        })
                        .toList(),
                  ),
                  const SizedBox(height: AppDimensions.lg),

                  // Availability Toggle
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Available Only',
                        style: context.appTypography.heading3,
                      ),
                      Switch(
                        value: onlyAvailable,
                        activeColor: context.appPalette.primary,
                        onChanged: (val) {
                          setModalState(() {
                            onlyAvailable = val;
                          });
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: AppDimensions.xl),

                  // Apply button
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      onPressed: () {
                        provider.setFilterCriteria(
                          size: selectedSize,
                          onlyAvailable: onlyAvailable,
                          maxPrice: maxPrice,
                        );
                        Navigator.pop(ctx);
                      },
                      child: const Text('Apply Filters'),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final costumeProvider = Provider.of<CostumeProvider>(context);
    final categories = costumeProvider.categories;
    final selectedCategory = costumeProvider.selectedCategoryId;
    final costumes = costumeProvider.filteredCostumes;

    return Scaffold(
      backgroundColor: context.appPalette.background,
      appBar: AppBar(
        title: const Text('Explore Costumes'),
        actions: [
          IconButton(
            icon: Stack(
              children: [
                const Icon(Icons.tune_rounded),
                if (costumeProvider.selectedSize != null ||
                    costumeProvider.onlyAvailable)
                  Positioned(
                    right: 0,
                    top: 0,
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: context.appPalette.primary,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
              ],
            ),
            onPressed: () => _showFilterModal(context, costumeProvider),
          ),
          const SizedBox(width: AppDimensions.sm),
        ],
      ),
      body: Column(
        children: [
          // Search input field
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppDimensions.lg,
              vertical: AppDimensions.sm,
            ),
            child: TextField(
              controller: _searchCtrl,
              onChanged: (val) => costumeProvider.setSearchQuery(val),
              decoration: InputDecoration(
                hintText: 'Search by title, role, or keywords...',
                prefixIcon: Icon(
                  Icons.search_rounded,
                  color: context.appPalette.textMuted,
                ),
                suffixIcon: _searchCtrl.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear_rounded, size: 20),
                        onPressed: () {
                          _searchCtrl.clear();
                          costumeProvider.setSearchQuery('');
                        },
                      )
                    : null,
              ),
            ),
          ),

          // Categories horizontal bar
          SizedBox(
            height: 44,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: AppDimensions.lg),
              itemCount: categories.length,
              separatorBuilder: (_, __) =>
                  const SizedBox(width: AppDimensions.sm),
              itemBuilder: (context, index) {
                final cat = categories[index];
                return CategoryChip(
                  label: cat.categoryName,
                  isSelected: selectedCategory == cat.categoryId,
                  onTap: () {
                    costumeProvider.setSelectedCategory(cat.categoryId);
                  },
                );
              },
            ),
          ),
          const SizedBox(height: AppDimensions.sm),

          // Uniform Exactly Two-Column Grid (Section 6 & 7.2)
          Expanded(
            child: costumeProvider.isLoading
                ? const Center(child: CircularProgressIndicator())
                : costumes.isEmpty
                ? EmptyState(
                    icon: Icons.search_off_rounded,
                    title: 'No Matching Costumes',
                    message:
                        'Try adjusting your keywords, category, or filter criteria.',
                    buttonText: 'Reset Filters',
                    onButtonPressed: () {
                      _searchCtrl.clear();
                      costumeProvider.resetFilters();
                    },
                  )
                : GridView.builder(
                    padding: const EdgeInsets.all(AppDimensions.lg),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          mainAxisSpacing: AppDimensions.md,
                          crossAxisSpacing: AppDimensions.md,
                          childAspectRatio: 0.58, // Exactly uniform
                        ),
                    itemCount: costumes.length,
                    itemBuilder: (context, index) {
                      final costume = costumes[index];
                      final isFav = costumeProvider.isFavorite(
                        costume.costumeId,
                      );
                      return CostumeCard(
                        costume: costume,
                        isFavorite: isFav,
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) =>
                                  CostumeDetailsView(costume: costume),
                            ),
                          );
                        },
                        onFavoriteToggle: () {
                          costumeProvider.toggleFavorite(costume.costumeId);
                        },
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
