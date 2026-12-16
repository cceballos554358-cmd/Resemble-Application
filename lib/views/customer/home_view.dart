import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/costume_provider.dart';
import '../../theme/colors.dart';
import '../../theme/dimensions.dart';
import '../../theme/typography.dart';
import '../shared/widgets/category_chip.dart';
import '../shared/widgets/costume_card.dart';
import '../shared/widgets/empty_state.dart';
import '../shared/widgets/resemble_logo.dart';
import 'costume_details_view.dart';

class HomeView extends StatelessWidget {
  final Function(int) onTabChange;

  const HomeView({super.key, required this.onTabChange});

  @override
  Widget build(BuildContext context) {
    final costumeProvider = Provider.of<CostumeProvider>(context);
    final authProvider = Provider.of<AuthProvider>(context);
    final categories = costumeProvider.categories;
    final selectedCategory = costumeProvider.selectedCategoryId;

    final user = authProvider.currentUser;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            // Stream automatically updates
          },
          child: CustomScrollView(
            slivers: [
              // Top Brand Header
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppDimensions.lg,
                    AppDimensions.lg,
                    AppDimensions.lg,
                    AppDimensions.sm,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const ResembleLogo(height: 26),
                          const SizedBox(height: 4),
                          Text(
                            user != null
                                ? 'Hello, ${user.fullName.split(' ').first}'
                                : 'Find the part you were born to play.',
                            style: context.appTypography.caption.copyWith(
                              fontSize: 12,
                              color: context.appPalette.textSecondary,
                            ),
                          ),
                        ],
                      ),

                      // Profile shortcut (44x44 minimum hit target)
                      GestureDetector(
                        onTap: () => onTabChange(4), // Go to Profile
                        child: Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: context.appPalette.lavenderSurface,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            user != null
                                ? Icons.person_rounded
                                : Icons.person_outline_rounded,
                            color: context.appPalette.primary,
                            size: 22,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Search Bar Trigger (Navigates to Explore)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppDimensions.lg,
                    vertical: AppDimensions.xs,
                  ),
                  child: GestureDetector(
                    onTap: () => onTabChange(1), // Go to Explore
                    child: Container(
                      height: 50,
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppDimensions.md + 2,
                      ),
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.surface,
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(
                          color: Theme.of(context).colorScheme.outline,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.search_rounded,
                            color: Theme.of(context).colorScheme.onSurface,
                            size: 20,
                          ),
                          const SizedBox(width: AppDimensions.md),
                          Expanded(
                            child: Text(
                              'What will you become?',
                              style: context.appTypography.bodySecondary
                                  .copyWith(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onSurface
                                        .withValues(alpha: 0.72),
                                    fontSize: 13,
                                  ),
                            ),
                          ),
                          Icon(
                            Icons.tune_rounded,
                            color: Theme.of(context).colorScheme.onSurface,
                            size: 20,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),

              // Categories Horizontal Rail
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.only(top: AppDimensions.sm),
                  child: SizedBox(
                    height: 46,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppDimensions.lg,
                      ),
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
                ),
              ),

              // Featured Costumes Editorial Heading
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppDimensions.lg,
                    AppDimensions.lg,
                    AppDimensions.lg,
                    AppDimensions.xs,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Your next main character.',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w600,
                          fontFamily: 'Inter',
                          color: Theme.of(context).colorScheme.onSurface,
                          letterSpacing: -0.4,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            user != null
                                ? 'Explore curated looks ready to reserve.'
                                : 'Browse freely. Log in when you’re ready to rent.',
                            style: context.appTypography.bodySecondary.copyWith(
                              fontSize: 13.5,
                            ),
                          ),
                          Text(
                            '${costumeProvider.filteredCostumes.length} items',
                            style: context.appTypography.caption,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

              // Uniform Exactly Two-Column Grid (Section 6 & 7.1)
              costumeProvider.isLoading
                  ? const SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.all(AppDimensions.xxxl),
                        child: Center(child: CircularProgressIndicator()),
                      ),
                    )
                  : costumeProvider.filteredCostumes.isEmpty
                  ? const SliverToBoxAdapter(
                      child: EmptyState(
                        icon: Icons.checkroom_rounded,
                        title: 'No Costumes Available',
                        message:
                            'Costumes added by rental boutiques will appear here in real-time.',
                      ),
                    )
                  : SliverPadding(
                      padding: const EdgeInsets.all(AppDimensions.lg),
                      sliver: SliverGrid(
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 2,
                              mainAxisSpacing: AppDimensions.md,
                              crossAxisSpacing: AppDimensions.md,
                              childAspectRatio:
                                  0.58, // Uniform equal card heights
                            ),
                        delegate: SliverChildBuilderDelegate((context, index) {
                          final costume =
                              costumeProvider.filteredCostumes[index];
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
                        }, childCount: costumeProvider.filteredCostumes.length),
                      ),
                    ),
            ],
          ),
        ),
      ),
    );
  }
}
