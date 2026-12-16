import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/costume_model.dart';
import '../../providers/inventory_provider.dart';
import '../../services/cloudinary_service.dart';
import '../../theme/colors.dart';
import '../../theme/dimensions.dart';
import '../../theme/typography.dart';
import '../../utils/currency_formatter.dart';
import '../shared/widgets/empty_state.dart';
import 'costume_management_view.dart';

class InventoryView extends StatefulWidget {
  const InventoryView({super.key});

  @override
  State<InventoryView> createState() => _InventoryViewState();
}

class _InventoryViewState extends State<InventoryView> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _searchQuery = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final inventoryProv = Provider.of<InventoryProvider>(context);
    final allCostumes = inventoryProv.businessCostumes;

    final costumes = allCostumes.where((c) {
      if (_searchQuery.trim().isEmpty) return true;
      final q = _searchQuery.trim().toLowerCase();
      return c.costumeName.toLowerCase().contains(q) ||
          c.categoryId.toLowerCase().contains(q);
    }).toList();

    return Scaffold(
      backgroundColor: context.appPalette.background,
      appBar: AppBar(title: const Text('Your inventory')),
      body: Column(
        children: [
          // Search box
          Padding(
            padding: const EdgeInsets.all(AppDimensions.lg),
            child: TextField(
              controller: _searchCtrl,
              onChanged: (val) => setState(() => _searchQuery = val),
              decoration: InputDecoration(
                hintText: 'Search wardrobe items...',
                prefixIcon: Icon(
                  Icons.search_rounded,
                  color: context.appPalette.textMuted,
                ),
                suffixIcon: _searchCtrl.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear_rounded, size: 20),
                        onPressed: () {
                          _searchCtrl.clear();
                          setState(() => _searchQuery = '');
                        },
                      )
                    : null,
              ),
            ),
          ),

          // Inventory List
          Expanded(
            child: inventoryProv.isLoading
                ? const Center(child: CircularProgressIndicator())
                : costumes.isEmpty
                ? const EmptyState(
                    icon: Icons.checkroom_outlined,
                    title: 'No Costumes in Wardrobe',
                    message:
                        'Use the Add Costume button below to publish your first item to the marketplace.',
                  )
                : ListView.separated(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppDimensions.lg,
                    ),
                    itemCount: costumes.length,
                    separatorBuilder: (_, _) =>
                        const SizedBox(height: AppDimensions.md),
                    itemBuilder: (context, index) {
                      final costume = costumes[index];
                      return _buildCostumeItem(context, costume, inventoryProv);
                    },
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: context.appPalette.primary,
        icon: const Icon(Icons.add_rounded, color: Colors.white),
        label: const Text(
          'Add Costume',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        onPressed: () {
          Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const CostumeManagementView()),
          );
        },
      ),
    );
  }

  Widget _buildCostumeItem(
    BuildContext context,
    CostumeModel costume,
    InventoryProvider inventoryProv,
  ) {
    return Container(
      padding: const EdgeInsets.all(AppDimensions.md),
      decoration: BoxDecoration(
        color: context.appPalette.card,
        borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
        border: Border.all(color: context.appPalette.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Thumbnail
          Container(
            width: 72,
            height: 90,
            decoration: BoxDecoration(
              color: context.appPalette.primarySubtle,
              borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
            ),
            clipBehavior: Clip.antiAlias,
            child: costume.primaryImageUrl.isNotEmpty
                ? Image.network(
                    CloudinaryService.getOptimizedCostumeUrl(
                      costume.primaryImageUrl,
                    ),
                    fit: BoxFit.contain,
                    errorBuilder: (_, _, _) => Icon(
                      Icons.masks_rounded,
                      color: context.appPalette.primary,
                    ),
                  )
                : Icon(Icons.masks_rounded, color: context.appPalette.primary),
          ),
          const SizedBox(width: AppDimensions.md),

          // Info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        costume.costumeName,
                        style: context.appTypography.heading3,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: costume.isActive
                            ? context.appPalette.statusActiveRental.withValues(
                                alpha: 0.12,
                              )
                            : context.appPalette.textMuted.withValues(
                                alpha: 0.12,
                              ),
                        borderRadius: BorderRadius.circular(
                          AppDimensions.radiusRound,
                        ),
                      ),
                      child: Text(
                        costume.isActive ? 'Active' : 'Archived',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: costume.isActive
                              ? context.appPalette.statusActiveRental
                              : context.appPalette.textMuted,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  costume.categoryId.replaceAll('_', ' ').toUpperCase(),
                  style: TextStyle(
                    fontSize: 10,
                    color: context.appPalette.primary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${CurrencyFormatter.format(costume.rentalPrice)} / day',
                  style: context.appTypography.price,
                ),
                const SizedBox(height: 4),
                Text(
                  'Stock: ${costume.availableQuantity} of ${costume.totalQuantity} available',
                  style: context.appTypography.caption,
                ),
              ],
            ),
          ),

          // Edit action
          IconButton(
            icon: Icon(
              Icons.edit_outlined,
              size: 20,
              color: context.appPalette.textSecondary,
            ),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => CostumeManagementView(costumeToEdit: costume),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
