import '../models/costume_model.dart';
import '../models/reservation_model.dart';
import '../repositories/costume_repository.dart';
import '../repositories/reservation_repository.dart';
import '../utils/constants.dart';
import '../utils/date_helpers.dart';
import 'firestore_service.dart';

class AvailabilityCheckResult {
  final bool isAvailable;
  final int remainingQuantity;
  final String? reason;
  final DateTime? suggestedPickupDate;
  final DateTime? suggestedReturnDate;

  const AvailabilityCheckResult({
    required this.isAvailable,
    required this.remainingQuantity,
    this.reason,
    this.suggestedPickupDate,
    this.suggestedReturnDate,
  });
}

class ReservationService {
  final FirestoreService _firestoreService;
  final ReservationRepository _reservationRepository;

  ReservationService({
    FirestoreService? firestoreService,
    ReservationRepository? reservationRepository,
  }) : _firestoreService = firestoreService ?? FirestoreService(),
       _reservationRepository =
           reservationRepository ?? ReservationRepository();

  /// Calculate rental fee breakdown according to formula:
  /// Rental Fee = Daily Rental Price × Number of Rental Days × Quantity
  Map<String, double> calculateFees({
    required double dailyPrice,
    required DateTime pickupDate,
    required DateTime returnDate,
    required int quantity,
    double additionalFees = AppConstants.defaultCleaningFee,
    double deposit = AppConstants.defaultRefundableDeposit,
  }) {
    final days = DateHelpers.calculateDays(pickupDate, returnDate);
    final rentalFee = dailyPrice * days * quantity;
    final totalAmount = rentalFee + additionalFees + deposit;

    return {
      'days': days.toDouble(),
      'rentalFee': rentalFee,
      'additionalFees': additionalFees,
      'refundableDeposit': deposit,
      'totalAmount': totalAmount,
    };
  }

  /// Critical check for available quantity on requested dates
  Future<bool> checkAvailability({
    required String costumeId,
    required DateTime pickupDate,
    required DateTime returnDate,
    required int requestedQuantity,
    required int totalQuantity,
    String? selectedSize,
    String? excludeReservationId,
  }) async {
    final result = await checkDateAvailability(
      costumeId: costumeId,
      pickupDate: pickupDate,
      returnDate: returnDate,
      requestedQuantity: requestedQuantity,
      totalQuantity: totalQuantity,
      selectedSize: selectedSize,
      excludeReservationId: excludeReservationId,
    );
    return result.isAvailable;
  }

  /// Detailed availability check per costume & size, with next-available date suggestion.
  Future<AvailabilityCheckResult> checkDateAvailability({
    required String costumeId,
    required DateTime pickupDate,
    required DateTime returnDate,
    required int requestedQuantity,
    required int totalQuantity,
    String? selectedSize,
    String? excludeReservationId,
  }) async {
    final conflicts = await _reservationRepository.getConflictingReservations(
      costumeId,
    );

    final activeConflicts = conflicts.where((res) {
      if (excludeReservationId != null &&
          res.reservationId == excludeReservationId) {
        return false;
      }
      if (selectedSize != null &&
          selectedSize.isNotEmpty &&
          res.selectedSize != selectedSize) {
        return false;
      }
      return true;
    }).toList();

    int countOverlap(DateTime start, DateTime end) {
      int booked = 0;
      for (final res in activeConflicts) {
        if (DateHelpers.doDatesOverlap(
          startA: start,
          endA: end,
          startB: res.pickupDate,
          endB: res.returnDate,
        )) {
          booked += res.quantity;
        }
      }
      return booked;
    }

    final activeBookedCount = countOverlap(pickupDate, returnDate);
    final availableOnDates = totalQuantity - activeBookedCount;

    if (availableOnDates >= requestedQuantity) {
      return AvailabilityCheckResult(
        isAvailable: true,
        remainingQuantity: availableOnDates,
      );
    }

    // Suggest the earliest non-conflicting window of the same duration within 90 days
    final durationDays = DateHelpers.calculateDays(pickupDate, returnDate);
    DateTime? suggestedStart;
    DateTime? suggestedEnd;
    final searchStart = DateTime(
      pickupDate.year,
      pickupDate.month,
      pickupDate.day,
    );
    for (int offset = 1; offset <= 90; offset++) {
      final candidateStart = searchStart.add(Duration(days: offset));
      final candidateEnd = candidateStart.add(Duration(days: durationDays));
      if (totalQuantity - countOverlap(candidateStart, candidateEnd) >=
          requestedQuantity) {
        suggestedStart = candidateStart;
        suggestedEnd = candidateEnd;
        break;
      }
    }

    final sizeLabel = (selectedSize != null && selectedSize.isNotEmpty)
        ? 'Size $selectedSize'
        : 'This costume';
    final reason = availableOnDates <= 0
        ? '$sizeLabel is already reserved during ${DateHelpers.formatShort(pickupDate)} – ${DateHelpers.formatShort(returnDate)}.'
        : 'Only $availableOnDates unit(s) of $sizeLabel remain for those dates (requested $requestedQuantity).';

    return AvailabilityCheckResult(
      isAvailable: false,
      remainingQuantity: availableOnDates < 0 ? 0 : availableOnDates,
      reason: reason,
      suggestedPickupDate: suggestedStart,
      suggestedReturnDate: suggestedEnd,
    );
  }

  /// Submit reservation using Firestore Transaction to prevent race conditions and overbooking
  Future<ReservationModel> submitReservationWithTransaction(
    ReservationModel reservation,
  ) async {
    if (reservation.fulfillmentType != FulfillmentType.storePickup ||
        reservation.deliveryAddress != null ||
        reservation.deliveryFee != 0) {
      throw ArgumentError('Only walk-in store pickup is currently available.');
    }
    if (reservation.paymentMethod != PaymentMethods.cash ||
        reservation.paymentProofUrl != null ||
        reservation.paymentReferenceNumber != null) {
      throw ArgumentError('Cash is the only available payment method.');
    }

    return await _firestoreService.runTransaction<ReservationModel>((tx) async {
      final resRef = _firestoreService
          .collection(ReservationRepository.collectionName)
          .doc(reservation.reservationId);
      final existingReservation = await tx.get(resRef);
      if (existingReservation.exists && existingReservation.data() != null) {
        final existing = ReservationModel.fromMap(
          existingReservation.data()!,
          existingReservation.id,
        );
        final isSameRequest =
            existing.customerId == reservation.customerId &&
            existing.businessId == reservation.businessId &&
            existing.costumeId == reservation.costumeId &&
            existing.selectedSize == reservation.selectedSize &&
            existing.quantity == reservation.quantity &&
            existing.pickupDate.isAtSameMomentAs(reservation.pickupDate) &&
            existing.returnDate.isAtSameMomentAs(reservation.returnDate);
        if (isSameRequest) return existing;
        throw Exception('This reservation request ID is already in use');
      }

      final costumeRef = _firestoreService
          .collection(CostumeRepository.collectionName)
          .doc(reservation.costumeId);

      final costumeDoc = await tx.get(costumeRef);
      if (!costumeDoc.exists || costumeDoc.data() == null) {
        throw Exception('Costume no longer exists');
      }

      final costume = CostumeModel.fromMap(costumeDoc.data()!, costumeDoc.id);

      if (!costume.isActive) {
        throw Exception('This costume is currently inactive');
      }

      if (costume.availableQuantity < reservation.quantity) {
        throw Exception(
          'Insufficient quantity available. Remaining: ${costume.availableQuantity}',
        );
      }

      // Check date-level conflicts
      final conflicts = await _reservationRepository.getConflictingReservations(
        reservation.costumeId,
      );

      int activeBooked = 0;
      for (final existing in conflicts) {
        if (DateHelpers.doDatesOverlap(
          startA: reservation.pickupDate,
          endA: reservation.returnDate,
          startB: existing.pickupDate,
          endB: existing.returnDate,
        )) {
          activeBooked += existing.quantity;
        }
      }

      if (costume.totalQuantity - activeBooked < reservation.quantity) {
        throw Exception(
          'Costume is already booked for the selected dates. Please choose different dates.',
        );
      }

      // Save reservation
      tx.set(resRef, reservation.toMap());

      return reservation;
    });
  }
}
