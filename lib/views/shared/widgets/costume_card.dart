import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../../../models/costume_model.dart';
import '../../../services/cloudinary_service.dart';
import '../../../theme/colors.dart';
import '../../../theme/dimensions.dart';
import '../../../theme/typography.dart';
import '../../../utils/currency_formatter.dart';
import 'motion_widgets.dart';

class CostumeCard extends StatelessWidget {
  final CostumeModel costume;
  final bool isFavorite;
  final VoidCallback onTap;
  final VoidCallback onFavoriteToggle;

  const CostumeCard({
    super.key,
    required this.costume,
    required this.isFavorite,
    required this.onTap,
    required this.onFavoriteToggle,
  });

  @override
  Widget build(BuildContext context) {
    return PressableScale(
      onTap: onTap,
      pressedScale: 0.98,
      child: Container(
        decoration: BoxDecoration(
          color: Theme.of(context).cardTheme.color,
          borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
          border: Border.all(
            color: Theme.of(context).colorScheme.outline,
            width: 0.8,
          ),
          boxShadow: [
            BoxShadow(
              color: context.appPalette.shadow,
              blurRadius: 6,
              offset: Offset(0, 2),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Costume Image with 4:5 Aspect Ratio
            AspectRatio(
              aspectRatio: AppDimensions.costumeImageAspectRatio,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  costume.primaryImageUrl.isNotEmpty
                      ? CachedNetworkImage(
                          imageUrl: CloudinaryService.getOptimizedCostumeUrl(
                            costume.primaryImageUrl,
                          ),
                          fit: BoxFit.contain,
                          placeholder: (context, url) => Container(
                            color: Theme.of(context).colorScheme.surface,
                            child: Center(
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: context.appPalette.primary,
                              ),
                            ),
                          ),
                          errorWidget: (context, url, error) => Container(
                            color: Theme.of(context).colorScheme.surface,
                            child: Icon(
                              Icons.masks_rounded,
                              size: 40,
                              color: context.appPalette.primaryLight,
                            ),
                          ),
                        )
                      : Container(
                          color: Theme.of(context).colorScheme.surface,
                          child: Icon(
                            Icons.masks_rounded,
                            size: 40,
                            color: context.appPalette.primaryLight,
                          ),
                        ),

                  // Favorite Action Button (Top Right, 44x44 hit target)
                  Positioned(
                    top: 2,
                    right: 2,
                    child: PressableScale(
                      onTap: onFavoriteToggle,
                      enforceMinHitTarget: true,
                      pressedScale: 0.90,
                      child: Center(
                        child: Container(
                          padding: const EdgeInsets.all(AppDimensions.xs + 2),
                          decoration: BoxDecoration(
                            color: context.appPalette.card.withValues(
                              alpha: 0.92,
                            ),
                            shape: BoxShape.circle,
                            boxShadow: const [
                              BoxShadow(color: Colors.black12, blurRadius: 4),
                            ],
                          ),
                          child: AnimatedSwitcher(
                            duration: AppMotion.duration(
                              context,
                              const Duration(milliseconds: 200),
                            ),
                            switchInCurve: AppMotion.settle,
                            switchOutCurve: Curves.easeInCubic,
                            transitionBuilder: (child, anim) =>
                                ScaleTransition(scale: anim, child: child),
                            child: Icon(
                              isFavorite
                                  ? Icons.favorite_rounded
                                  : Icons.favorite_border_rounded,
                              key: ValueKey<bool>(isFavorite),
                              size: 18,
                              color: isFavorite
                                  ? context.appPalette.accent
                                  : context.appPalette.textSecondary,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),

                  // Availability Badge (Top Left)
                  Positioned(
                    top: AppDimensions.sm,
                    left: AppDimensions.sm,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppDimensions.sm,
                        vertical: AppDimensions.xs,
                      ),
                      decoration: BoxDecoration(
                        color: costume.isAvailable
                            ? context.appPalette.statusActiveRental.withValues(
                                alpha: 0.9,
                              )
                            : context.appPalette.textMuted.withValues(
                                alpha: 0.9,
                              ),
                        borderRadius: BorderRadius.circular(
                          AppDimensions.radiusRound,
                        ),
                      ),
                      child: Text(
                        costume.isAvailable ? 'Available' : 'Rented Out',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: context.appPalette.textLight,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Card Body (Equal padding & consistent height layout)
            Padding(
              padding: const EdgeInsets.all(AppDimensions.sm + 2),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Costume Name
                  Text(
                    costume.costumeName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.appTypography.heading3.copyWith(
                      fontSize: 13,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 2),

                  // Category subtitle
                  Text(
                    costume.categoryId.replaceAll('_', ' ').toUpperCase(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.appTypography.caption.copyWith(
                      fontSize: 10,
                      fontWeight: FontWeight.w500,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ),
                  const SizedBox(height: 4),

                  // Price
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(
                        CurrencyFormatter.formatCompact(costume.rentalPrice),
                        style: context.appTypography.price.copyWith(
                          fontSize: 14,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                      ),
                      const SizedBox(width: 2),
                      Text(
                        '/day',
                        style: TextStyle(
                          fontSize: 11,
                          color: Theme.of(
                            context,
                          ).colorScheme.onSurface.withValues(alpha: 0.72),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
