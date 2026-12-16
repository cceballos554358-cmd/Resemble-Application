import 'package:flutter/material.dart';
import '../../../theme/colors.dart';
import '../../../theme/dimensions.dart';
import 'motion_widgets.dart';

class CategoryChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const CategoryChip({
    super.key,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final selectedColor = isDark
        ? context.appPalette.accentPressed
        : context.appPalette.primary;
    final unselectedColor = context.appPalette.primarySubtle;
    final unselectedTextColor = context.appPalette.textSecondary;

    return PressableScale(
      onTap: onTap,
      enforceMinHitTarget: true,
      pressedScale: 0.96,
      child: Center(
        child: AnimatedContainer(
          duration: AppMotion.duration(
            context,
            const Duration(milliseconds: 220),
          ),
          curve: AppMotion.ease,
          constraints: const BoxConstraints(minHeight: 44),
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(
            horizontal: AppDimensions.lg,
            vertical: AppDimensions.sm,
          ),
          decoration: BoxDecoration(
            color: isSelected ? selectedColor : unselectedColor,
            borderRadius: BorderRadius.circular(AppDimensions.radiusRound),
            border: Border.all(
              color: isSelected
                  ? selectedColor
                  : Theme.of(context).colorScheme.outline,
              width: 1.0,
            ),
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: selectedColor.withValues(alpha: 0.25),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
              color: isSelected
                  ? context.appPalette.textLight
                  : unselectedTextColor,
            ),
          ),
        ),
      ),
    );
  }
}
