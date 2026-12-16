import 'package:uuid/uuid.dart';
import '../models/costume_model.dart';
import '../models/reservation_model.dart';
import '../models/saved_address_model.dart';
import '../models/user_model.dart';
import '../repositories/reservation_repository.dart';
import '../services/reservation_service.dart';
import '../utils/constants.dart';
import '../utils/date_helpers.dart';

class ReservationController {
  final ReservationRepository _repository;
  final ReservationService _service;

  ReservationController({
    ReservationRepository? repository,
    ReservationService? service,
  }) : _repository = repository ?? ReservationRepository(),
       _service = service ?? ReservationService();

  Map<String, double> calculateFees({
    required double dailyPrice,
    required DateTime pickupDate,
    required DateTime returnDate,
    required int quantity,
    double additionalFees = AppConstants.defaultCleaningFee,
    double deposit = AppConstants.defaultRefundableDeposit,
  }) {
    return _service.calculateFees(
      dailyPrice: dailyPrice,
      pickupDate: pickupDate,
      returnDate: returnDate,
      quantity: quantity,
      additionalFees: additionalFees,
      deposit: deposit,
    );
  }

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
  }) async {
    if (fulfillmentType != FulfillmentType.storePickup ||
        deliveryAddress != null ||
        deliveryFee != 0) {
      throw ArgumentError('Only walk-in store pickup is currently available.');
    }
    if (paymentMethod != PaymentMethods.cash) {
      throw ArgumentError('Cash is the only available payment method.');
    }
    if ((paymentProofUrl ?? '').isNotEmpty ||
        (paymentReferenceNumber ?? '').isNotEmpty) {
      throw ArgumentError('Online payment proof is not accepted.');
    }

    if (quantity <= 0) {
      throw Exception('Reservation quantity must be at least 1');
    }
    if (returnDate.isBefore(pickupDate)) {
      throw Exception('Return date cannot be earlier than pickup date');
    }

    final duration = DateHelpers.calculateDays(pickupDate, returnDate);
    final rentalFee = costume.rentalPrice * duration * quantity;
    final lockedDeposit = depositAmountLocked ?? refundableDeposit;
    final totalAmount =
        rentalFee + additionalFees + lockedDeposit + deliveryFee;
    final hasProof =
        (paymentProofUrl ?? '').isNotEmpty &&
        (paymentReferenceNumber ?? '').isNotEmpty;
    if (hasProof) {
      final used = await _repository.isReferenceNumberUsed(
        paymentReferenceNumber!,
      );
      if (used) {
        throw Exception(
          'Reference number ${paymentReferenceNumber.trim().toUpperCase()} is already used.',
        );
      }
    }

    final reservation = ReservationModel(
      reservationId: reservationId ?? const Uuid().v4(),
      customerId: customer.userId,
      customerName: customer.fullName,
      customerEmail: customer.email,
      businessId: costume.businessId,
      costumeId: costume.costumeId,
      costumeName: costume.costumeName,
      costumeImageUrl: costume.primaryImageUrl,
      selectedSize: selectedSize,
      quantity: quantity,
      pickupDate: pickupDate,
      returnDate: returnDate,
      rentalDuration: duration,
      rentalFee: rentalFee,
      additionalFees: additionalFees,
      refundableDeposit: lockedDeposit,
      totalAmount: totalAmount,
      reservationStatus: ReservationStatus.pending,
      paymentStatus: hasProof
          ? PaymentStatus.pendingVerification
          : PaymentStatus.unpaid,
      fulfillmentType: fulfillmentType,
      deliveryAddress: deliveryAddress,
      deliveryFee: deliveryFee,
      paymentMethod: paymentMethod,
      amountDueNow: amountDueNow ?? totalAmount,
      balanceDueLater: balanceDueLater ?? 0.0,
      depositAmountLocked: lockedDeposit,
      depositFormulaText: depositFormulaText,
      paymentProofUrl: paymentProofUrl,
      paymentReferenceNumber: paymentReferenceNumber?.trim().toUpperCase(),
      proofUploadedAt: hasProof ? DateTime.now() : null,
      holdExpiresAt: holdExpiresAt,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );

    // 2. Submit with transaction & availability lock
    return await _service.submitReservationWithTransaction(reservation);
  }

  Future<void> uploadManualPaymentProof({
    required String reservationId,
    required String proofUrl,
    required String referenceNumber,
    required String paymentMethod,
    required DateTime holdExpiresAt,
  }) {
    return _repository.uploadManualPaymentProof(
      reservationId: reservationId,
      proofUrl: proofUrl,
      referenceNumber: referenceNumber,
      paymentMethod: paymentMethod,
      holdExpiresAt: holdExpiresAt,
    );
  }

  Future<void> selectPaymentMethod({
    required String reservationId,
    required String paymentMethod,
  }) {
    return _repository.selectPaymentMethod(
      reservationId: reservationId,
      paymentMethod: paymentMethod,
    );
  }

  Future<void> submitReturnNotice({
    required String reservationId,
    required String returnOption,
    required DateTime preferredDateTime,
    String? meetUpLocation,
    double? meetUpLat,
    double? meetUpLng,
  }) {
    return _repository.submitReturnNotice(
      reservationId: reservationId,
      returnOption: returnOption,
      preferredDateTime: preferredDateTime,
      meetUpLocation: meetUpLocation,
      meetUpLat: meetUpLat,
      meetUpLng: meetUpLng,
    );
  }

  Stream<List<ReservationModel>> streamCustomerBookings(String customerId) {
    return _repository.streamCustomerReservations(customerId);
  }

  Future<AvailabilityCheckResult> checkDateAvailability({
    required String costumeId,
    required DateTime pickupDate,
    required DateTime returnDate,
    required int requestedQuantity,
    required int totalQuantity,
    String? selectedSize,
    String? excludeReservationId,
  }) {
    return _service.checkDateAvailability(
      costumeId: costumeId,
      pickupDate: pickupDate,
      returnDate: returnDate,
      requestedQuantity: requestedQuantity,
      totalQuantity: totalQuantity,
      selectedSize: selectedSize,
      excludeReservationId: excludeReservationId,
    );
  }

  Future<void> requestDateChange({
    required ReservationModel booking,
    required double dailyPrice,
    required int totalQuantity,
    required DateTime newPickupDate,
    required DateTime newReturnDate,
  }) async {
    if (!booking.canRequestDateChange) {
      throw Exception(
        'Date changes can only be requested for approved or ready-for-pickup bookings.',
      );
    }
    final hoursUntilPickup = booking.pickupDate
        .difference(DateTime.now())
        .inHours;
    if (hoursUntilPickup < AppConstants.dateChangeCutoffHours) {
      throw Exception(
        'Date changes must be requested at least ${AppConstants.dateChangeCutoffHours} hours before pickup.',
      );
    }
    if (newReturnDate.isBefore(newPickupDate)) {
      throw Exception('Return date cannot be earlier than pickup date.');
    }

    final availability = await _service.checkDateAvailability(
      costumeId: booking.costumeId,
      pickupDate: newPickupDate,
      returnDate: newReturnDate,
      requestedQuantity: booking.quantity,
      totalQuantity: totalQuantity,
      selectedSize: booking.selectedSize,
      excludeReservationId: booking.reservationId,
    );
    if (!availability.isAvailable) {
      throw Exception(
        availability.reason ?? 'Selected dates are not available.',
      );
    }

    final duration = DateHelpers.calculateDays(newPickupDate, newReturnDate);
    final rentalFee = dailyPrice * duration * booking.quantity;
    final totalAmount =
        rentalFee + booking.additionalFees + booking.refundableDeposit;

    await _repository.submitDateChangeRequest(
      reservationId: booking.reservationId,
      requestedPickupDate: newPickupDate,
      requestedReturnDate: newReturnDate,
      requestedDuration: duration,
      requestedRentalFee: rentalFee,
      requestedTotalAmount: totalAmount,
    );
  }

  Future<void> cancelReservation(String reservationId) async {
    await _repository.transitionReservationStatus(
      reservationId,
      ReservationStatus.pending,
      ReservationStatus.cancelled,
    );
  }
}
