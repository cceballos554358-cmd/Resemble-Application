import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/reservation_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/inventory_provider.dart';
import '../../theme/colors.dart';
import '../../theme/dimensions.dart';
import '../../theme/typography.dart';
import '../../utils/constants.dart';
import '../../utils/currency_formatter.dart';
import '../../utils/date_helpers.dart';
import '../shared/widgets/empty_state.dart';
import '../shared/widgets/status_badge.dart';

class ReservationsView extends StatefulWidget {
  const ReservationsView({super.key});

  @override
  State<ReservationsView> createState() => _ReservationsViewState();
}

class _ReservationsViewState extends State<ReservationsView> {
  String _selectedFilter = 'all';
  final Set<String> _updatingReservationIds = {};

  @override
  Widget build(BuildContext context) {
    final inventoryProv = Provider.of<InventoryProvider>(context);
    final allReservations = inventoryProv.businessReservations;

    final filtered = switch (_selectedFilter) {
      'all' => allReservations,
      'approvedOrReady' =>
        allReservations
            .where(
              (r) =>
                  r.reservationStatus == ReservationStatus.approved ||
                  r.reservationStatus == ReservationStatus.readyForPickup,
            )
            .toList(),
      'dateChanges' =>
        allReservations.where((r) => r.hasPendingDateChange).toList(),
      _ =>
        allReservations
            .where((r) => r.reservationStatus == _selectedFilter)
            .toList(),
    };

    return Scaffold(
      backgroundColor: context.appPalette.background,
      appBar: AppBar(title: const Text('Rental Requests & Bookings')),
      body: Column(
        children: [
          // Filter Tabs
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(
              horizontal: AppDimensions.lg,
              vertical: AppDimensions.sm,
            ),
            child: Row(
              children: [
                _buildFilterChip('all', 'All (${allReservations.length})'),
                _buildFilterChip(
                  ReservationStatus.pending,
                  'Pending (${inventoryProv.pendingReservations.length})',
                ),
                _buildFilterChip(
                  'dateChanges',
                  'Date Changes (${inventoryProv.pendingDateChangeRequests.length})',
                ),
                _buildFilterChip(
                  'approvedOrReady',
                  'Approved / Ready (${inventoryProv.approvedReservations.length})',
                ),
                _buildFilterChip(
                  ReservationStatus.activeRental,
                  'Active (${inventoryProv.activeRentals.length})',
                ),
                _buildFilterChip(ReservationStatus.returned, 'Returned'),
                _buildFilterChip(
                  ReservationStatus.rejected,
                  'Rejected (${allReservations.where((r) => r.reservationStatus == ReservationStatus.rejected).length})',
                ),
                _buildFilterChip(
                  ReservationStatus.cancelled,
                  'Cancelled (${allReservations.where((r) => r.reservationStatus == ReservationStatus.cancelled).length})',
                ),
              ],
            ),
          ),

          // Reservations List
          Expanded(
            child: inventoryProv.isLoading
                ? const Center(child: CircularProgressIndicator())
                : filtered.isEmpty
                ? const EmptyState(
                    icon: Icons.assignment_outlined,
                    title: 'No Reservations in Queue',
                    message:
                        'Customer reservation requests will appear here for review and dispatching.',
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(AppDimensions.lg),
                    itemCount: filtered.length,
                    separatorBuilder: (_, __) =>
                        const SizedBox(height: AppDimensions.md),
                    itemBuilder: (context, index) {
                      final res = filtered[index];
                      return _buildReservationCard(context, res, inventoryProv);
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String statusKey, String label) {
    final isSelected = _selectedFilter == statusKey;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.only(right: AppDimensions.sm),
      child: ChoiceChip(
        label: Text(label),
        selected: isSelected,
        selectedColor: isDark
            ? context.appPalette.accentPressed
            : context.appPalette.primary,
        labelStyle: TextStyle(
          color: isSelected
              ? context.appPalette.textLight
              : context.appPalette.textPrimary,
          fontSize: 12,
          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
        ),
        onSelected: (val) {
          if (val) setState(() => _selectedFilter = statusKey);
        },
      ),
    );
  }

  Widget _buildReservationCard(
    BuildContext context,
    ReservationModel res,
    InventoryProvider inventoryProv,
  ) {
    return Container(
      padding: const EdgeInsets.all(AppDimensions.lg),
      decoration: BoxDecoration(
        color: context.appPalette.card,
        borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
        border: Border.all(color: context.appPalette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header: Costume name and status
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  res.costumeName,
                  style: context.appTypography.heading3,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              StatusBadge(status: res.reservationStatus),
            ],
          ),
          const SizedBox(height: 2),

          // Customer info
          Text(
            'Customer: ${res.customerName} (${res.customerEmail})',
            style: context.appTypography.caption.copyWith(
              color: context.appPalette.textPrimary,
            ),
          ),
          const SizedBox(height: AppDimensions.sm),
          const Divider(height: 1),
          const SizedBox(height: AppDimensions.sm),

          // Period & Fee
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Pickup: ${DateHelpers.formatShort(res.pickupDate)}',
                style: context.appTypography.caption,
              ),
              Text(
                'Return: ${DateHelpers.formatShort(res.returnDate)}',
                style: context.appTypography.caption,
              ),
            ],
          ),
          const SizedBox(height: AppDimensions.xs),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Size: ${res.selectedSize} • ${res.quantity} unit(s)',
                style: context.appTypography.caption,
              ),
              Text(
                CurrencyFormatter.format(res.totalAmount),
                style: context.appTypography.price.copyWith(fontSize: 15),
              ),
            ],
          ),
          const SizedBox(height: AppDimensions.md),
          _buildPaymentSection(context, res, inventoryProv),
          if (res.hasPendingDateChange) ...[
            const SizedBox(height: AppDimensions.md),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(AppDimensions.md),
              decoration: BoxDecoration(
                color: context.appPalette.primarySubtle,
                borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
                border: Border.all(color: context.appPalette.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Pending Date Change Request',
                    style: context.appTypography.heading3.copyWith(
                      fontSize: 13,
                      color: context.appPalette.primary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Original: ${DateHelpers.formatShort(res.pickupDate)} – ${DateHelpers.formatShort(res.returnDate)} (${CurrencyFormatter.format(res.totalAmount)})',
                    style: context.appTypography.caption,
                  ),
                  Text(
                    'Requested: ${DateHelpers.formatShort(res.requestedPickupDate!)} – ${DateHelpers.formatShort(res.requestedReturnDate!)} (${CurrencyFormatter.format(res.requestedTotalAmount ?? res.totalAmount)})',
                    style: context.appTypography.caption.copyWith(
                      color: context.appPalette.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: AppDimensions.sm),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      OutlinedButton(
                        onPressed: _isUpdating(res.reservationId)
                            ? null
                            : () => _confirmAndRunAction(
                                reservationId: res.reservationId,
                                title: 'Decline date change?',
                                message:
                                    'Original rental dates and price will remain active.',
                                confirmLabel: 'Decline',
                                successMessage: 'Date change declined.',
                                action: () => inventoryProv.declineDateChange(
                                  res.reservationId,
                                ),
                              ),
                        child: const Text('Decline'),
                      ),
                      const SizedBox(width: AppDimensions.sm),
                      ElevatedButton(
                        onPressed: _isUpdating(res.reservationId)
                            ? null
                            : () => _confirmAndRunAction(
                                reservationId: res.reservationId,
                                title: 'Approve date change?',
                                message:
                                    'Booking dates and total amount will update to the requested dates.',
                                confirmLabel: 'Approve Dates',
                                successMessage: 'Date change approved.',
                                action: () => inventoryProv.approveDateChange(
                                  res.reservationId,
                                ),
                              ),
                        child: const Text('Approve Dates'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: AppDimensions.md),

          // Actions Row based on controlled lifecycle transitions (Section 10)
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              // Pending: Approve or Reject
              if (res.reservationStatus == ReservationStatus.pending) ...[
                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: context.appPalette.statusRejected,
                    side: BorderSide(color: context.appPalette.statusRejected),
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppDimensions.md,
                      vertical: 4,
                    ),
                  ),
                  onPressed: _isUpdating(res.reservationId)
                      ? null
                      : () => _confirmAndRunAction(
                          reservationId: res.reservationId,
                          title: 'Reject reservation?',
                          message:
                              'This request will be rejected and the customer will see the updated status.',
                          confirmLabel: 'Reject',
                          successMessage: 'Reservation rejected.',
                          action: () => inventoryProv.rejectReservation(
                            res.reservationId,
                          ),
                        ),
                  child: const Text('Reject'),
                ),
                const SizedBox(width: AppDimensions.sm),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: context.appPalette.statusApproved,
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppDimensions.md,
                      vertical: 4,
                    ),
                  ),
                  onPressed: _isUpdating(res.reservationId)
                      ? null
                      : () => _confirmAndRunAction(
                          reservationId: res.reservationId,
                          title: 'Approve reservation?',
                          message:
                              'The customer will see the approved status in My Bookings.',
                          confirmLabel: 'Approve',
                          successMessage: 'Reservation approved.',
                          action: () => inventoryProv.approveReservation(
                            res.reservationId,
                          ),
                        ),
                  child: const Text('Approve'),
                ),
              ],

              // Approved: Mark Ready for Pickup
              if (res.reservationStatus == ReservationStatus.approved) ...[
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: context.appPalette.statusReadyForPickup,
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppDimensions.md,
                      vertical: 4,
                    ),
                  ),
                  onPressed: _isUpdating(res.reservationId)
                      ? null
                      : () => _confirmAndRunAction(
                          reservationId: res.reservationId,
                          title: 'Mark ready for pickup?',
                          message:
                              'The customer will see that the rental is ready in My Bookings.',
                          confirmLabel: 'Mark Ready',
                          successMessage:
                              'Reservation marked ready for pickup.',
                          action: () => inventoryProv.markReadyForPickup(
                            res.reservationId,
                          ),
                        ),
                  child: const Text('Mark Ready for Pickup'),
                ),
              ],

              // Ready for Pickup: Hand over / Activate Rental
              if (res.reservationStatus ==
                  ReservationStatus.readyForPickup) ...[
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: context.appPalette.statusActiveRental,
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppDimensions.md,
                      vertical: 4,
                    ),
                  ),
                  onPressed: _isUpdating(res.reservationId)
                      ? null
                      : () => _confirmAndRunAction(
                          reservationId: res.reservationId,
                          title: 'Confirm customer pickup?',
                          message:
                              'Confirming pickup starts the rental and deducts its quantity from available stock.',
                          confirmLabel: 'Confirm Pickup',
                          successMessage: 'Pickup confirmed; rental is active.',
                          action: () => inventoryProv.markActiveRental(res),
                        ),
                  child: const Text('Confirm Pickup (Active)'),
                ),
              ],

              // Active Rental: Process Return
              if (res.reservationStatus == ReservationStatus.activeRental) ...[
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: context.appPalette.primary,
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppDimensions.md,
                      vertical: 4,
                    ),
                  ),
                  onPressed: _isUpdating(res.reservationId)
                      ? null
                      : () => _confirmAndRunAction(
                          reservationId: res.reservationId,
                          title: 'Process rental return?',
                          message:
                              'This will mark the rental returned and restore its quantity to available stock.',
                          confirmLabel: 'Process Return',
                          successMessage:
                              'Rental marked returned and stock restored.',
                          action: () => inventoryProv.markReturned(res),
                        ),
                  child: const Text('Process Return & Restock'),
                ),
              ],
            ],
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () => _showAuditLog(res, inventoryProv),
              icon: const Icon(Icons.history, size: 18),
              label: const Text('Owner audit log'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentSection(
    BuildContext context,
    ReservationModel reservation,
    InventoryProvider inventoryProvider,
  ) {
    const payableStatuses = [
      ReservationStatus.approved,
      ReservationStatus.readyForPickup,
      ReservationStatus.activeRental,
      ReservationStatus.returned,
    ];
    final reservationIsPayable = payableStatuses.contains(
      reservation.reservationStatus,
    );
    final remainingBalance =
        reservation.totalAmount -
        (reservation.amountPaid ?? 0) -
        (reservation.balanceCollected ?? 0);
    final isBalanceCollection =
        reservation.paymentStatus == PaymentStatus.depositPaid &&
        remainingBalance > 0.01 &&
        reservation.balanceCollected == null;
    final isCashAwaitingCollection =
        reservation.paymentStatus == PaymentStatus.unpaid &&
        reservation.paymentMethod == PaymentMethods.cash &&
        reservation.amountPaid == null &&
        reservation.balanceCollected == null &&
        remainingBalance > 0.01;
    final canRecordPayment =
        reservationIsPayable && (isBalanceCollection || isCashAwaitingCollection);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppDimensions.md),
      decoration: BoxDecoration(
        color: context.appPalette.primarySubtle,
        borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
        border: Border.all(color: context.appPalette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Payment', style: context.appTypography.heading3),
              StatusBadge(status: reservation.paymentStatus, isPayment: true),
            ],
          ),
          const SizedBox(height: AppDimensions.xs),
          Text('Method: ${reservation.paymentMethod}'),
          if (reservation.amountPaid != null)
            Text(
              'Recorded: ${CurrencyFormatter.format(reservation.amountPaid!)}',
            ),
          if (reservation.balanceCollected != null)
            Text(
              'Balance collected: ${CurrencyFormatter.format(reservation.balanceCollected!)}',
            ),
          if (remainingBalance > 0.01)
            Text('Amount due: ${CurrencyFormatter.format(remainingBalance)}'),
          if (reservation.paymentReferenceNumber?.isNotEmpty == true)
            Text('Reference: ${reservation.paymentReferenceNumber}'),
          if (reservation.hasPendingProof) ...[
            const SizedBox(height: AppDimensions.sm),
            OutlinedButton.icon(
              onPressed: () => _showPaymentProof(reservation.paymentProofUrl!),
              icon: const Icon(Icons.receipt_long_outlined),
              label: const Text('View payment proof'),
            ),
          ],
          if (canRecordPayment) ...[
            const SizedBox(height: AppDimensions.sm),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _isUpdating(reservation.reservationId)
                    ? null
                    : () => _recordPayment(
                        reservation,
                        inventoryProvider,
                        isBalanceCollection: isBalanceCollection,
                      ),
                icon: const Icon(Icons.payments_outlined),
                label: Text(
                  isBalanceCollection
                      ? 'Record remaining balance'
                      : 'Record cash received',
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _showPaymentProof(String proofUrl) async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Payment proof'),
        content: SizedBox(
          width: 360,
          child: Image.network(
            proofUrl,
            fit: BoxFit.contain,
            errorBuilder: (_, _, _) =>
                const Text('The payment proof image could not be loaded.'),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Future<void> _recordPayment(
    ReservationModel reservation,
    InventoryProvider inventoryProvider, {
    required bool isBalanceCollection,
  }) async {
    final amountDue =
        reservation.totalAmount -
        (reservation.amountPaid ?? 0) -
        (reservation.balanceCollected ?? 0);
    if (!amountDue.isFinite || amountDue <= 0.01) return;
    final cashTendered = await showDialog<double>(
      context: context,
      builder: (dialogContext) => _RecordPaymentDialog(
        amountDue: amountDue,
        isBalanceCollection: isBalanceCollection,
      ),
    );
    if (cashTendered == null || !mounted) return;

    final user = context.read<AuthProvider>().currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please sign in again to record payment.'),
        ),
      );
      return;
    }

    await _confirmAndRunAction(
      reservationId: reservation.reservationId,
      title: 'Confirm payment record?',
      message:
          'Amount due: ${CurrencyFormatter.format(amountDue)}\n'
          'Cash tendered: ${CurrencyFormatter.format(cashTendered)}\n'
          'Change: ${CurrencyFormatter.format((cashTendered - amountDue).clamp(0.0, double.infinity))}',
      confirmLabel: 'Record Payment',
      successMessage: 'Payment recorded.',
      action: () => inventoryProvider.confirmPaymentReceived(
        reservationId: reservation.reservationId,
        amountCollected: amountDue,
        cashTendered: cashTendered,
        actorId: user.userId,
        actorName: user.fullName,
        isBalanceCollection: isBalanceCollection,
      ),
    );
  }

  Future<void> _showAuditLog(
    ReservationModel reservation,
    InventoryProvider inventoryProvider,
  ) async {
    try {
      final entries = await inventoryProvider.getAuditLog(
        reservation.reservationId,
      );
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Owner audit log'),
          content: SizedBox(
            width: double.maxFinite,
            child: entries.isEmpty
                ? const Text('No owner actions have been recorded yet.')
                : ListView.separated(
                    shrinkWrap: true,
                    itemCount: entries.length,
                    separatorBuilder: (_, _) => const Divider(),
                    itemBuilder: (_, index) {
                      final entry = entries[index];
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(entry.action.replaceAll('_', ' ')),
                        subtitle: Text(
                          '${entry.actorName} · ${entry.actorId}\n'
                          '${DateHelpers.formatDateTime(entry.timestamp)}'
                          '${entry.details.isEmpty ? '' : '\n${entry.details}'}',
                        ),
                        isThreeLine: entry.details.isNotEmpty,
                      );
                    },
                  ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Close'),
            ),
          ],
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not load the owner audit log: $error')),
      );
    }
  }

  bool _isUpdating(String reservationId) =>
      _updatingReservationIds.contains(reservationId);

  Future<void> _confirmAndRunAction({
    required String reservationId,
    required String title,
    required String message,
    required String confirmLabel,
    required String successMessage,
    required Future<void> Function() action,
  }) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(confirmLabel),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _updatingReservationIds.add(reservationId));
    try {
      await action();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(successMessage),
          backgroundColor: context.appPalette.statusActiveRental,
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Could not update reservation: ${error.toString().replaceAll('Exception: ', '')}',
          ),
          backgroundColor: context.appPalette.statusRejected,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _updatingReservationIds.remove(reservationId));
      }
    }
  }
}

class _RecordPaymentDialog extends StatefulWidget {
  final double amountDue;
  final bool isBalanceCollection;

  const _RecordPaymentDialog({
    required this.amountDue,
    required this.isBalanceCollection,
  });

  @override
  State<_RecordPaymentDialog> createState() => _RecordPaymentDialogState();
}

class _RecordPaymentDialogState extends State<_RecordPaymentDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _tenderedController;

  @override
  void initState() {
    super.initState();
    _tenderedController = TextEditingController(
      text: widget.amountDue.toStringAsFixed(2),
    );
  }

  @override
  void dispose() {
    _tenderedController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final entered = double.tryParse(_tenderedController.text.trim()) ?? 0;
    final change = (entered - widget.amountDue).clamp(0.0, double.infinity);

    return AlertDialog(
      title: Text(
        widget.isBalanceCollection
            ? 'Record remaining balance'
            : 'Record payment',
      ),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Amount due: ${CurrencyFormatter.format(widget.amountDue)}'),
            const SizedBox(height: AppDimensions.sm),
            TextFormField(
              controller: _tenderedController,
              autofocus: true,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(
                labelText: 'Cash tendered',
                prefixText: '₱ ',
              ),
              onChanged: (_) => setState(() {}),
              validator: (value) {
                final parsed = double.tryParse(value?.trim() ?? '');
                if (parsed == null || !parsed.isFinite || parsed <= 0) {
                  return 'Enter a cash amount greater than zero.';
                }
                if (parsed + 0.01 < widget.amountDue) {
                  return 'Cash tendered must cover the amount due.';
                }
                return null;
              },
            ),
            const SizedBox(height: AppDimensions.sm),
            Text('Change: ${CurrencyFormatter.format(change)}'),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () {
            if (_formKey.currentState?.validate() != true) return;
            final value = double.tryParse(_tenderedController.text.trim());
            if (value != null) Navigator.pop(context, value);
          },
          child: const Text('Continue'),
        ),
      ],
    );
  }
}
