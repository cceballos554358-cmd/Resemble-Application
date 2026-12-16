import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/costume_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/costume_provider.dart';
import '../../providers/message_provider.dart';
import '../../services/cloudinary_service.dart';
import '../../theme/colors.dart';
import '../../theme/dimensions.dart';
import '../../theme/typography.dart';
import '../../utils/currency_formatter.dart';
import '../authentication/login_view.dart';
import '../shared/widgets/rental_policy_card.dart';
import 'reservation_view.dart';
import 'chat_detail_view.dart';

class CostumeDetailsView extends StatefulWidget {
  final CostumeModel costume;

  const CostumeDetailsView({super.key, required this.costume});

  @override
  State<CostumeDetailsView> createState() => _CostumeDetailsViewState();
}

class _CostumeDetailsViewState extends State<CostumeDetailsView> {
  int _currentImageIndex = 0;
  late String _selectedSize;

  @override
  void initState() {
    super.initState();
    _selectedSize = widget.costume.availableSizes.isNotEmpty
        ? widget.costume.availableSizes.first
        : 'Standard';
  }

  void _onReserveTapped(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);

    if (authProvider.isGuest) {
      // Prompt authentication, preserving costume
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Please log in or register to complete your reservation.',
          ),
          backgroundColor: context.appPalette.primary,
        ),
      );
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => LoginView(
            onAuthSuccess: () {
              Navigator.of(context).pop(); // Back to details
              _navigateToReservation(context);
            },
          ),
        ),
      );
    } else {
      _navigateToReservation(context);
    }
  }

  void _navigateToReservation(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ReservationView(
          costume: widget.costume,
          initialSize: _selectedSize,
        ),
      ),
    );
  }

  Future<void> _messageBusinessTapped(BuildContext context) async {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    if (auth.isGuest) {
      final signIn = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Sign in to message'),
          content: const Text(
            'Sign in or create an account to contact this business.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Not now'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Sign in'),
            ),
          ],
        ),
      );
      if (signIn != true || !context.mounted) return;
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => LoginView(
            onAuthSuccess: () {
              Navigator.of(context).pop();
              _openBusinessConversation(context);
            },
          ),
        ),
      );
      return;
    }

    if (auth.isBusinessOwner) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Customer accounts can message businesses.'),
        ),
      );
      return;
    }

    await _openBusinessConversation(context);
  }

  Future<void> _openBusinessConversation(BuildContext context) async {
    if (!context.mounted) return;
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final user = auth.currentUser;
    if (user == null) return;

    final messages = Provider.of<MessageProvider>(context, listen: false);
    try {
      final conversation = await messages.getOrCreateConversation(
        currentUser: user,
        businessId: widget.costume.businessId,
        costume: widget.costume,
      );
      if (!context.mounted) return;
      messages.selectConversation(conversation);
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => ChatDetailView(conversation: conversation),
        ),
      );
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Could not open conversation: ${error.toString().replaceAll('Exception: ', '')}',
          ),
          backgroundColor: context.appPalette.statusRejected,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final costume = widget.costume;
    final costumeProvider = Provider.of<CostumeProvider>(context);
    final isFav = costumeProvider.isFavorite(costume.costumeId);

    return Scaffold(
      backgroundColor: context.appPalette.background,
      body: CustomScrollView(
        slivers: [
          // App Bar with Image Carousel
          SliverAppBar(
            expandedHeight: 400,
            pinned: true,
            backgroundColor: context.appPalette.background,
            elevation: 0,
            leading: Padding(
              padding: const EdgeInsets.all(AppDimensions.sm),
              child: CircleAvatar(
                backgroundColor: context.appPalette.card.withValues(alpha: 0.9),
                child: IconButton(
                  icon: Icon(
                    Icons.arrow_back_ios_new_rounded,
                    size: 18,
                    color: context.appPalette.textPrimary,
                  ),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ),
            ),
            actions: [
              Padding(
                padding: const EdgeInsets.all(AppDimensions.sm),
                child: CircleAvatar(
                  backgroundColor: context.appPalette.card.withValues(
                    alpha: 0.9,
                  ),
                  child: IconButton(
                    icon: Icon(
                      isFav
                          ? Icons.favorite_rounded
                          : Icons.favorite_border_rounded,
                      color: isFav
                          ? context.appPalette.accent
                          : context.appPalette.textPrimary,
                    ),
                    onPressed: () {
                      costumeProvider.toggleFavorite(costume.costumeId);
                    },
                  ),
                ),
              ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                fit: StackFit.expand,
                children: [
                  costume.imageUrls.isNotEmpty
                      ? PageView.builder(
                          itemCount: costume.imageUrls.length,
                          onPageChanged: (i) {
                            setState(() => _currentImageIndex = i);
                          },
                          itemBuilder: (context, index) {
                            return ColoredBox(
                              color: context.appPalette.card,
                              child: CachedNetworkImage(
                                imageUrl:
                                    CloudinaryService.getOptimizedCostumeUrl(
                                      costume.imageUrls[index],
                                    ),
                                fit: BoxFit.contain,
                                errorWidget: (_, _, _) => Container(
                                  color: context.appPalette.primarySubtle,
                                  child: Icon(
                                    Icons.masks_rounded,
                                    size: 64,
                                    color: context.appPalette.primary,
                                  ),
                                ),
                              ),
                            );
                          },
                        )
                      : Container(
                          color: context.appPalette.primarySubtle,
                          child: Icon(
                            Icons.masks_rounded,
                            size: 64,
                            color: context.appPalette.primary,
                          ),
                        ),

                  // Image dots indicator
                  if (costume.imageUrls.length > 1)
                    Positioned(
                      bottom: AppDimensions.lg,
                      left: 0,
                      right: 0,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(
                          costume.imageUrls.length,
                          (i) => AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            margin: const EdgeInsets.symmetric(horizontal: 3),
                            width: i == _currentImageIndex ? 20 : 6,
                            height: 6,
                            decoration: BoxDecoration(
                              color: i == _currentImageIndex
                                  ? context.appPalette.textLight
                                  : context.appPalette.textLight.withValues(
                                      alpha: 0.54,
                                    ),
                              borderRadius: BorderRadius.circular(
                                AppDimensions.radiusRound,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),

          // Details Body
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(AppDimensions.xxl),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Category & Availability row
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppDimensions.md,
                          vertical: AppDimensions.xs,
                        ),
                        decoration: BoxDecoration(
                          color: context.appPalette.primarySubtle,
                          borderRadius: BorderRadius.circular(
                            AppDimensions.radiusRound,
                          ),
                        ),
                        child: Text(
                          costume.categoryId.replaceAll('_', ' ').toUpperCase(),
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: context.appPalette.primary,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppDimensions.md,
                          vertical: AppDimensions.xs,
                        ),
                        decoration: BoxDecoration(
                          color: costume.isAvailable
                              ? context.appPalette.statusActiveRental
                                    .withOpacity(0.12)
                              : context.appPalette.statusRejected.withOpacity(
                                  0.12,
                                ),
                          borderRadius: BorderRadius.circular(
                            AppDimensions.radiusRound,
                          ),
                        ),
                        child: Text(
                          costume.isAvailable
                              ? '${costume.availableQuantity} Available'
                              : 'Currently Unavailable',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: costume.isAvailable
                                ? context.appPalette.statusActiveRental
                                : context.appPalette.statusRejected,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppDimensions.md),

                  // Costume Name
                  Text(
                    costume.costumeName,
                    style: context.appTypography.heading1,
                  ),
                  const SizedBox(height: AppDimensions.sm),

                  // Rental Price
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(
                        CurrencyFormatter.format(costume.rentalPrice),
                        style: context.appTypography.price.copyWith(
                          fontSize: 24,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'per day',
                        style: context.appTypography.bodySecondary,
                      ),
                    ],
                  ),
                  const SizedBox(height: AppDimensions.xl),
                  const Divider(),
                  const SizedBox(height: AppDimensions.md),

                  // Size selection
                  Text('Select Size', style: context.appTypography.heading3),
                  const SizedBox(height: AppDimensions.sm),
                  Wrap(
                    spacing: AppDimensions.sm,
                    children: costume.availableSizes.map((sz) {
                      final isSelected = sz == _selectedSize;
                      final isDark =
                          Theme.of(context).brightness == Brightness.dark;
                      return ChoiceChip(
                        label: Text(sz),
                        selected: isSelected,
                        selectedColor: isDark
                            ? context.appPalette.accentPressed
                            : context.appPalette.primary,
                        labelStyle: TextStyle(
                          color: isSelected
                              ? context.appPalette.textLight
                              : context.appPalette.textPrimary,
                          fontWeight: isSelected
                              ? FontWeight.bold
                              : FontWeight.normal,
                        ),
                        onSelected: (val) {
                          if (val) setState(() => _selectedSize = sz);
                        },
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: AppDimensions.xl),

                  // Description
                  Text('Description', style: context.appTypography.heading3),
                  const SizedBox(height: AppDimensions.xs),
                  Text(
                    costume.description.isNotEmpty
                        ? costume.description
                        : 'No detailed description provided for this costume item.',
                    style: context.appTypography.bodySecondary,
                  ),
                  const SizedBox(height: AppDimensions.xl),

                  // Rental Policies
                  RentalPolicyCard(costumePolicy: costume.rentalPolicies),
                  const SizedBox(height: 180),
                ],
              ),
            ),
          ),
        ],
      ),

      // Keep the business contact action available beside the rental action.
      bottomSheet: Container(
        padding: const EdgeInsets.all(AppDimensions.lg),
        decoration: BoxDecoration(
          color: context.appPalette.surface,
          border: Border(
            top: BorderSide(color: context.appPalette.border, width: 0.8),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: double.infinity,
                height: 48,
                child: OutlinedButton.icon(
                  onPressed: () => _messageBusinessTapped(context),
                  icon: const Icon(Icons.chat_bubble_outline_rounded),
                  label: const Text('Message Business'),
                ),
              ),
              const SizedBox(height: AppDimensions.sm),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: costume.isAvailable
                        ? context.appPalette.primary
                        : context.appPalette.textMuted,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(
                        AppDimensions.radiusMd,
                      ),
                    ),
                  ),
                  onPressed: costume.isAvailable
                      ? () => _onReserveTapped(context)
                      : null,
                  child: Text(
                    costume.isAvailable
                        ? 'Reserve Costume'
                        : 'Currently Rented Out',
                    style: context.appTypography.button.copyWith(fontSize: 16),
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
