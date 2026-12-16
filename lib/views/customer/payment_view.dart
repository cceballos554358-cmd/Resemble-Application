import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/reservation_model.dart';
import '../../providers/reservation_provider.dart';
import '../../providers/store_settings_provider.dart';
import '../../theme/dimensions.dart';
import '../../utils/constants.dart';
import '../../utils/currency_formatter.dart';

class PaymentView extends StatefulWidget {
  final ReservationModel reservation;

  const PaymentView({super.key, required this.reservation});

  @override
  State<PaymentView> createState() => _PaymentViewState();
}

class _PaymentViewState extends State<PaymentView> {
  String _selectedMethod = PaymentMethods.cash;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<StoreSettingsProvider>().bindBusiness(
          widget.reservation.businessId,
        );
      }
    });
  }

  Future<void> _saveCashSelection() async {
    setState(() => _isSubmitting = true);
    final saved = await context.read<ReservationProvider>().selectPaymentMethod(
      reservationId: widget.reservation.reservationId,
      paymentMethod: PaymentMethods.cash,
    );
    if (!mounted) return;
    setState(() => _isSubmitting = false);
    if (!saved) {
      _showMessage(
        context.read<ReservationProvider>().errorMessage ??
            'Could not save your payment method.',
      );
      return;
    }

    _showMessage(
      'Cash selected. Payment will be recorded when received in person.',
    );
    Navigator.pop(context);
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final settingsProvider = context.watch<StoreSettingsProvider>();
    final settings = settingsProvider.settings;
    final amountDue = widget.reservation.amountDueNow > 0
        ? widget.reservation.amountDueNow
        : widget.reservation.totalAmount;

    return Scaffold(
      appBar: AppBar(title: const Text('Rental Payment')),
      body: settingsProvider.isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(AppDimensions.lg),
              children: [
                Card(
                  child: ListTile(
                    title: Text(widget.reservation.costumeName),
                    subtitle: Text(
                      '${widget.reservation.quantity} unit(s) · ${widget.reservation.rentalDuration} day(s)',
                    ),
                    trailing: Text(
                      CurrencyFormatter.format(amountDue),
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                ),
                const SizedBox(height: AppDimensions.lg),
                Text(
                  'Choose payment method',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                RadioGroup<String>(
                  groupValue: _selectedMethod,
                  onChanged: (value) {
                    if (value == null) return;
                    setState(() => _selectedMethod = value);
                    if (value == PaymentMethods.gcash) {
                      _showMessage('GCash is currently unavailable.');
                    }
                  },
                  child: Column(
                    children: [
                      Card(
                        child: RadioListTile<String>(
                          value: PaymentMethods.cash,
                          title: const Text('Cash'),
                          subtitle: const Text(
                            'Pay in person at the business',
                          ),
                          secondary: const Icon(Icons.storefront_outlined),
                        ),
                      ),
                      Card(
                        child: RadioListTile<String>(
                          value: PaymentMethods.gcash,
                          title: const Text('GCash'),
                          subtitle: const Text('Currently Unavailable'),
                          secondary: const Icon(
                            Icons.account_balance_wallet_outlined,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (_selectedMethod == PaymentMethods.gcash) ...[
                  const SizedBox(height: AppDimensions.sm),
                  const Card(
                    child: ListTile(
                      leading: Icon(Icons.info_outline),
                      title: Text('Currently Unavailable'),
                      subtitle: Text(
                        'Choose Cash to continue. GCash payments cannot be processed.',
                      ),
                    ),
                  ),
                ] else ...[
                  const SizedBox(height: AppDimensions.sm),
                  Card(
                    child: ListTile(
                      leading: const Icon(Icons.storefront_outlined),
                      title: const Text('Walk-in payment'),
                      subtitle: Text(
                        'Pay at the business when you visit to pick up the costume.\n${settings.storeAddress}',
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: AppDimensions.lg),
                FilledButton(
                  onPressed: _isSubmitting ||
                          _selectedMethod != PaymentMethods.cash
                      ? null
                      : _saveCashSelection,
                  child: _isSubmitting
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Confirm cash payment method'),
                ),
              ],
            ),
    );
  }
}
