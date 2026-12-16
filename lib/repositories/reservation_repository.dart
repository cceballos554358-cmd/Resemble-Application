import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/costume_model.dart';
import '../models/reservation_model.dart';
import '../models/transaction_model.dart';
import 'costume_repository.dart';
import 'transaction_repository.dart';
import '../services/firestore_service.dart';
import '../utils/constants.dart';

class ReservationRepository {
  final FirestoreService _firestoreService;
  static const String collectionName = 'reservations';

  ReservationRepository({FirestoreService? firestoreService})
    : _firestoreService = firestoreService ?? FirestoreService();

  CollectionReference<Map<String, dynamic>> _auditCollection(
    String reservationId,
  ) {
    return _firestoreService
        .collection(collectionName)
        .doc(reservationId)
        .collection('audit_log');
  }

  Future<List<AuditLogEntry>> getAuditLog(String reservationId) async {
    final snapshot = await _auditCollection(
      reservationId,
    ).orderBy('timestamp', descending: true).get();
    return snapshot.docs
        .map((doc) => AuditLogEntry.fromMap(doc.data()))
        .toList();
  }

  void _writeAudit(
    Transaction transaction, {
    required String reservationId,
    required String businessId,
    required AuditLogEntry entry,
  }) {
    final reference = _auditCollection(
      reservationId,
    ).doc('${entry.timestamp.microsecondsSinceEpoch}_${entry.action}');
    transaction.set(reference, {
      ...entry.toMap(),
      'reservationId': reservationId,
      'businessId': businessId,
    });
  }

  Future<void> createReservation(ReservationModel reservation) async {
    await _firestoreService
        .collection(collectionName)
        .doc(reservation.reservationId)
        .set(reservation.toMap());
  }

  Future<ReservationModel?> getReservationById(String reservationId) async {
    final doc = await _firestoreService
        .collection(collectionName)
        .doc(reservationId)
        .get();
    if (!doc.exists || doc.data() == null) return null;
    return ReservationModel.fromMap(doc.data()!, doc.id);
  }

  Future<void> markOwnerNotificationsRead({
    required String reservationId,
    required Set<String> notificationIds,
  }) async {
    if (notificationIds.isEmpty) return;
    await _firestoreService.runTransaction((transaction) async {
      final reference = _firestoreService
          .collection(collectionName)
          .doc(reservationId);
      final snapshot = await transaction.get(reference);
      if (!snapshot.exists || snapshot.data() == null) {
        throw Exception('Reservation not found.');
      }
      final booking = ReservationModel.fromMap(snapshot.data()!, snapshot.id);
      final notifications = booking.inAppNotifications.map((notification) {
        final id =
            notification['notificationId']?.toString() ??
            '${reservationId}_${notification['createdAt']}';
        if (notification['targetRole'] != UserRoles.businessOwner ||
            !notificationIds.contains(id)) {
          return notification;
        }
        return {...notification, 'isRead': true};
      }).toList();
      transaction.update(reference, {'inAppNotifications': notifications});
    });
  }

  Stream<List<ReservationModel>> streamCustomerReservations(String customerId) {
    return _firestoreService
        .collection(collectionName)
        .where('customerId', isEqualTo: customerId)
        .snapshots()
        .map((snapshot) {
          final list = snapshot.docs
              .map((doc) => ReservationModel.fromMap(doc.data(), doc.id))
              .toList();
          // Sort newest first
          list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
          return list;
        });
  }

  Stream<List<ReservationModel>> streamBusinessReservations(String businessId) {
    return _firestoreService
        .collection(collectionName)
        .where('businessId', isEqualTo: businessId)
        .snapshots()
        .map((snapshot) {
          final list = snapshot.docs
              .map((doc) => ReservationModel.fromMap(doc.data(), doc.id))
              .toList();
          list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
          return list;
        });
  }

  Future<void> transitionReservationStatus(
    String reservationId,
    String expectedStatus,
    String status, {
    Map<String, dynamic>? additionalFields,
  }) async {
    await _firestoreService.runTransaction((transaction) async {
      final reference = _firestoreService
          .collection(collectionName)
          .doc(reservationId);
      final snapshot = await transaction.get(reference);
      if (!snapshot.exists || snapshot.data() == null) {
        throw Exception('Reservation not found');
      }

      final reservation = ReservationModel.fromMap(
        snapshot.data()!,
        snapshot.id,
      );
      if (reservation.reservationStatus != expectedStatus) {
        throw Exception(
          'Reservation status changed. Refresh the list and try again.',
        );
      }

      final data = <String, dynamic>{
        'reservationStatus': status,
        'updatedAt': Timestamp.now(),
        ...?additionalFields,
      };
      transaction.update(reference, data);
    });
  }

  Future<void> transitionRentalInventory({
    required String reservationId,
    required String expectedStatus,
    required String status,
    required String timestampField,
    required bool restoreStock,
  }) async {
    await _firestoreService.runTransaction((transaction) async {
      final reservationReference = _firestoreService
          .collection(collectionName)
          .doc(reservationId);
      final reservationSnapshot = await transaction.get(reservationReference);
      if (!reservationSnapshot.exists || reservationSnapshot.data() == null) {
        throw Exception('Reservation not found');
      }

      final reservation = ReservationModel.fromMap(
        reservationSnapshot.data()!,
        reservationSnapshot.id,
      );
      if (reservation.reservationStatus != expectedStatus) {
        throw Exception(
          'Reservation status changed. Refresh the list and try again.',
        );
      }
      if (reservation.quantity <= 0 || reservation.costumeId.isEmpty) {
        throw Exception('Reservation inventory details are invalid');
      }

      final costumeReference = _firestoreService
          .collection(CostumeRepository.collectionName)
          .doc(reservation.costumeId);
      final costumeSnapshot = await transaction.get(costumeReference);
      if (!costumeSnapshot.exists || costumeSnapshot.data() == null) {
        throw Exception('Costume not found');
      }

      final costume = CostumeModel.fromMap(
        costumeSnapshot.data()!,
        costumeSnapshot.id,
      );
      final availableQuantity = restoreStock
          ? costume.availableQuantity + reservation.quantity
          : costume.availableQuantity - reservation.quantity;
      if (availableQuantity < 0 || availableQuantity > costume.totalQuantity) {
        throw Exception('Costume stock is inconsistent with this reservation');
      }

      final now = Timestamp.now();
      transaction.update(costumeReference, {
        'availableQuantity': availableQuantity,
        'updatedAt': now,
      });
      transaction.update(reservationReference, {
        'reservationStatus': status,
        timestampField: now,
        'updatedAt': now,
      });
    });
  }

  Future<void> submitDateChangeRequest({
    required String reservationId,
    required DateTime requestedPickupDate,
    required DateTime requestedReturnDate,
    required int requestedDuration,
    required double requestedRentalFee,
    required double requestedTotalAmount,
  }) async {
    final now = Timestamp.now();
    await _firestoreService
        .collection(collectionName)
        .doc(reservationId)
        .update({
          'requestedPickupDate': Timestamp.fromDate(requestedPickupDate),
          'requestedReturnDate': Timestamp.fromDate(requestedReturnDate),
          'requestedDuration': requestedDuration,
          'requestedRentalFee': requestedRentalFee,
          'requestedTotalAmount': requestedTotalAmount,
          'dateChangeStatus': DateChangeStatus.pending,
          'dateChangeRequestedAt': now,
          'updatedAt': now,
        });
  }

  Future<void> resolveDateChangeRequest({
    required String reservationId,
    required bool approve,
  }) async {
    await _firestoreService.runTransaction((transaction) async {
      final reference = _firestoreService
          .collection(collectionName)
          .doc(reservationId);
      final snapshot = await transaction.get(reference);
      if (!snapshot.exists || snapshot.data() == null) {
        throw Exception('Reservation not found');
      }
      final reservation = ReservationModel.fromMap(
        snapshot.data()!,
        snapshot.id,
      );
      if (!reservation.hasPendingDateChange) {
        throw Exception('No pending date-change request found.');
      }

      final now = Timestamp.now();
      if (approve) {
        transaction.update(reference, {
          'pickupDate': Timestamp.fromDate(reservation.requestedPickupDate!),
          'returnDate': Timestamp.fromDate(reservation.requestedReturnDate!),
          'rentalDuration':
              reservation.requestedDuration ?? reservation.rentalDuration,
          'rentalFee': reservation.requestedRentalFee ?? reservation.rentalFee,
          'totalAmount':
              reservation.requestedTotalAmount ?? reservation.totalAmount,
          'dateChangeStatus': DateChangeStatus.approved,
          'updatedAt': now,
        });
      } else {
        transaction.update(reference, {
          'dateChangeStatus': DateChangeStatus.declined,
          'updatedAt': now,
        });
      }
    });
  }

  /// Get active/approved/pending reservations for a costume to compute overlap
  Future<List<ReservationModel>> getConflictingReservations(
    String costumeId,
  ) async {
    final activeStatuses = [
      ReservationStatus.pending,
      ReservationStatus.approved,
      ReservationStatus.readyForPickup,
      ReservationStatus.activeRental,
    ];

    final query = await _firestoreService
        .collection(collectionName)
        .where('costumeId', isEqualTo: costumeId)
        .where('reservationStatus', whereIn: activeStatuses)
        .get();

    return query.docs
        .map((doc) => ReservationModel.fromMap(doc.data(), doc.id))
        .toList();
  }

  Future<bool> isReferenceNumberUsed(
    String referenceNumber, {
    String? excludeReservationId,
  }) async {
    final normalized = referenceNumber.trim().toUpperCase();
    if (normalized.isEmpty) return false;
    final query = await _firestoreService
        .collection(collectionName)
        .where('paymentReferenceNumber', isEqualTo: normalized)
        .get()
        .timeout(const Duration(seconds: 8));
    for (final doc in query.docs) {
      if (excludeReservationId == null || doc.id != excludeReservationId) {
        return true;
      }
    }
    return false;
  }

  Future<void> uploadManualPaymentProof({
    required String reservationId,
    required String proofUrl,
    required String referenceNumber,
    required String paymentMethod,
    required DateTime holdExpiresAt,
  }) async {
    if (paymentMethod != PaymentMethods.cash) {
      throw ArgumentError('Cash is the only available payment method.');
    }
    throw UnsupportedError('Cash payments are confirmed in person by the store.');

    /*
    final normalizedRef = referenceNumber.trim().toUpperCase();
    if (normalizedRef.isEmpty) {
      throw Exception('Please enter your transfer reference number.');
    }
    final alreadyUsed = await isReferenceNumberUsed(
      normalizedRef,
      excludeReservationId: reservationId,
    );
    if (alreadyUsed) {
      throw Exception(
        'This reference number ($normalizedRef) has already been used.',
      );
    }

    final now = DateTime.now();
    await _firestoreService.runTransaction((tx) async {
      final ref = _firestoreService
          .collection(collectionName)
          .doc(reservationId);
      final snap = await tx.get(ref);
      if (!snap.exists || snap.data() == null) {
        throw Exception('Reservation not found.');
      }
      final booking = ReservationModel.fromMap(snap.data()!, snap.id);
      if (paymentMethod != PaymentMethods.gcash &&
          paymentMethod != PaymentMethods.maribank &&
          paymentMethod != PaymentMethods.cod) {
        throw Exception('Select a supported online payment method.');
      }
      if (booking.paymentStatus != PaymentStatus.unpaid &&
          booking.paymentStatus != PaymentStatus.failed) {
        throw Exception('This reservation is not awaiting payment.');
      }
      final notifs = [
        ...booking.inAppNotifications,
        {
          'notificationId':
              'proof_${reservationId}_${now.millisecondsSinceEpoch}',
          'title': 'Payment proof uploaded',
          'message': '${booking.customerName} uploaded proof ($normalizedRef).',
          'targetRole': UserRoles.businessOwner,
          'createdAt': Timestamp.fromDate(now),
          'isRead': false,
        },
      ];

      tx.update(ref, {
        'paymentStatus': PaymentStatus.pendingVerification,
        'paymentMethod': paymentMethod,
        'paymentProofUrl': proofUrl,
        'paymentReferenceNumber': normalizedRef,
        'proofUploadedAt': FieldValue.serverTimestamp(),
        'holdExpiresAt': Timestamp.fromDate(holdExpiresAt),
        'paymentRejectionReason': null,
        'inAppNotifications': notifs,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
    */
  }

  Future<void> selectPaymentMethod({
    required String reservationId,
    required String paymentMethod,
  }) async {
    if (paymentMethod != PaymentMethods.cash) {
      throw ArgumentError.value(paymentMethod, 'paymentMethod');
    }

    await _firestoreService.runTransaction((tx) async {
      final reference = _firestoreService
          .collection(collectionName)
          .doc(reservationId);
      final snapshot = await tx.get(reference);
      if (!snapshot.exists || snapshot.data() == null) {
        throw Exception('Reservation not found.');
      }
      final booking = ReservationModel.fromMap(snapshot.data()!, snapshot.id);
      if (booking.reservationStatus != ReservationStatus.approved ||
          (booking.paymentStatus != PaymentStatus.unpaid &&
              booking.paymentStatus != PaymentStatus.failed)) {
        throw Exception('This reservation is not awaiting payment.');
      }

      tx.update(reference, {
        'paymentMethod': paymentMethod,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  Future<void> confirmPaymentReceived({
    required String reservationId,
    required double amountCollected,
    required double cashTendered,
    required String actorId,
    required String actorName,
    bool isBalanceCollection = false,
  }) async {
    final now = DateTime.now();
    await _firestoreService.runTransaction((tx) async {
      final ref = _firestoreService
          .collection(collectionName)
          .doc(reservationId);
      final snap = await tx.get(ref);
      if (!snap.exists || snap.data() == null) {
        throw Exception('Reservation not found.');
      }
      final booking = ReservationModel.fromMap(snap.data()!, snap.id);

      const payableStatuses = [
        ReservationStatus.approved,
        ReservationStatus.readyForPickup,
        ReservationStatus.activeRental,
        ReservationStatus.returned,
      ];
      if (!payableStatuses.contains(booking.reservationStatus)) {
        throw Exception('Payment can only be recorded for a confirmed rental.');
      }
      final normalizedMethod = booking.paymentMethod.trim().toLowerCase();
      if (normalizedMethod.isNotEmpty &&
          normalizedMethod != PaymentMethods.cash.toLowerCase()) {
        throw Exception('Only cash payments can be recorded.');
      }

      final amountAlreadyPaid =
          (booking.amountPaid ?? 0) + (booking.balanceCollected ?? 0);
      final remainingBalance = booking.totalAmount - amountAlreadyPaid;
      if (!remainingBalance.isFinite || remainingBalance <= 0.01) {
        throw Exception('No remaining balance is awaiting collection.');
      }
      if (isBalanceCollection &&
          (booking.paymentStatus != PaymentStatus.depositPaid ||
              booking.balanceCollected != null)) {
        throw Exception('No remaining balance is awaiting collection.');
      }
      if (!isBalanceCollection &&
          (booking.paymentStatus != PaymentStatus.unpaid ||
              booking.amountPaid != null ||
              booking.balanceCollected != null)) {
        throw Exception(
          'Payment has already been recorded for this reservation.',
        );
      }
      if (isBalanceCollection !=
          (booking.paymentStatus == PaymentStatus.depositPaid)) {
        throw Exception('The payment status changed. Refresh and try again.');
      }
      final expected = remainingBalance;
      if (!amountCollected.isFinite ||
          amountCollected <= 0 ||
          (amountCollected - expected).abs() > 0.01) {
        throw Exception(
          'The amount due is ₱${expected.toStringAsFixed(2)}. Record the exact amount due.',
        );
      }
      if (!cashTendered.isFinite || cashTendered + 0.01 < expected) {
        throw Exception(
          'Cash tendered must be at least ₱${expected.toStringAsFixed(2)}.',
        );
      }

      final changeGiven =
          (cashTendered - expected).clamp(0.0, double.infinity).toDouble();
      const nextPaymentStatus = PaymentStatus.paid;
      final shortReservationId = reservationId.length > 8
          ? reservationId.substring(0, 8)
          : reservationId;
      final paymentReference =
          'CASH-$shortReservationId-${now.millisecondsSinceEpoch}';

      final audit = AuditLogEntry(
        action: 'cash_payment_confirmed',
        actorId: actorId,
        actorName: actorName,
        timestamp: now,
        details: 'Collected ₱${expected.toStringAsFixed(2)} cash; '
            'tendered ₱${cashTendered.toStringAsFixed(2)}; '
            'change ₱${changeGiven.toStringAsFixed(2)}.',
      );
      final notifs = [
        ...booking.inAppNotifications,
        {
          'notificationId':
              'payment_${reservationId}_${now.millisecondsSinceEpoch}',
          'title': 'Payment confirmed',
          'message':
              'Your cash payment for ${booking.costumeName} has been confirmed.',
          'targetRole': UserRoles.customer,
          'createdAt': Timestamp.fromDate(now),
          'isRead': false,
        },
      ];

      final updates = <String, dynamic>{
        'paymentStatus': nextPaymentStatus,
        'paymentAmountMismatch': false,
        'paymentReferenceNumber': paymentReference,
        'balanceDueLater': 0.0,
        'paymentRejectionReason': null,
        'inAppNotifications': notifs,
        'updatedAt': Timestamp.fromDate(now),
      };
      if (isBalanceCollection) {
        updates['balanceCollected'] = expected;
      } else {
        updates['amountPaid'] = expected;
      }
      if (booking.returnStatus == ReturnStatus.underInspection &&
          nextPaymentStatus == PaymentStatus.paid) {
        updates['returnStatus'] = ReturnStatus.completed;
      }

      tx.update(ref, updates);
      _writeAudit(
        tx,
        reservationId: reservationId,
        businessId: booking.businessId,
        entry: audit,
      );
      final transactionId =
          'payment_${reservationId}_${now.microsecondsSinceEpoch}';
      tx.set(
        _firestoreService
            .collection(TransactionRepository.collectionName)
            .doc(transactionId),
        TransactionModel(
          transactionId: transactionId,
          reservationId: reservationId,
          customerId: booking.customerId,
          businessId: booking.businessId,
          amount: expected,
          cashTendered: cashTendered,
          changeGiven: changeGiven,
          paymentMethod: PaymentMethods.cash,
          paymentReference: paymentReference,
          paymentStatus: nextPaymentStatus,
          transactionDate: now,
          createdAt: now,
        ).toMap(),
      );
    });
  }

  Future<void> rejectPaymentProof({
    required String reservationId,
    required String reason,
    required int resubmitHours,
    required String actorId,
    required String actorName,
  }) async {
    final now = DateTime.now();
    final newExpiry = now.add(Duration(hours: resubmitHours));
    await _firestoreService.runTransaction((tx) async {
      final ref = _firestoreService
          .collection(collectionName)
          .doc(reservationId);
      final snap = await tx.get(ref);
      if (!snap.exists || snap.data() == null) {
        throw Exception('Reservation not found.');
      }
      final booking = ReservationModel.fromMap(snap.data()!, snap.id);
      final audit = AuditLogEntry(
        action: 'payment_proof_rejected',
        actorId: actorId,
        actorName: actorName,
        timestamp: now,
        details: reason,
      );
      final notifs = [
        ...booking.inAppNotifications,
        {
          'notificationId':
              'rejected_${reservationId}_${now.millisecondsSinceEpoch}',
          'title': 'Payment proof rejected',
          'message': '$reason. Please resubmit within ${resubmitHours}h.',
          'targetRole': UserRoles.customer,
          'createdAt': Timestamp.fromDate(now),
          'isRead': false,
        },
      ];

      tx.update(ref, {
        'paymentStatus': PaymentStatus.failed,
        'paymentRejectionReason': reason,
        'holdExpiresAt': Timestamp.fromDate(newExpiry),
        'inAppNotifications': notifs,
        'updatedAt': Timestamp.fromDate(now),
      });
      _writeAudit(
        tx,
        reservationId: reservationId,
        businessId: booking.businessId,
        entry: audit,
      );
    });
  }

  Future<void> updateDeliveryStatus({
    required String reservationId,
    required String deliveryStatus,
    required String actorId,
    required String actorName,
  }) async {
    final now = DateTime.now();
    await _firestoreService.runTransaction((tx) async {
      final ref = _firestoreService
          .collection(collectionName)
          .doc(reservationId);
      final snap = await tx.get(ref);
      if (!snap.exists || snap.data() == null) {
        throw Exception('Reservation not found.');
      }
      final booking = ReservationModel.fromMap(snap.data()!, snap.id);
      final label = DeliveryStatus.getLabel(deliveryStatus);
      final audit = AuditLogEntry(
        action: 'delivery_status_updated',
        actorId: actorId,
        actorName: actorName,
        timestamp: now,
        details: label,
      );
      final notifs = [
        ...booking.inAppNotifications,
        {
          'notificationId':
              'delivery_${reservationId}_${now.millisecondsSinceEpoch}',
          'title': 'Delivery update: $label',
          'message': '${booking.costumeName} is now $label.',
          'targetRole': UserRoles.customer,
          'createdAt': Timestamp.fromDate(now),
          'isRead': false,
        },
      ];

      tx.update(ref, {
        'deliveryStatus': deliveryStatus,
        'inAppNotifications': notifs,
        'updatedAt': Timestamp.fromDate(now),
      });
      _writeAudit(
        tx,
        reservationId: reservationId,
        businessId: booking.businessId,
        entry: audit,
      );
    });
  }

  Future<void> submitReturnNotice({
    required String reservationId,
    required String returnOption,
    required DateTime preferredDateTime,
    String? meetUpLocation,
    double? meetUpLat,
    double? meetUpLng,
  }) async {
    final now = DateTime.now();
    await _firestoreService.runTransaction((tx) async {
      final ref = _firestoreService
          .collection(collectionName)
          .doc(reservationId);
      final snap = await tx.get(ref);
      if (!snap.exists || snap.data() == null) {
        throw Exception('Reservation not found.');
      }
      final booking = ReservationModel.fromMap(snap.data()!, snap.id);
      final isMeetUp = returnOption == ReturnOption.meetUp;
      final notifs = [
        ...booking.inAppNotifications,
        {
          'notificationId':
              'return_${reservationId}_${now.millisecondsSinceEpoch}',
          'title': 'Return notice submitted',
          'message':
              '${booking.customerName} requested ${ReturnOption.getLabel(returnOption)} for ${booking.costumeName}.',
          'targetRole': UserRoles.businessOwner,
          'createdAt': Timestamp.fromDate(now),
          'isRead': false,
        },
      ];

      tx.update(ref, {
        'returnStatus': ReturnStatus.returnNotified,
        'returnOption': returnOption,
        'preferredReturnDateTime': Timestamp.fromDate(preferredDateTime),
        if (meetUpLocation != null) 'meetUpLocation': meetUpLocation,
        if (meetUpLat != null) 'meetUpLat': meetUpLat,
        if (meetUpLng != null) 'meetUpLng': meetUpLng,
        if (isMeetUp) 'meetUpStatus': MeetUpStatus.pending,
        'inAppNotifications': notifs,
        'updatedAt': Timestamp.fromDate(now),
      });
    });
  }

  Future<void> respondToMeetUp({
    required String reservationId,
    required String meetUpStatus,
    String? counterNote,
    required String actorId,
    required String actorName,
  }) async {
    final now = DateTime.now();
    await _firestoreService.runTransaction((tx) async {
      final ref = _firestoreService
          .collection(collectionName)
          .doc(reservationId);
      final snap = await tx.get(ref);
      if (!snap.exists || snap.data() == null) {
        throw Exception('Reservation not found.');
      }
      final booking = ReservationModel.fromMap(snap.data()!, snap.id);
      final audit = AuditLogEntry(
        action: 'meetup_response',
        actorId: actorId,
        actorName: actorName,
        timestamp: now,
        details: '${MeetUpStatus.getLabel(meetUpStatus)} ${counterNote ?? ''}'
            .trim(),
      );
      final notifs = [
        ...booking.inAppNotifications,
        {
          'notificationId':
              'meetup_${reservationId}_${now.millisecondsSinceEpoch}',
          'title': MeetUpStatus.getLabel(meetUpStatus),
          'message': counterNote?.isNotEmpty == true
              ? counterNote!
              : 'Boutique updated your return meet-up request.',
          'targetRole': UserRoles.customer,
          'createdAt': Timestamp.fromDate(now),
          'isRead': false,
        },
      ];

      tx.update(ref, {
        'meetUpStatus': meetUpStatus,
        if (counterNote != null) 'meetUpCounterNote': counterNote,
        if (meetUpStatus == MeetUpStatus.confirmed)
          'returnStatus': ReturnStatus.returnScheduled,
        'inAppNotifications': notifs,
        'updatedAt': Timestamp.fromDate(now),
      });
      _writeAudit(
        tx,
        reservationId: reservationId,
        businessId: booking.businessId,
        entry: audit,
      );
    });
  }

  Future<void> confirmReturnAndDeposit({
    required String reservationId,
    required String condition,
    required String notes,
    required List<String> photos,
    required double lateFee,
    required String depositDecision,
    required double depositRefundAmount,
    required String depositReason,
    required String refundMethod,
    required String actorId,
    required String actorName,
  }) async {
    final now = DateTime.now();
    await _firestoreService.runTransaction((tx) async {
      final ref = _firestoreService
          .collection(collectionName)
          .doc(reservationId);
      final snap = await tx.get(ref);
      if (!snap.exists || snap.data() == null) {
        throw Exception('Reservation not found.');
      }
      final booking = ReservationModel.fromMap(snap.data()!, snap.id);

      final costumeRef = _firestoreService
          .collection(CostumeRepository.collectionName)
          .doc(booking.costumeId);
      final costumeSnap = await tx.get(costumeRef);
      if (costumeSnap.exists && costumeSnap.data() != null) {
        final costume = CostumeModel.fromMap(
          costumeSnap.data()!,
          costumeSnap.id,
        );
        final restored = (costume.availableQuantity + booking.quantity).clamp(
          0,
          costume.totalQuantity,
        );
        tx.update(costumeRef, {
          'availableQuantity': restored,
          'updatedAt': Timestamp.fromDate(now),
        });
      }

      final isFullySettled = booking.isFullyPaid;
      final nextReturnStatus = isFullySettled
          ? ReturnStatus.completed
          : ReturnStatus.underInspection;
      final nextPaymentStatus = depositDecision == DepositDecision.refundFull
          ? (isFullySettled ? PaymentStatus.refunded : booking.paymentStatus)
          : depositDecision == DepositDecision.refundPartial
          ? (isFullySettled
                ? PaymentStatus.partiallyRefunded
                : booking.paymentStatus)
          : booking.paymentStatus;

      final audit = AuditLogEntry(
        action: 'return_and_deposit_confirmed',
        actorId: actorId,
        actorName: actorName,
        timestamp: now,
        details:
            'Condition: $condition | Deposit: ${DepositDecision.getLabel(depositDecision)} (₱${depositRefundAmount.toStringAsFixed(2)}) via $refundMethod',
      );
      final notifs = [
        ...booking.inAppNotifications,
        {
          'notificationId':
              'return_confirmed_${reservationId}_${now.millisecondsSinceEpoch}',
          'title': 'Return confirmed',
          'message':
              '${booking.costumeName} marked returned ($condition). Deposit: ${DepositDecision.getLabel(depositDecision)}.',
          'targetRole': UserRoles.customer,
          'createdAt': Timestamp.fromDate(now),
          'isRead': false,
        },
      ];

      tx.update(ref, {
        'reservationStatus': ReservationStatus.returned,
        'returnStatus': nextReturnStatus,
        'paymentStatus': nextPaymentStatus,
        'returnedAt': Timestamp.fromDate(now),
        'returnCondition': condition,
        'returnInspectionNotes': notes,
        'returnInspectionPhotos': photos,
        'lateFeeApplied': lateFee,
        'depositDecision': depositDecision,
        'depositRefundAmount': depositRefundAmount,
        'depositDecisionReason': depositReason,
        'depositRefundMethod': refundMethod,
        'depositRefundStatus': depositDecision == DepositDecision.withhold
            ? 'Withheld'
            : 'Processed ($refundMethod)',
        'inAppNotifications': notifs,
        'updatedAt': Timestamp.fromDate(now),
      });
      _writeAudit(
        tx,
        reservationId: reservationId,
        businessId: booking.businessId,
        entry: audit,
      );
    });
  }
}
