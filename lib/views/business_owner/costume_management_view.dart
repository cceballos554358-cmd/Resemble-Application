import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../models/costume_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/costume_provider.dart';
import '../../providers/inventory_provider.dart';
import '../../services/cloudinary_service.dart';
import '../../theme/colors.dart';
import '../../theme/dimensions.dart';
import '../../theme/typography.dart';
import '../../utils/costume_image_normalizer.dart';
import '../../utils/validators.dart';

class CostumeManagementView extends StatefulWidget {
  final CostumeModel? costumeToEdit;

  const CostumeManagementView({super.key, this.costumeToEdit});

  @override
  State<CostumeManagementView> createState() => _CostumeManagementViewState();
}

class _CostumeManagementViewState extends State<CostumeManagementView> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _priceCtrl = TextEditingController();
  final _quantityCtrl = TextEditingController();
  final _policiesCtrl = TextEditingController();
  final _imageUrlCtrl = TextEditingController();

  late String _selectedCategory;
  final List<String> _selectedSizes = ['M', 'L'];
  final List<String> _imageUrls = [];
  bool _isUploadingImage = false;

  final List<String> _allSizes = ['XS', 'S', 'M', 'L', 'XL', 'Standard'];

  @override
  void initState() {
    super.initState();
    final costume = widget.costumeToEdit;
    if (costume != null) {
      _nameCtrl.text = costume.costumeName;
      _descCtrl.text = costume.description;
      _priceCtrl.text = costume.rentalPrice.toString();
      _quantityCtrl.text = costume.totalQuantity.toString();
      _policiesCtrl.text = costume.rentalPolicies;
      _selectedCategory = costume.categoryId;
      _selectedSizes.clear();
      _selectedSizes.addAll(costume.availableSizes);
      _imageUrls.addAll(costume.imageUrls);
    } else {
      _selectedCategory = 'anime_cosplay';
      _policiesCtrl.text =
          'Standard 3-day return policy. Deposit refundable upon inspection.';
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _descCtrl.dispose();
    _priceCtrl.dispose();
    _quantityCtrl.dispose();
    _policiesCtrl.dispose();
    _imageUrlCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickAndUploadImage() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
      maxWidth: AppDimensions.costumeImageWidth.toDouble(),
      maxHeight: AppDimensions.costumeImageHeight.toDouble(),
    );

    if (picked != null) {
      if (!mounted) return;
      final inventoryProv = Provider.of<InventoryProvider>(
        context,
        listen: false,
      );
      setState(() => _isUploadingImage = true);
      try {
        final sourceBytes = await picked.readAsBytes();
        final bytes = await compute(normalizeCostumeImage, sourceBytes);
        final nameWithoutExtension = picked.name.replaceFirst(
          RegExp(r'\.[^.]+$'),
          '',
        );

        final uploadedUrl = await inventoryProv.uploadImage(
          bytes,
          filename:
              '${nameWithoutExtension.isEmpty ? 'costume' : nameWithoutExtension}.jpg',
        );

        if (uploadedUrl != null) {
          setState(() {
            _imageUrls.add(uploadedUrl);
          });
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Image upload failed: $e'),
              backgroundColor: context.appPalette.statusPending,
            ),
          );
        }
      } finally {
        if (mounted) setState(() => _isUploadingImage = false);
      }
    }
  }

  void _addImageUrlManually() {
    final url = _imageUrlCtrl.text.trim();
    if (url.isNotEmpty && !_imageUrls.contains(url)) {
      setState(() {
        _imageUrls.add(url);
        _imageUrlCtrl.clear();
      });
    }
  }

  Future<void> _saveCostume() async {
    if (!_formKey.currentState!.validate()) return;

    if (_imageUrls.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Please upload or enter at least one image URL for the costume.',
          ),
          backgroundColor: context.appPalette.statusRejected,
        ),
      );
      return;
    }

    final auth = Provider.of<AuthProvider>(context, listen: false);
    final businessId =
        auth.currentBusiness?.businessId ?? 'biz_${auth.currentUser?.userId}';
    final inventoryProv = Provider.of<InventoryProvider>(
      context,
      listen: false,
    );

    final double price = double.tryParse(_priceCtrl.text.trim()) ?? 0;
    final int qty = int.tryParse(_quantityCtrl.text.trim()) ?? 1;

    bool success;
    if (widget.costumeToEdit != null) {
      final updated = widget.costumeToEdit!.copyWith(
        costumeName: _nameCtrl.text.trim(),
        description: _descCtrl.text.trim(),
        categoryId: _selectedCategory,
        imageUrls: _imageUrls,
        availableSizes: _selectedSizes,
        rentalPrice: price,
        totalQuantity: qty,
        rentalPolicies: _policiesCtrl.text.trim(),
      );
      success = await inventoryProv.updateCostume(updated);
    } else {
      success = await inventoryProv.addCostume(
        businessId: businessId,
        costumeName: _nameCtrl.text.trim(),
        description: _descCtrl.text.trim(),
        categoryId: _selectedCategory,
        imageUrls: _imageUrls,
        availableSizes: _selectedSizes,
        rentalPrice: price,
        totalQuantity: qty,
        rentalPolicies: _policiesCtrl.text.trim(),
      );
    }

    if (mounted) {
      if (success) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              widget.costumeToEdit != null
                  ? 'Costume updated successfully'
                  : 'New costume added to inventory',
            ),
            backgroundColor: context.appPalette.statusActiveRental,
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              inventoryProv.errorMessage ?? 'Failed to save costume',
            ),
            backgroundColor: context.appPalette.statusRejected,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final costumeProv = Provider.of<CostumeProvider>(context);
    final inventoryProv = Provider.of<InventoryProvider>(context);
    final categories = costumeProv.categories
        .where((c) => c.categoryId != 'all')
        .toList();

    return Scaffold(
      backgroundColor: context.appPalette.background,
      appBar: AppBar(
        title: Text(
          widget.costumeToEdit != null ? 'Edit Costume' : 'Add New Costume',
        ),
        actions: [
          if (widget.costumeToEdit != null)
            IconButton(
              icon: Icon(
                Icons.archive_outlined,
                color: context.appPalette.statusRejected,
              ),
              tooltip: 'Archive Costume',
              onPressed: () async {
                final confirm = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Text('Archive Costume?'),
                    content: const Text(
                      'This costume will be marked inactive and hidden from customer listings.',
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(ctx, false),
                        child: const Text('Cancel'),
                      ),
                      ElevatedButton(
                        onPressed: () => Navigator.pop(ctx, true),
                        child: const Text('Archive'),
                      ),
                    ],
                  ),
                );
                if (confirm == true) {
                  await inventoryProv.archiveCostume(
                    widget.costumeToEdit!.costumeId,
                  );
                  if (!context.mounted) return;
                  Navigator.pop(context);
                }
              },
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppDimensions.xxl),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Photos Section
              Text(
                'Costume Photographs',
                style: context.appTypography.heading3,
              ),
              const SizedBox(height: AppDimensions.xs),
              Text(
                'Uploaded images are standardized to 400 × 500 px with padding. External URLs display in the same frame.',
                style: context.appTypography.caption,
              ),
              const SizedBox(height: AppDimensions.md),

              // Image list preview
              SizedBox(
                height: 120,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    // Pick button
                    GestureDetector(
                      onTap: _isUploadingImage ? null : _pickAndUploadImage,
                      child: Container(
                        width: 96,
                        height: 120,
                        margin: const EdgeInsets.only(right: AppDimensions.md),
                        decoration: BoxDecoration(
                          color: context.appPalette.primarySubtle,
                          borderRadius: BorderRadius.circular(
                            AppDimensions.radiusMd,
                          ),
                          border: Border.all(
                            color: context.appPalette.primaryLight,
                            style: BorderStyle.solid,
                          ),
                        ),
                        child: _isUploadingImage
                            ? Center(
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: context.appPalette.primary,
                                ),
                              )
                            : Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.add_photo_alternate_rounded,
                                    color: context.appPalette.primary,
                                    size: 30,
                                  ),
                                  SizedBox(height: 4),
                                  Text(
                                    'Upload',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      color: context.appPalette.primary,
                                    ),
                                  ),
                                ],
                              ),
                      ),
                    ),

                    // Previews
                    ..._imageUrls.map(
                      (url) => Stack(
                        children: [
                          Container(
                            width: 96,
                            height: 120,
                            margin: const EdgeInsets.only(
                              right: AppDimensions.md,
                            ),
                            decoration: BoxDecoration(
                              color: context.appPalette.card,
                              borderRadius: BorderRadius.circular(
                                AppDimensions.radiusMd,
                              ),
                              border: Border.all(
                                color: context.appPalette.border,
                              ),
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: Image.network(
                              CloudinaryService.getOptimizedCostumeUrl(url),
                              fit: BoxFit.contain,
                              errorBuilder: (_, _, _) => Icon(
                                Icons.broken_image_rounded,
                                color: context.appPalette.textMuted,
                              ),
                            ),
                          ),
                          Positioned(
                            top: 4,
                            right: 12,
                            child: GestureDetector(
                              onTap: () =>
                                  setState(() => _imageUrls.remove(url)),
                              child: Container(
                                padding: const EdgeInsets.all(2),
                                decoration: const BoxDecoration(
                                  color: Colors.black54,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.close_rounded,
                                  color: Colors.white,
                                  size: 16,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppDimensions.md),

              // Manual URL entry option
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _imageUrlCtrl,
                      decoration: const InputDecoration(
                        hintText: 'Or paste image URL...',
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: AppDimensions.md,
                          vertical: AppDimensions.xs,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppDimensions.sm),
                  ElevatedButton(
                    onPressed: _addImageUrlManually,
                    child: const Text('Add Link'),
                  ),
                ],
              ),
              const SizedBox(height: AppDimensions.xl),

              // Costume Name
              Text('Costume Name', style: context.appTypography.heading3),
              const SizedBox(height: AppDimensions.xs),
              TextFormField(
                controller: _nameCtrl,
                validator: (val) =>
                    Validators.validateRequired(val, 'Costume Name'),
                decoration: const InputDecoration(
                  hintText: 'e.g. Victorian Noble Ballgown',
                ),
              ),
              const SizedBox(height: AppDimensions.lg),

              // Category
              Text('Category', style: context.appTypography.heading3),
              const SizedBox(height: AppDimensions.xs),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppDimensions.md,
                ),
                decoration: BoxDecoration(
                  border: Border.all(color: context.appPalette.border),
                  borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: _selectedCategory,
                    isExpanded: true,
                    items: categories.map((c) {
                      return DropdownMenuItem<String>(
                        value: c.categoryId,
                        child: Text(c.categoryName),
                      );
                    }).toList(),
                    onChanged: (val) {
                      if (val != null) setState(() => _selectedCategory = val);
                    },
                  ),
                ),
              ),
              const SizedBox(height: AppDimensions.lg),

              // Description
              Text('Description', style: context.appTypography.heading3),
              const SizedBox(height: AppDimensions.xs),
              TextFormField(
                controller: _descCtrl,
                maxLines: 3,
                validator: (val) =>
                    Validators.validateRequired(val, 'Description'),
                decoration: const InputDecoration(
                  hintText:
                      'Describe materials, character background, and accessories included...',
                ),
              ),
              const SizedBox(height: AppDimensions.lg),

              // Price & Quantity Row
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Daily Price (₱)',
                          style: context.appTypography.heading3,
                        ),
                        const SizedBox(height: AppDimensions.xs),
                        TextFormField(
                          controller: _priceCtrl,
                          keyboardType: TextInputType.number,
                          validator: (val) => Validators.validatePositiveNumber(
                            val,
                            'Daily Price',
                          ),
                          decoration: const InputDecoration(
                            hintText: 'e.g. 750',
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppDimensions.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Total Quantity',
                          style: context.appTypography.heading3,
                        ),
                        const SizedBox(height: AppDimensions.xs),
                        TextFormField(
                          controller: _quantityCtrl,
                          keyboardType: TextInputType.number,
                          validator: (val) => Validators.validatePositiveNumber(
                            val,
                            'Total Quantity',
                          ),
                          decoration: const InputDecoration(hintText: 'e.g. 3'),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppDimensions.lg),

              // Available Sizes
              Text('Available Sizes', style: context.appTypography.heading3),
              const SizedBox(height: AppDimensions.xs),
              Wrap(
                spacing: AppDimensions.sm,
                children: _allSizes.map((sz) {
                  final isSel = _selectedSizes.contains(sz);
                  return FilterChip(
                    label: Text(sz),
                    selected: isSel,
                    selectedColor: context.appPalette.primarySubtle,
                    checkmarkColor: context.appPalette.primary,
                    labelStyle: TextStyle(
                      color: isSel
                          ? context.appPalette.primary
                          : context.appPalette.textPrimary,
                      fontWeight: isSel ? FontWeight.bold : FontWeight.normal,
                    ),
                    onSelected: (val) {
                      setState(() {
                        if (val) {
                          _selectedSizes.add(sz);
                        } else {
                          if (_selectedSizes.length > 1) {
                            _selectedSizes.remove(sz);
                          }
                        }
                      });
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: AppDimensions.lg),

              // Rental Policies
              Text('Rental Policies', style: context.appTypography.heading3),
              const SizedBox(height: AppDimensions.xs),
              TextFormField(
                controller: _policiesCtrl,
                maxLines: 2,
                decoration: const InputDecoration(
                  hintText: 'Specify return deadlines and inspection terms...',
                ),
              ),
              const SizedBox(height: AppDimensions.xxl),

              // Save Button
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: inventoryProv.isLoading ? null : _saveCostume,
                  child: inventoryProv.isLoading
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Text(
                          widget.costumeToEdit != null
                              ? 'Save Changes'
                              : 'Publish to Wardrobe',
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
