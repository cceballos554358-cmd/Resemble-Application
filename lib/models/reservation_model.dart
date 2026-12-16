import 'package:cloud_firestore/cloud_firestore.dart';
import '../utils/constants.dart';
import 'saved_address_model.dart';

class AuditLogEntry {
  final String action;
  final String actorId;
  final String actorName;
  final DateTime timestamp;
  final String details;

  const AuditLogEntry({
    required this.action,
    required this.actorId,
    required this.actorName,
    required this.timestamp,
    this.details = '',
  });

  factory AuditLogEntry.fromMap(Map<String, dynamic> map) {
    final ts = map['timestamp'];
    return AuditLogEntry(
      action: map['action'] as String? ?? '',
      actorId: map['actorId'] as String? ?? '',
      actorName: map['actorName'] as String? ?? '',
      timestamp: ts is Timestamp
          ? ts.toDate()
          : (DateTime.tryParse(ts?.toString() ?? '') ?? DateTime.now()),
      details: map['details'] as String? ?? '',
    );
  }

  Map<String, dynamic> toMap() => {
    'action': action,
    'actorId': actorId,
    'actorName': actorName,
    'timestamp': Timestamp.fromDate(timestamp),
    'details': details,
  };
}

class ReservationModel {
  final String reservationId;
  final String customerId;
  final String customerName;
  final String customerEmail;
  final String businessId;
  final String costumeId;
  final String costumeName;
  final String costumeImageUrl;
  final String selectedSize;
  final int quantity;
  final DateTime pickupDate;
  final DateTime returnDate;
  final int rentalDuration; // days
  final double rentalFee;
  final double additionalFees;
  final double refundableDeposit;
  final double totalAmount;
  final String reservationStatus;
  final String paymentStatus;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? approvedAt;
  final DateTime? rejectedAt;
  final DateTime? pickupAt;
  final DateTime? returnedAt;

  // Date-change request fields
  final DateTime? requestedPickupDate;
  final DateTime? requestedReturnDate;
  final int? requestedDuration;
  final double? requestedRentalFee;
  final double? requestedTotalAmount;
  final String? dateChangeStatus; // 'pending', 'approved', 'declined'
  final DateTime? dateChangeRequestedAt;

  // Fulfillment & address (Section 6)
  final String fulfillmentType; // storePickup or delivery
  final SavedAddressModel? deliveryAddress;
  final bool addressChangeRequested;
  final SavedAddressModel? pendingDeliveryAddress;
  final double deliveryFee;
  final String deliveryStatus; // DeliveryStatus constants

  // Payment & manual transfer (Section 6)
  final String paymentMethod; // GCash, Maribank, COD, Cash
  final double amountDueNow;
  final double balanceDueLater;
  final double depositAmountLocked;
  final String depositFormulaText;
  final String? paymentProofUrl;
  final String? paymentReferenceNumber;
  final DateTime? proofUploadedAt;
  final String? paymentRejectionReason;
  final double? amountPaid;
  final double? balanceCollected;
  final bool paymentAmountMismatch;

  // Expiry & hold (Section 7)
  final DateTime? holdExpiresAt;
  final DateTime? expiredAt;

  // Return flow & admin inspection (Section 8)
  final String returnStatus; // ReturnStatus constants
  final String? returnOption; // ReturnOption constants
  final DateTime? preferredReturnDateTime;
  final String? meetUpLocation;
  final double? meetUpLat;
  final double? meetUpLng;
  final String? meetUpStatus; // MeetUpStatus constants
  final String? meetUpCounterNote;
  final String? returnCondition; // Good, Damaged, Missing items
  final String? returnInspectionNotes;
  final List<String> returnInspectionPhotos;
  final double lateFeeApplied;
  final String? depositDecision; // DepositDecision constants
  final double depositRefundAmount;
  final String? depositDecisionReason;
  final String? depositRefundMethod;
  final String? depositRefundStatus;

  // Audit & in-app notifications
  final List<AuditLogEntry> auditLog;
  final List<Map<String, dynamic>> inAppNotifications;

  ReservationModel({
    required this.reservationId,
    required this.customerId,
    this.customerName = '',
    this.customerEmail = '',
    required this.businessId,
    required this.costumeId,
    this.costumeName = '',
    this.costumeImageUrl = '',
    required this.selectedSize,
    required this.quantity,
    required this.pickupDate,
    required this.returnDate,
    required this.rentalDuration,
    required this.rentalFee,
    this.additionalFees = 0.0,
    this.refundableDeposit = 0.0,
    required this.totalAmount,
    this.reservationStatus = ReservationStatus.pending,
    this.paymentStatus = PaymentStatus.unpaid,
    DateTime? createdAt,
    DateTime? updatedAt,
    this.approvedAt,
    this.rejectedAt,
    this.pickupAt,
    this.returnedAt,
    this.requestedPickupDate,
    this.requestedReturnDate,
    this.requestedDuration,
    this.requestedRentalFee,
    this.requestedTotalAmount,
    this.dateChangeStatus,
    this.dateChangeRequestedAt,
    this.fulfillmentType = FulfillmentType.storePickup,
    this.deliveryAddress,
    this.addressChangeRequested = false,
    this.pendingDeliveryAddress,
    this.deliveryFee = 0.0,
    this.deliveryStatus = DeliveryStatus.notScheduled,
    this.paymentMethod = PaymentMethods.cash,
    this.amountDueNow = 0.0,
    this.balanceDueLater = 0.0,
    this.depositAmountLocked = 0.0,
    this.depositFormulaText = '',
    this.paymentProofUrl,
    this.paymentReferenceNumber,
    this.proofUploadedAt,
    this.paymentRejectionReason,
    this.amountPaid,
    this.balanceCollected,
    this.paymentAmountMismatch = false,
    this.holdExpiresAt,
    this.expiredAt,
    this.returnStatus = ReturnStatus.none,
    this.returnOption,
    this.preferredReturnDateTime,
    this.meetUpLocation,
    this.meetUpLat,
    this.meetUpLng,
    this.meetUpStatus,
    this.meetUpCounterNote,
    this.returnCondition,
    this.returnInspectionNotes,
    this.returnInspectionPhotos = const [],
    this.lateFeeApplied = 0.0,
    this.depositDecision,
    this.depositRefundAmount = 0.0,
    this.depositDecisionReason,
    this.depositRefundMethod,
    this.depositRefundStatus,
    this.auditLog = const [],
    this.inAppNotifications = const [],
  }) : createdAt = createdAt ?? DateTime.now(),
       updatedAt = updatedAt ?? DateTime.now();

  bool get hasPendingDateChange =>
      dateChangeStatus == DateChangeStatus.pending &&
      requestedPickupDate != null &&
      requestedReturnDate != null;

  bool get canRequestDateChange =>
      reservationStatus == ReservationStatus.approved ||
      reservationStatus == ReservationStatus.readyForPickup;

  bool get isDelivery => fulfillmentType == FulfillmentType.delivery;

  bool get hasPendingProof =>
      paymentStatus == PaymentStatus.pendingVerification &&
      (paymentProofUrl ?? '').isNotEmpty;

  bool get hasReturnNotice =>
      returnStatus != ReturnStatus.none &&
      returnStatus != ReturnStatus.completed;

  bool get isFullyPaid => paymentStatus == PaymentStatus.paid;

  bool get isReturnedAndPaid =>
      (reservationStatus == ReservationStatus.returned ||
          returnStatus == ReturnStatus.returned ||
          returnStatus == ReturnStatus.completed) &&
      (isFullyPaid ||
          paymentStatus == PaymentStatus.refunded ||
          paymentStatus == PaymentStatus.partiallyRefunded);

  factory ReservationModel.fromMap(Map<String, dynamic> data, String id) {
    DateTime parseDate(dynamic val, DateTime fallback) {
      if (val == null) return fallback;
      if (val is Timestamp) return val.toDate();
      return DateTime.tryParse(val.toString()) ?? fallback;
    }

    DateTime? parseNullableDate(dynamic val) {
      if (val == null) return null;
      if (val is Timestamp) return val.toDate();
      return DateTime.tryParse(val.toString());
    }

    final rawAddr = data['deliveryAddress'];
    final rawPendingAddr = data['pendingDeliveryAddress'];
    final rawAudit = data['auditLog'];
    final rawNotifs = data['inAppNotifications'];
    final rawPhotos = data['returnInspectionPhotos'];

    return ReservationModel(
      reservationId: id,
      customerId: data['customerId'] as String? ?? '',
      customerName: data['customerName'] as String? ?? '',
      customerEmail: data['customerEmail'] as String? ?? '',
      businessId: data['businessId'] as String? ?? '',
      costumeId: data['costumeId'] as String? ?? '',
      costumeName: data['costumeName'] as String? ?? '',
      costumeImageUrl: data['costumeImageUrl'] as String? ?? '',
      selectedSize: data['selectedSize'] as String? ?? 'Standard',
      quantity: (data['quantity'] is num)
          ? (data['quantity'] as num).toInt()
          : 1,
      pickupDate: parseDate(data['pickupDate'], DateTime.now()),
      returnDate: parseDate(
        data['returnDate'],
        DateTime.now().add(const Duration(days: 1)),
      ),
      rentalDuration: (data['rentalDuration'] is num)
          ? (data['rentalDuration'] as num).toInt()
          : 1,
      rentalFee: (data['rentalFee'] is num)
          ? (data['rentalFee'] as num).toDouble()
          : 0.0,
      additionalFees: (data['additionalFees'] is num)
          ? (data['additionalFees'] as num).toDouble()
          : 0.0,
      refundableDeposit: (data['refundableDeposit'] is num)
          ? (data['refundableDeposit'] as num).toDouble()
          : 0.0,
      totalAmount: (data['totalAmount'] is num)
          ? (data['totalAmount'] as num).toDouble()
          : 0.0,
      reservationStatus:
          data['reservationStatus'] as String? ?? ReservationStatus.pending,
      paymentStatus: data['paymentStatus'] as String? ?? PaymentStatus.unpaid,
      createdAt: parseDate(data['createdAt'], DateTime.now()),
      updatedAt: parseDate(data['updatedAt'], DateTime.now()),
      approvedAt: parseNullableDate(data['approvedAt']),
      rejectedAt: parseNullableDate(data['rejectedAt']),
      pickupAt: parseNullableDate(data['pickupAt']),
      returnedAt: parseNullableDate(data['returnedAt']),
      requestedPickupDate: parseNullableDate(data['requestedPickupDate']),
      requestedReturnDate: parseNullableDate(data['requestedReturnDate']),
      requestedDuration: (data['requestedDuration'] is num)
          ? (data['requestedDuration'] as num).toInt()
          : null,
      requestedRentalFee: (data['requestedRentalFee'] is num)
          ? (data['requestedRentalFee'] as num).toDouble()
          : null,
      requestedTotalAmount: (data['requestedTotalAmount'] is num)
          ? (data['requestedTotalAmount'] as num).toDouble()
          : null,
      dateChangeStatus: data['dateChangeStatus'] as String?,
      dateChangeRequestedAt: parseNullableDate(data['dateChangeRequestedAt']),
      fulfillmentType:
          data['fulfillmentType'] as String? ?? FulfillmentType.storePickup,
      deliveryAddress: rawAddr is Map<String, dynamic>
          ? SavedAddressModel.fromMap(rawAddr)
          : null,
      addressChangeRequested: data['addressChangeRequested'] as bool? ?? false,
      pendingDeliveryAddress: rawPendingAddr is Map<String, dynamic>
          ? SavedAddressModel.fromMap(rawPendingAddr)
          : null,
      deliveryFee: (data['deliveryFee'] is num)
          ? (data['deliveryFee'] as num).toDouble()
          : 0.0,
      deliveryStatus:
          data['deliveryStatus'] as String? ?? DeliveryStatus.notScheduled,
      paymentMethod: data['paymentMethod'] as String? ?? PaymentMethods.cash,
      amountDueNow: (data['amountDueNow'] is num)
          ? (data['amountDueNow'] as num).toDouble()
          : 0.0,
      balanceDueLater: (data['balanceDueLater'] is num)
          ? (data['balanceDueLater'] as num).toDouble()
          : 0.0,
      depositAmountLocked: (data['depositAmountLocked'] is num)
          ? (data['depositAmountLocked'] as num).toDouble()
          : 0.0,
      depositFormulaText: data['depositFormulaText'] as String? ?? '',
      paymentProofUrl: data['paymentProofUrl'] as String?,
      paymentReferenceNumber: data['paymentReferenceNumber'] as String?,
      proofUploadedAt: parseNullableDate(data['proofUploadedAt']),
      paymentRejectionReason: data['paymentRejectionReason'] as String?,
      amountPaid: (data['amountPaid'] is num)
          ? (data['amountPaid'] as num).toDouble()
          : null,
      balanceCollected: (data['balanceCollected'] is num)
          ? (data['balanceCollected'] as num).toDouble()
          : null,
      paymentAmountMismatch: data['paymentAmountMismatch'] as bool? ?? false,
      holdExpiresAt: parseNullableDate(data['holdExpiresAt']),
      expiredAt: parseNullableDate(data['expiredAt']),
      returnStatus: data['returnStatus'] as String? ?? ReturnStatus.none,
      returnOption: data['returnOption'] as String?,
      preferredReturnDateTime: parseNullableDate(
        data['preferredReturnDateTime'],
      ),
      meetUpLocation: data['meetUpLocation'] as String?,
      meetUpLat: (data['meetUpLat'] is num)
          ? (data['meetUpLat'] as num).toDouble()
          : null,
      meetUpLng: (data['meetUpLng'] is num)
          ? (data['meetUpLng'] as num).toDouble()
          : null,
      meetUpStatus: data['meetUpStatus'] as String?,
      meetUpCounterNote: data['meetUpCounterNote'] as String?,
      returnCondition: data['returnCondition'] as String?,
      returnInspectionNotes: data['returnInspectionNotes'] as String?,
      returnInspectionPhotos: rawPhotos is List
          ? rawPhotos.map((e) => e.toString()).toList()
          : const [],
      lateFeeApplied: (data['lateFeeApplied'] is num)
          ? (data['lateFeeApplied'] as num).toDouble()
          : 0.0,
      depositDecision: data['depositDecision'] as String?,
      depositRefundAmount: (data['depositRefundAmount'] is num)
          ? (data['depositRefundAmount'] as num).toDouble()
          : 0.0,
      depositDecisionReason: data['depositDecisionReason'] as String?,
      depositRefundMethod: data['depositRefundMethod'] as String?,
      depositRefundStatus: data['depositRefundStatus'] as String?,
      auditLog: rawAudit is List
          ? rawAudit
                .whereType<Map<String, dynamic>>()
                .map(AuditLogEntry.fromMap)
                .toList()
          : const [],
      inAppNotifications: rawNotifs is List
          ? rawNotifs.whereType<Map<String, dynamic>>().toList()
          : const [],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'reservationId': reservationId,
      'customerId': customerId,
      'customerName': customerName,
      'customerEmail': customerEmail,
      'businessId': businessId,
      'costumeId': costumeId,
      'costumeName': costumeName,
      'costumeImageUrl': costumeImageUrl,
      'selectedSize': selectedSize,
      'quantity': quantity,
      'pickupDate': Timestamp.fromDate(pickupDate),
      'returnDate': Timestamp.fromDate(returnDate),
      'rentalDuration': rentalDuration,
      'rentalFee': rentalFee,
      'additionalFees': additionalFees,
      'refundableDeposit': refundableDeposit,
      'totalAmount': totalAmount,
      'reservationStatus': reservationStatus,
      'paymentStatus': paymentStatus,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
      'approvedAt': approvedAt != null ? Timestamp.fromDate(approvedAt!) : null,
      'rejectedAt': rejectedAt != null ? Timestamp.fromDate(rejectedAt!) : null,
      'pickupAt': pickupAt != null ? Timestamp.fromDate(pickupAt!) : null,
      'returnedAt': returnedAt != null ? Timestamp.fromDate(returnedAt!) : null,
      if (requestedPickupDate != null)
        'requestedPickupDate': Timestamp.fromDate(requestedPickupDate!),
      if (requestedReturnDate != null)
        'requestedReturnDate': Timestamp.fromDate(requestedReturnDate!),
      if (requestedDuration != null) 'requestedDuration': requestedDuration,
      if (requestedRentalFee != null) 'requestedRentalFee': requestedRentalFee,
      if (requestedTotalAmount != null)
        'requestedTotalAmount': requestedTotalAmount,
      if (dateChangeStatus != null) 'dateChangeStatus': dateChangeStatus,
      if (dateChangeRequestedAt != null)
        'dateChangeRequestedAt': Timestamp.fromDate(dateChangeRequestedAt!),
      'fulfillmentType': fulfillmentType,
      if (deliveryAddress != null) 'deliveryAddress': deliveryAddress!.toMap(),
      'addressChangeRequested': addressChangeRequested,
      if (pendingDeliveryAddress != null)
        'pendingDeliveryAddress': pendingDeliveryAddress!.toMap(),
      'deliveryFee': deliveryFee,
      'deliveryStatus': deliveryStatus,
      'paymentMethod': paymentMethod,
      'amountDueNow': amountDueNow,
      'balanceDueLater': balanceDueLater,
      'depositAmountLocked': depositAmountLocked,
      'depositFormulaText': depositFormulaText,
      if (paymentProofUrl != null) 'paymentProofUrl': paymentProofUrl,
      if (paymentReferenceNumber != null)
        'paymentReferenceNumber': paymentReferenceNumber,
      if (proofUploadedAt != null)
        'proofUploadedAt': Timestamp.fromDate(proofUploadedAt!),
      if (paymentRejectionReason != null)
        'paymentRejectionReason': paymentRejectionReason,
      if (amountPaid != null) 'amountPaid': amountPaid,
      if (balanceCollected != null) 'balanceCollected': balanceCollected,
      'paymentAmountMismatch': paymentAmountMismatch,
      if (holdExpiresAt != null)
        'holdExpiresAt': Timestamp.fromDate(holdExpiresAt!),
      if (expiredAt != null) 'expiredAt': Timestamp.fromDate(expiredAt!),
      'returnStatus': returnStatus,
      if (returnOption != null) 'returnOption': returnOption,
      if (preferredReturnDateTime != null)
        'preferredReturnDateTime': Timestamp.fromDate(preferredReturnDateTime!),
      if (meetUpLocation != null) 'meetUpLocation': meetUpLocation,
      if (meetUpLat != null) 'meetUpLat': meetUpLat,
      if (meetUpLng != null) 'meetUpLng': meetUpLng,
      if (meetUpStatus != null) 'meetUpStatus': meetUpStatus,
      if (meetUpCounterNote != null) 'meetUpCounterNote': meetUpCounterNote,
      if (returnCondition != null) 'returnCondition': returnCondition,
      if (returnInspectionNotes != null)
        'returnInspectionNotes': returnInspectionNotes,
      if (returnInspectionPhotos.isNotEmpty)
        'returnInspectionPhotos': returnInspectionPhotos,
      'lateFeeApplied': lateFeeApplied,
      if (depositDecision != null) 'depositDecision': depositDecision,
      'depositRefundAmount': depositRefundAmount,
      if (depositDecisionReason != null)
        'depositDecisionReason': depositDecisionReason,
      if (depositRefundMethod != null)
        'depositRefundMethod': depositRefundMethod,
      if (depositRefundStatus != null)
        'depositRefundStatus': depositRefundStatus,
      'inAppNotifications': inAppNotifications,
    };
  }

  ReservationModel copyWith({
    String? reservationStatus,
    String? paymentStatus,
    DateTime? approvedAt,
    DateTime? rejectedAt,
    DateTime? pickupAt,
    DateTime? returnedAt,
    DateTime? updatedAt,
  }) {
    return ReservationModel(
      reservationId: reservationId,
      customerId: customerId,
      customerName: customerName,
      customerEmail: customerEmail,
      businessId: businessId,
      costumeId: costumeId,
      costumeName: costumeName,
      costumeImageUrl: costumeImageUrl,
      selectedSize: selectedSize,
      quantity: quantity,
      pickupDate: pickupDate,
      returnDate: returnDate,
      rentalDuration: rentalDuration,
      rentalFee: rentalFee,
      additionalFees: additionalFees,
      refundableDeposit: refundableDeposit,
      totalAmount: totalAmount,
      reservationStatus: reservationStatus ?? this.reservationStatus,
      paymentStatus: paymentStatus ?? this.paymentStatus,
      createdAt: createdAt,
      updatedAt: updatedAt ?? DateTime.now(),
      approvedAt: approvedAt ?? this.approvedAt,
      rejectedAt: rejectedAt ?? this.rejectedAt,
      pickupAt: pickupAt ?? this.pickupAt,
      returnedAt: returnedAt ?? this.returnedAt,
      requestedPickupDate: requestedPickupDate,
      requestedReturnDate: requestedReturnDate,
      requestedDuration: requestedDuration,
      requestedRentalFee: requestedRentalFee,
      requestedTotalAmount: requestedTotalAmount,
      dateChangeStatus: dateChangeStatus,
      dateChangeRequestedAt: dateChangeRequestedAt,
      fulfillmentType: fulfillmentType,
      deliveryAddress: deliveryAddress,
      addressChangeRequested: addressChangeRequested,
      pendingDeliveryAddress: pendingDeliveryAddress,
      deliveryFee: deliveryFee,
      deliveryStatus: deliveryStatus,
      paymentMethod: paymentMethod,
      amountDueNow: amountDueNow,
      balanceDueLater: balanceDueLater,
      depositAmountLocked: depositAmountLocked,
      depositFormulaText: depositFormulaText,
      paymentProofUrl: paymentProofUrl,
      paymentReferenceNumber: paymentReferenceNumber,
      proofUploadedAt: proofUploadedAt,
      paymentRejectionReason: paymentRejectionReason,
      amountPaid: amountPaid,
      balanceCollected: balanceCollected,
      paymentAmountMismatch: paymentAmountMismatch,
      holdExpiresAt: holdExpiresAt,
      expiredAt: expiredAt,
      returnStatus: returnStatus,
      returnOption: returnOption,
      preferredReturnDateTime: preferredReturnDateTime,
      meetUpLocation: meetUpLocation,
      meetUpLat: meetUpLat,
      meetUpLng: meetUpLng,
      meetUpStatus: meetUpStatus,
      meetUpCounterNote: meetUpCounterNote,
      returnCondition: returnCondition,
      returnInspectionNotes: returnInspectionNotes,
      returnInspectionPhotos: returnInspectionPhotos,
      lateFeeApplied: lateFeeApplied,
      depositDecision: depositDecision,
      depositRefundAmount: depositRefundAmount,
      depositDecisionReason: depositDecisionReason,
      depositRefundMethod: depositRefundMethod,
      depositRefundStatus: depositRefundStatus,
      auditLog: auditLog,
      inAppNotifications: inAppNotifications,
    );
  }
}
