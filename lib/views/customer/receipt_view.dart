import 'package:flutter/material.dart';
import '../../models/business_model.dart';
import '../../models/reservation_model.dart';
import '../../repositories/business_repository.dart';
import '../../theme/colors.dart';
import '../../theme/dimensions.dart';
import '../../theme/typography.dart';
import '../../utils/constants.dart';
import '../../utils/currency_formatter.dart';
import '../../utils/date_helpers.dart';
import '../shared/widgets/status_badge.dart';

class ReceiptView extends StatelessWidget {
  final ReservationModel booking;

  const ReceiptView({super.key, required this.booking});

  String _formatPaymentMethod(String method) {
    switch (method.toLowerCase()) {
      case 'cash':
        return 'Cash (Walk-in)';
      case 'gcash':
        return 'GCash';
      case 'maribank':
        return 'Maribank';
      case 'cod':
        return 'Cash on Delivery';
      default:
        return method.isEmpty ? 'Cash (Walk-in)' : method;
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.appPalette;
    final typography = context.appTypography;
    final paid =
        booking.amountPaid ??
        (booking.isFullyPaid ? booking.totalAmount : 0.0);
    final remainingBalance = (booking.totalAmount - paid).clamp(
      0.0,
      double.infinity,
    );
    final reference =
        (booking.paymentReferenceNumber != null &&
            booking.paymentReferenceNumber!.trim().isNotEmpty)
        ? booking.paymentReferenceNumber!.trim()
        : booking.reservationId;

    return Scaffold(
      backgroundColor: palette.background,
      appBar: AppBar(title: const Text('Rental Receipt'), centerTitle: true),
      body: FutureBuilder<BusinessModel?>(
        future: BusinessRepository().getBusinessById(booking.businessId),
        builder: (context, snapshot) {
          final businessName =
              (snapshot.data?.businessName.trim().isNotEmpty == true)
              ? snapshot.data!.businessName.trim()
              : 'Resemble Boutique';

          return SingleChildScrollView(
            padding: const EdgeInsets.all(AppDimensions.md),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(AppDimensions.lg),
              decoration: BoxDecoration(
                color: palette.card,
                borderRadius: BorderRadius.circular(AppDimensions.radiusLg),
                border: Border.all(color: palette.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            businessName,
                            style: typography.heading2.copyWith(
                              color: palette.primary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Official Walk-in Rental Receipt',
                            style: typography.caption,
                          ),
                        ],
                      ),
                      StatusBadge(
                        status: booking.paymentStatus,
                        isPayment: true,
                      ),
                    ],
                  ),
                  const SizedBox(height: AppDimensions.md),
                  Divider(color: palette.border),
                  const SizedBox(height: AppDimensions.md),

                  _ReceiptRow(
                    label: 'Reference Number',
                    value: reference,
                    isEmphasized: true,
                  ),
                  _ReceiptRow(
                    label: 'Customer Name',
                    value: booking.customerName,
                  ),
                  _ReceiptRow(label: 'Business Name', value: businessName),
                  const SizedBox(height: AppDimensions.sm),
                  Divider(color: palette.border),
                  const SizedBox(height: AppDimensions.sm),

                  Text('Costume Details', style: typography.heading3),
                  const SizedBox(height: AppDimensions.xs),
                  _ReceiptRow(label: 'Costume', value: booking.costumeName),
                  _ReceiptRow(
                    label: 'Size & Quantity',
                    value: '${booking.selectedSize} • Qty ${booking.quantity}',
                  ),
                  _ReceiptRow(
                    label: 'Rental Date',
                    value: DateHelpers.formatShort(booking.pickupDate),
                  ),
                  _ReceiptRow(
                    label: 'Return Date',
                    value: DateHelpers.formatShort(booking.returnDate),
                  ),
                  _ReceiptRow(
                    label: 'Rental Duration',
                    value:
                        '${booking.rentalDuration} ${booking.rentalDuration == 1 ? 'day' : 'days'}',
                  ),
                  const SizedBox(height: AppDimensions.sm),
                  Divider(color: palette.border),
                  const SizedBox(height: AppDimensions.sm),

                  Text('Payment Summary', style: typography.heading3),
                  const SizedBox(height: AppDimensions.xs),
                  _ReceiptRow(
                    label: 'Payment Method',
                    value: _formatPaymentMethod(booking.paymentMethod),
                  ),
                  _ReceiptRow(
                    label: 'Payment Status',
                    value: PaymentStatus.getLabel(booking.paymentStatus),
                  ),
                  _ReceiptRow(
                    label: 'Date of Payment',
                    value: DateHelpers.formatDateTime(booking.updatedAt),
                  ),
                  const SizedBox(height: AppDimensions.sm),
                  _ReceiptRow(
                    label: 'Rental Fee',
                    value: CurrencyFormatter.format(booking.rentalFee),
                  ),
                  if (booking.additionalFees > 0)
                    _ReceiptRow(
                      label: 'Additional Fees',
                      value: CurrencyFormatter.format(booking.additionalFees),
                    ),
                  if (booking.refundableDeposit > 0)
                    _ReceiptRow(
                      label: 'Security Deposit',
                      value: CurrencyFormatter.format(
                        booking.refundableDeposit,
                      ),
                    ),
                  const SizedBox(height: AppDimensions.xs),
                  Divider(color: palette.border),
                  const SizedBox(height: AppDimensions.xs),
                  _ReceiptRow(
                    label: 'Total Rental Amount',
                    value: CurrencyFormatter.format(booking.totalAmount),
                    isEmphasized: true,
                  ),
                  _ReceiptRow(
                    label: 'Amount Paid',
                    value: CurrencyFormatter.format(paid),
                    valueColor: palette.successText,
                    isEmphasized: true,
                  ),
                  if (remainingBalance > 0.01)
                    _ReceiptRow(
                      label: 'Remaining Balance',
                      value: CurrencyFormatter.format(remainingBalance),
                      valueColor: palette.statusPending,
                      isEmphasized: true,
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _ReceiptRow extends StatelessWidget {
  final String label;
  final String value;
  final bool isEmphasized;
  final Color? valueColor;

  const _ReceiptRow({
    required this.label,
    required this.value,
    this.isEmphasized = false,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.appPalette;
    final typography = context.appTypography;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            flex: 2,
            child: Text(
              label,
              style: typography.caption.copyWith(color: palette.textSecondary),
            ),
          ),
          const SizedBox(width: AppDimensions.sm),
          Expanded(
            flex: 3,
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: typography.body.copyWith(
                fontSize: 13,
                color: valueColor ?? palette.textPrimary,
                fontWeight: isEmphasized ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
