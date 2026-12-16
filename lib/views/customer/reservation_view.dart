import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import '../../models/costume_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/reservation_provider.dart';
import '../../providers/store_settings_provider.dart';
import '../../services/cloudinary_service.dart';
import '../../services/reservation_service.dart';
import '../../repositories/store_settings_repository.dart';
import '../../theme/colors.dart';
import '../../theme/dimensions.dart';
import '../../theme/typography.dart';
import '../../utils/constants.dart';
import '../../utils/currency_formatter.dart';
import '../../utils/date_helpers.dart';
import '../shared/widgets/rental_policy_card.dart';
import 'bookings_view.dart';

class ReservationView extends StatefulWidget {
  final CostumeModel costume;
  final String initialSize;

  const ReservationView({
    super.key,
    required this.costume,
    this.initialSize = 'Standard',
  });

  @override
  State<ReservationView> createState() => _ReservationViewState();
}

class _ReservationViewState extends State<ReservationView> {
  final ReservationService _reservationService = ReservationService();
  late String _selectedSize;
  int _quantity = 1;
  late final DateTime _initialPickupDate;
  late final DateTime _initialReturnDate;
  DateTime _pickupDate = DateTime.now().add(const Duration(days: 1));
  DateTime _returnDate = DateTime.now().add(const Duration(days: 3));
  final String _reservationRequestId = const Uuid().v4();

  AvailabilityCheckResult? _availability;
  bool _isCheckingAvailability = false;
  final String _fulfillmentType = FulfillmentType.storePickup;
  String _selectedPaymentMethod = PaymentMethods.cash;

  @override
  void initState() {
    super.initState();
    _selectedSize = widget.initialSize;
    _initialPickupDate = _pickupDate;
    _initialReturnDate = _returnDate;
    _checkLiveAvailability();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<StoreSettingsProvider>().bindBusiness(
          widget.costume.businessId,
        );
      }
    });
  }

  @override
  void dispose() {
    super.dispose();
  }

  Future<void> _checkLiveAvailability() async {
    setState(() => _isCheckingAvailability = true);
    try {
      final result = await _reservationService.checkDateAvailability(
        costumeId: widget.costume.costumeId,
        pickupDate: _pickupDate,
        returnDate: _returnDate,
        requestedQuantity: _quantity,
        totalQuantity: widget.costume.totalQuantity,
        selectedSize: _selectedSize,
      );
      if (mounted) {
        setState(() {
          _availability = result;
          _isCheckingAvailability = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _isCheckingAvailability = false);
      }
    }
  }

  Future<void> _selectPickupDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _pickupDate,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 180)),
    );
    if (picked != null) {
      setState(() {
        _pickupDate = picked;
        if (_returnDate.isBefore(_pickupDate)) {
          _returnDate = _pickupDate.add(const Duration(days: 1));
        }
      });
      _checkLiveAvailability();
    }
  }

  Future<void> _selectReturnDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _returnDate.isBefore(_pickupDate)
          ? _pickupDate.add(const Duration(days: 1))
          : _returnDate,
      firstDate: _pickupDate,
      lastDate: DateTime.now().add(const Duration(days: 180)),
    );
    if (picked != null) {
      setState(() {
        _returnDate = picked;
      });
      _checkLiveAvailability();
    }
  }

  Future<void> _handleSubmitReservation() async {
    if (_selectedPaymentMethod != PaymentMethods.cash) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'GCash is currently unavailable. Please select Cash for walk-in payment.',
          ),
        ),
      );
      return;
    }

    final auth = Provider.of<AuthProvider>(context, listen: false);
    final user = auth.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Please log in first.')));
      return;
    }

    final resProv = Provider.of<ReservationProvider>(context, listen: false);
    final settings = context.read<StoreSettingsProvider>().settings;
    final now = DateTime.now();

    final res = await resProv.makeReservation(
      customer: user,
      costume: widget.costume,
      selectedSize: _selectedSize,
      quantity: _quantity,
      pickupDate: _pickupDate,
      returnDate: _returnDate,
      reservationId: _reservationRequestId,
      fulfillmentType: FulfillmentType.storePickup,
      deliveryFee: 0,
      paymentMethod: _selectedPaymentMethod,
      holdExpiresAt: StoreSettingsRepository.computeHoldExpiry(
        now: now,
        pickupDate: _pickupDate,
        paymentMethod: _selectedPaymentMethod,
        settings: settings,
      ),
    );

    if (mounted) {
      if (res != null) {
        // Success dialog
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (ctx) => AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppDimensions.radiusLg),
            ),
            title: Row(
              children: [
                Icon(
                  Icons.check_circle_rounded,
                  color: context.appPalette.statusActiveRental,
                  size: 28,
                ),
                const SizedBox(width: AppDimensions.sm),
                const Text('Reservation Placed!'),
              ],
            ),
            content: Text(
              'Your request for "${widget.costume.costumeName}" has been sent to the boutique. It is not confirmed until approved. Track its status in My Bookings.',
              style: context.appTypography.bodySecondary,
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(ctx); // Close dialog
                  Navigator.pop(context); // Pop ReservationView
                  Navigator.pop(context); // Pop DetailsView back to home
                },
                child: const Text('Back to Home'),
              ),
              ElevatedButton(
                onPressed: () {
                  Navigator.pop(ctx);
                  Navigator.of(context).pushReplacement(
                    MaterialPageRoute(builder: (_) => const BookingsView()),
                  );
                },
                child: const Text('View Bookings'),
              ),
            ],
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              resProv.errorMessage ?? 'Failed to submit reservation.',
            ),
            backgroundColor: context.appPalette.statusRejected,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final resProv = Provider.of<ReservationProvider>(context);
    const deliveryFee = 0.0;
    final durationDays = DateHelpers.calculateDays(_pickupDate, _returnDate);

    // Rental Fee = Daily Rental Price × Number of Rental Days × Quantity
    final rentalFee = widget.costume.rentalPrice * durationDays * _quantity;
    const cleaningFee = AppConstants.defaultCleaningFee;
    const refundableDeposit = AppConstants.defaultRefundableDeposit;
    final totalAmount = rentalFee + cleaningFee + refundableDeposit;

    return Scaffold(
      backgroundColor: context.appPalette.background,
      appBar: AppBar(title: const Text('Reservation Details')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppDimensions.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Selected Costume Summary Card
            Container(
              padding: const EdgeInsets.all(AppDimensions.md),
              decoration: BoxDecoration(
                color: context.appPalette.card,
                borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
                border: Border.all(color: context.appPalette.border),
              ),
              child: Row(
                children: [
                  Container(
                    width: 64,
                    height: 80,
                    decoration: BoxDecoration(
                      color: context.appPalette.primarySubtle,
                      borderRadius: BorderRadius.circular(
                        AppDimensions.radiusSm,
                      ),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: widget.costume.primaryImageUrl.isNotEmpty
                        ? Image.network(
                            CloudinaryService.getOptimizedCostumeUrl(
                              widget.costume.primaryImageUrl,
                            ),
                            fit: BoxFit.contain,
                            errorBuilder: (_, _, _) => Icon(
                              Icons.masks_rounded,
                              color: context.appPalette.primary,
                            ),
                          )
                        : Icon(
                            Icons.masks_rounded,
                            color: context.appPalette.primary,
                          ),
                  ),
                  const SizedBox(width: AppDimensions.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.costume.costumeName,
                          style: context.appTypography.heading3,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          widget.costume.categoryId
                              .replaceAll('_', ' ')
                              .toUpperCase(),
                          style: context.appTypography.caption.copyWith(
                            color: context.appPalette.primary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${CurrencyFormatter.format(widget.costume.rentalPrice)} / day',
                          style: context.appTypography.price,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppDimensions.xl),

            // Size Selection
            Text('Choose Size', style: context.appTypography.heading3),
            const SizedBox(height: AppDimensions.xs),
            Wrap(
              spacing: AppDimensions.sm,
              children: widget.costume.availableSizes.map((sz) {
                final isSelected = sz == _selectedSize;
                final isDark = Theme.of(context).brightness == Brightness.dark;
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
                    if (val) {
                      setState(() => _selectedSize = sz);
                      _checkLiveAvailability();
                    }
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: AppDimensions.lg),

            // Quantity Selector
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Quantity', style: context.appTypography.heading3),
                Container(
                  decoration: BoxDecoration(
                    color: context.appPalette.card,
                    borderRadius: BorderRadius.circular(
                      AppDimensions.radiusRound,
                    ),
                    border: Border.all(color: context.appPalette.border),
                  ),
                  child: Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.remove_rounded, size: 18),
                        onPressed: _quantity > 1
                            ? () {
                                setState(() => _quantity--);
                                _checkLiveAvailability();
                              }
                            : null,
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppDimensions.sm,
                        ),
                        child: Text(
                          '$_quantity',
                          style: context.appTypography.heading3,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.add_rounded, size: 18),
                        onPressed: _quantity < widget.costume.availableQuantity
                            ? () {
                                setState(() => _quantity++);
                                _checkLiveAvailability();
                              }
                            : null,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppDimensions.lg),

            // Date Selection
            Text('Rental Period', style: context.appTypography.heading3),
            const SizedBox(height: AppDimensions.sm),
            Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: _selectPickupDate,
                    child: Container(
                      padding: const EdgeInsets.all(AppDimensions.md),
                      decoration: BoxDecoration(
                        color: context.appPalette.card,
                        borderRadius: BorderRadius.circular(
                          AppDimensions.radiusMd,
                        ),
                        border: Border.all(color: context.appPalette.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'PICKUP DATE',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: context.appPalette.textMuted,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              Icon(
                                Icons.calendar_today_rounded,
                                size: 16,
                                color: context.appPalette.primary,
                              ),
                              const SizedBox(width: AppDimensions.xs),
                              Text(
                                DateHelpers.formatShort(_pickupDate),
                                style: context.appTypography.body.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: AppDimensions.md),
                Expanded(
                  child: GestureDetector(
                    onTap: _selectReturnDate,
                    child: Container(
                      padding: const EdgeInsets.all(AppDimensions.md),
                      decoration: BoxDecoration(
                        color: context.appPalette.card,
                        borderRadius: BorderRadius.circular(
                          AppDimensions.radiusMd,
                        ),
                        border: Border.all(color: context.appPalette.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'RETURN DATE',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: context.appPalette.textMuted,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              Icon(
                                Icons.event_repeat_rounded,
                                size: 16,
                                color: context.appPalette.primary,
                              ),
                              const SizedBox(width: AppDimensions.xs),
                              Text(
                                DateHelpers.formatShort(_returnDate),
                                style: context.appTypography.body.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppDimensions.md),

            Text('Fulfillment', style: context.appTypography.heading3),
            RadioGroup<String>(
              groupValue: _fulfillmentType,
              onChanged: (_) {},
              child: const Column(
                children: [
                  RadioListTile<String>(
                    value: FulfillmentType.storePickup,
                    title: Text('Store pickup'),
                    subtitle: Text('Walk-in pickup and return at the store'),
                  ),
                  RadioListTile<String>(
                    value: FulfillmentType.delivery,
                    title: Text('Delivery'),
                    subtitle: Text('Currently unavailable — walk-in only'),
                    enabled: false,
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppDimensions.md),

            Text('Payment Method', style: context.appTypography.heading3),
            RadioGroup<String>(
              groupValue: _selectedPaymentMethod,
              onChanged: (val) {
                if (val != null) {
                  setState(() => _selectedPaymentMethod = val);
                }
              },
              child: const Column(
                children: [
                  RadioListTile<String>(
                    value: PaymentMethods.cash,
                    title: Text('Cash (Pay at store)'),
                    subtitle: Text('Walk-in payment upon costume pickup'),
                  ),
                  RadioListTile<String>(
                    value: PaymentMethods.gcash,
                    title: Text('GCash'),
                    subtitle: Text('Currently Unavailable'),
                  ),
                ],
              ),
            ),
            if (_selectedPaymentMethod == PaymentMethods.gcash)
              Container(
                margin: const EdgeInsets.only(top: AppDimensions.xs),
                padding: const EdgeInsets.all(AppDimensions.sm),
                decoration: BoxDecoration(
                  color: context.appPalette.statusPending.withValues(
                    alpha: 0.12,
                  ),
                  borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
                  border: Border.all(
                    color: context.appPalette.statusPending.withValues(
                      alpha: 0.4,
                    ),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.warning_amber_rounded,
                      color: context.appPalette.statusPending,
                      size: 18,
                    ),
                    const SizedBox(width: AppDimensions.xs),
                    Expanded(
                      child: Text(
                        'Currently Unavailable: GCash payments are temporarily disabled. Please choose Cash.',
                        style: context.appTypography.caption.copyWith(
                          color: context.appPalette.textPrimary,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: AppDimensions.md),

            // Live Availability Status Banner (per costume & size)
            if (_isCheckingAvailability)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(AppDimensions.md),
                decoration: BoxDecoration(
                  color: context.appPalette.primarySubtle,
                  borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
                  border: Border.all(color: context.appPalette.border),
                ),
                child: Row(
                  children: [
                    const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                    const SizedBox(width: AppDimensions.sm),
                    Text(
                      'Checking Size $_selectedSize availability...',
                      style: context.appTypography.bodySecondary,
                    ),
                  ],
                ),
              )
            else if (_availability != null)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(AppDimensions.md),
                decoration: BoxDecoration(
                  color: _availability!.isAvailable
                      ? context.appPalette.statusActiveRental.withValues(
                          alpha: 0.12,
                        )
                      : context.appPalette.statusRejected.withValues(
                          alpha: 0.12,
                        ),
                  borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
                  border: Border.all(
                    color: _availability!.isAvailable
                        ? context.appPalette.statusActiveRental.withValues(
                            alpha: 0.4,
                          )
                        : context.appPalette.statusRejected.withValues(
                            alpha: 0.4,
                          ),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          _availability!.isAvailable
                              ? Icons.check_circle_outline_rounded
                              : Icons.event_busy_rounded,
                          size: 18,
                          color: _availability!.isAvailable
                              ? context.appPalette.statusActiveRental
                              : context.appPalette.statusRejected,
                        ),
                        const SizedBox(width: AppDimensions.sm),
                        Expanded(
                          child: Text(
                            _availability!.isAvailable
                                ? 'Size $_selectedSize is available for $durationDays day(s) (${_availability!.remainingQuantity} unit(s) open).'
                                : (_availability!.reason ??
                                      'Selected dates are unavailable.'),
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: _availability!.isAvailable
                                  ? context.appPalette.successText
                                  : context.appPalette.statusRejected,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (!_availability!.isAvailable &&
                        _availability!.suggestedPickupDate != null &&
                        _availability!.suggestedReturnDate != null) ...[
                      const SizedBox(height: AppDimensions.sm),
                      TextButton.icon(
                        onPressed: () {
                          setState(() {
                            _pickupDate = _availability!.suggestedPickupDate!;
                            _returnDate = _availability!.suggestedReturnDate!;
                          });
                          _checkLiveAvailability();
                        },
                        style: TextButton.styleFrom(
                          padding: EdgeInsets.zero,
                          foregroundColor: context.appPalette.primary,
                        ),
                        icon: const Icon(Icons.auto_awesome_rounded, size: 16),
                        label: Text(
                          'Use next available: ${DateHelpers.formatShort(_availability!.suggestedPickupDate!)} – ${DateHelpers.formatShort(_availability!.suggestedReturnDate!)}',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ],
                ),
              ),

            // Original vs. Proposed comparison when dates are edited
            if (DateHelpers.formatShort(_pickupDate) !=
                    DateHelpers.formatShort(_initialPickupDate) ||
                DateHelpers.formatShort(_returnDate) !=
                    DateHelpers.formatShort(_initialReturnDate)) ...[
              const SizedBox(height: AppDimensions.md),
              _buildDateComparisonCard(
                context: context,
                originalStart: _initialPickupDate,
                originalEnd: _initialReturnDate,
                originalTotal:
                    widget.costume.rentalPrice *
                        DateHelpers.calculateDays(
                          _initialPickupDate,
                          _initialReturnDate,
                        ) *
                        _quantity +
                    cleaningFee +
                    refundableDeposit,
                proposedStart: _pickupDate,
                proposedEnd: _returnDate,
                proposedTotal: totalAmount,
              ),
            ],
            const SizedBox(height: AppDimensions.xl),

            // Cost Breakdown Card (Section 7.5)
            Container(
              padding: const EdgeInsets.all(AppDimensions.lg),
              decoration: BoxDecoration(
                color: context.appPalette.card,
                borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
                border: Border.all(color: context.appPalette.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Rental Fee Summary',
                    style: context.appTypography.heading3,
                  ),
                  const SizedBox(height: AppDimensions.md),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '${CurrencyFormatter.format(widget.costume.rentalPrice)} × $durationDays days × $_quantity unit(s)',
                        style: context.appTypography.bodySecondary,
                      ),
                      Text(
                        CurrencyFormatter.format(rentalFee),
                        style: context.appTypography.body,
                      ),
                    ],
                  ),
                  if (deliveryFee > 0) ...[
                    const SizedBox(height: AppDimensions.sm),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Delivery fee',
                          style: context.appTypography.bodySecondary,
                        ),
                        Text(CurrencyFormatter.format(deliveryFee)),
                      ],
                    ),
                  ],
                  const SizedBox(height: AppDimensions.sm),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Cleaning & Sanitization Fee',
                        style: context.appTypography.bodySecondary,
                      ),
                      Text(
                        CurrencyFormatter.format(cleaningFee),
                        style: context.appTypography.body,
                      ),
                    ],
                  ),
                  const SizedBox(height: AppDimensions.sm),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Refundable Deposit',
                        style: context.appTypography.bodySecondary,
                      ),
                      Text(
                        CurrencyFormatter.format(refundableDeposit),
                        style: context.appTypography.body,
                      ),
                    ],
                  ),
                  const Divider(height: AppDimensions.xl),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Total Amount',
                        style: context.appTypography.heading2,
                      ),
                      Text(
                        CurrencyFormatter.format(totalAmount),
                        style: context.appTypography.price.copyWith(
                          fontSize: 20,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppDimensions.lg),

            // Rental Policy
            RentalPolicyCard(
              costumePolicy: widget.costume.rentalPolicies,
              compact: true,
            ),
            const SizedBox(height: AppDimensions.xl),

            // Submit Button
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed:
                    (resProv.isSubmittingReservation ||
                        _isCheckingAvailability ||
                        _selectedPaymentMethod != PaymentMethods.cash ||
                        (_availability != null && !_availability!.isAvailable))
                    ? null
                    : _handleSubmitReservation,
                child: resProv.isSubmittingReservation
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text('Confirm Reservation Request'),
              ),
            ),
            const SizedBox(height: AppDimensions.lg),
          ],
        ),
      ),
    );
  }

  Widget _buildDateComparisonCard({
    required BuildContext context,
    required DateTime originalStart,
    required DateTime originalEnd,
    required double originalTotal,
    required DateTime proposedStart,
    required DateTime proposedEnd,
    required double proposedTotal,
  }) {
    final diff = proposedTotal - originalTotal;
    final diffText = diff == 0
        ? 'No price change'
        : diff > 0
        ? '+${CurrencyFormatter.format(diff)}'
        : '-${CurrencyFormatter.format(diff.abs())}';

    return Container(
      padding: const EdgeInsets.all(AppDimensions.md),
      decoration: BoxDecoration(
        color: context.appPalette.primarySubtle,
        borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
        border: Border.all(color: context.appPalette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Date & Price Comparison',
            style: context.appTypography.heading3.copyWith(fontSize: 13),
          ),
          const SizedBox(height: AppDimensions.xs),
          Text(
            'Original: ${DateHelpers.formatShort(originalStart)} – ${DateHelpers.formatShort(originalEnd)} (${CurrencyFormatter.format(originalTotal)})',
            style: context.appTypography.caption,
          ),
          Text(
            'Proposed: ${DateHelpers.formatShort(proposedStart)} – ${DateHelpers.formatShort(proposedEnd)} (${CurrencyFormatter.format(proposedTotal)})',
            style: context.appTypography.caption.copyWith(
              color: context.appPalette.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Price difference: $diffText',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: diff > 0
                  ? context.appPalette.statusPending
                  : context.appPalette.successText,
            ),
          ),
        ],
      ),
    );
  }
}
