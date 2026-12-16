import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:resemble/controllers/reservation_controller.dart';
import 'package:resemble/models/costume_model.dart';
import 'package:resemble/models/reservation_model.dart';
import 'package:resemble/models/saved_address_model.dart';
import 'package:resemble/models/user_model.dart';
import 'package:resemble/providers/reservation_provider.dart';
import 'package:resemble/utils/constants.dart';

void main() {
  test('concurrent reservation submissions create only one request', () async {
    final controller = _DelayedReservationController();
    final provider = ReservationProvider(
      controller: controller,
      scheduleReminders: (_) async {},
    );
    addTearDown(provider.dispose);

    final customer = UserModel(
      userId: 'customer-1',
      fullName: 'Customer',
      email: 'customer@example.com',
    );
    final costume = CostumeModel(
      costumeId: 'costume-1',
      businessId: 'business-1',
      costumeName: 'Costume',
      description: '',
      categoryId: 'formal',
      imageUrls: const [],
      availableSizes: const ['M'],
      rentalPrice: 100,
      totalQuantity: 2,
      availableQuantity: 2,
    );
    final pickupDate = DateTime(2026, 12, 3);
    final returnDate = DateTime(2026, 12, 5);

    final firstAttempt = provider.makeReservation(
      customer: customer,
      costume: costume,
      selectedSize: 'M',
      quantity: 1,
      pickupDate: pickupDate,
      returnDate: returnDate,
      reservationId: 'stable-request-id',
    );

    expect(provider.isSubmittingReservation, isTrue);
    final duplicate = await provider.makeReservation(
      customer: customer,
      costume: costume,
      selectedSize: 'M',
      quantity: 1,
      pickupDate: pickupDate,
      returnDate: returnDate,
      reservationId: 'stable-request-id',
    );

    expect(duplicate, isNull);
    expect(controller.submissionCount, 1);

    final reservation = ReservationModel(
      reservationId: 'stable-request-id',
      customerId: customer.userId,
      businessId: costume.businessId,
      costumeId: costume.costumeId,
      selectedSize: 'M',
      quantity: 1,
      pickupDate: pickupDate,
      returnDate: returnDate,
      rentalDuration: 2,
      rentalFee: 200,
      totalAmount: 800,
    );
    controller.completer.complete(reservation);

    expect(await firstAttempt, same(reservation));
    expect(provider.isSubmittingReservation, isFalse);
  });
}

class _DelayedReservationController extends Fake
    implements ReservationController {
  final Completer<ReservationModel> completer = Completer<ReservationModel>();
  int submissionCount = 0;

  @override
  Future<ReservationModel> submitReservation({
    required UserModel customer,
    required CostumeModel costume,
    required String selectedSize,
    required int quantity,
    required DateTime pickupDate,
    required DateTime returnDate,
    String? reservationId,
    double additionalFees = AppConstants.defaultCleaningFee,
    double refundableDeposit = AppConstants.defaultRefundableDeposit,
    String fulfillmentType = FulfillmentType.storePickup,
    SavedAddressModel? deliveryAddress,
    double deliveryFee = 0.0,
    String paymentMethod = PaymentMethods.cash,
    double? amountDueNow,
    double? balanceDueLater,
    double? depositAmountLocked,
    String depositFormulaText = '',
    DateTime? holdExpiresAt,
    String? paymentProofUrl,
    String? paymentReferenceNumber,
  }) {
    submissionCount++;
    return completer.future;
  }
}
