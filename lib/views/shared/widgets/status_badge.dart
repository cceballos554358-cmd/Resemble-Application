import 'package:flutter/material.dart';
import '../../../theme/colors.dart';
import '../../../theme/dimensions.dart';
import '../../../utils/constants.dart';

class StatusBadge extends StatelessWidget {
  final String status;
  final bool isPayment;

  const StatusBadge({super.key, required this.status, this.isPayment = false});

  @override
  Widget build(BuildContext context) {
    Color bg;
    Color text;
    String label;

    if (isPayment) {
      label = PaymentStatus.getLabel(status);
      switch (status) {
        case PaymentStatus.paid:
          bg = context.appPalette.paymentPaid.withValues(alpha: 0.12);
          text = context.appPalette.paymentPaid;
          break;
        case PaymentStatus.pending:
          bg = context.appPalette.paymentPending.withValues(alpha: 0.12);
          text = context.appPalette.paymentPending;
          break;
        case PaymentStatus.failed:
          bg = context.appPalette.paymentFailed.withValues(alpha: 0.12);
          text = context.appPalette.paymentFailed;
          break;
        case PaymentStatus.refunded:
          bg = context.appPalette.paymentRefunded.withValues(alpha: 0.12);
          text = context.appPalette.paymentRefunded;
          break;
        default:
          bg = context.appPalette.border;
          text = context.appPalette.textSecondary;
      }
    } else {
      label = ReservationStatus.getLabel(status);
      switch (status) {
        case ReservationStatus.pending:
          bg = context.appPalette.statusPending.withValues(alpha: 0.12);
          text = context.appPalette.statusPending;
          break;
        case ReservationStatus.approved:
          bg = context.appPalette.statusApproved.withValues(alpha: 0.12);
          text = context.appPalette.statusApproved;
          break;
        case ReservationStatus.readyForPickup:
          bg = context.appPalette.statusReadyForPickup.withValues(alpha: 0.12);
          text = context.appPalette.statusReadyForPickup;
          break;
        case ReservationStatus.activeRental:
          bg = context.appPalette.statusActiveRental.withValues(alpha: 0.12);
          text = context.appPalette.statusActiveRental;
          break;
        case ReservationStatus.returned:
          bg = context.appPalette.statusReturned.withValues(alpha: 0.12);
          text = context.appPalette.statusReturned;
          break;
        case ReservationStatus.rejected:
          bg = context.appPalette.statusRejected.withValues(alpha: 0.12);
          text = context.appPalette.statusRejected;
          break;
        case ReservationStatus.cancelled:
        default:
          bg = context.appPalette.statusCancelled.withValues(alpha: 0.12);
          text = context.appPalette.statusCancelled;
      }
    }

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppDimensions.sm + 2,
        vertical: AppDimensions.xs,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppDimensions.radiusRound),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: text,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
