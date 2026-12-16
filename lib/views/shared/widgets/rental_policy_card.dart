import 'package:flutter/material.dart';
import '../../../theme/colors.dart';
import '../../../theme/dimensions.dart';
import '../../../theme/typography.dart';
import '../../../utils/constants.dart';
import '../../../utils/currency_formatter.dart';

/// Shared theme-aware Rental Policy summary used on costume details,
/// reservation review, and booking date-change screens.
class RentalPolicyCard extends StatelessWidget {
  final String? costumePolicy;
  final bool compact;

  const RentalPolicyCard({
    super.key,
    this.costumePolicy,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.appPalette;
    final typography = context.appTypography;
    final hasCustomPolicy =
        costumePolicy != null && costumePolicy!.trim().isNotEmpty;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(compact ? AppDimensions.md : AppDimensions.lg),
      decoration: BoxDecoration(
        color: palette.card,
        borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
        border: Border.all(color: palette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.policy_outlined,
                color: palette.primary,
                size: compact ? 18 : 20,
              ),
              const SizedBox(width: AppDimensions.sm),
              Text(
                'Rental Policy',
                style: typography.heading3.copyWith(fontSize: compact ? 14 : 16),
              ),
            ],
          ),
          if (hasCustomPolicy) ...[
            const SizedBox(height: AppDimensions.sm),
            Text(
              costumePolicy!.trim(),
              style: typography.bodySecondary.copyWith(fontSize: 13),
            ),
          ],
          const SizedBox(height: AppDimensions.sm),
          _PolicyPoint(
            label: 'Counting rental days:',
            text:
                'Days are counted from pickup date to return date (minimum 1 day; same-day pickup and return counts as 1 day).',
            compact: compact,
          ),
          const SizedBox(height: AppDimensions.xs),
          _PolicyPoint(
            label: 'Editing dates vs. approval:',
            text:
                'Edit pickup and return dates freely before submitting. Once confirmed (Approved or Ready for Pickup), date changes require a Request date change submission at least ${AppConstants.dateChangeCutoffHours} hours before pickup and boutique approval; original dates and price stay in effect until approved.',
            compact: compact,
          ),
          const SizedBox(height: AppDimensions.xs),
          _PolicyPoint(
            label: 'Late returns:',
            text:
                'A ${AppConstants.lateReturnGraceHours}-hour grace period applies after the return deadline. Returns past the grace period incur ${AppConstants.lateReturnDailyFeeMultiplier.toStringAsFixed(0)}x the daily rental rate per late day.',
            compact: compact,
          ),
          const SizedBox(height: AppDimensions.xs),
          _PolicyPoint(
            label: 'Fees, deposit & refunds:',
            text:
                'Total includes Daily Rate × Days × Quantity + ${CurrencyFormatter.format(AppConstants.defaultCleaningFee)} cleaning fee + ${CurrencyFormatter.format(AppConstants.defaultRefundableDeposit)} refundable deposit (refunded upon return inspection). Paid bookings cancelled or shortened at least ${AppConstants.dateChangeCutoffHours} hours before pickup receive a full rental fee and deposit refund; inside ${AppConstants.dateChangeCutoffHours} hours, the deposit remains refundable upon inspection while the cleaning fee is non-refundable once prepared. Date changes are separate from cancellations and late returns.',
            compact: compact,
          ),
        ],
      ),
    );
  }
}

class _PolicyPoint extends StatelessWidget {
  final String label;
  final String text;
  final bool compact;

  const _PolicyPoint({
    required this.label,
    required this.text,
    required this.compact,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.appPalette;
    final fontSize = compact ? 12.0 : 12.5;
    return RichText(
      text: TextSpan(
        style: TextStyle(
          fontSize: fontSize,
          height: 1.45,
          color: palette.textSecondary,
        ),
        children: [
          TextSpan(
            text: '• $label ',
            style: TextStyle(
              fontWeight: FontWeight.w600,
              color: palette.textPrimary,
            ),
          ),
          TextSpan(text: text),
        ],
      ),
    );
  }
}
