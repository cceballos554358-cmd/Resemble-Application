import 'package:cloud_firestore/cloud_firestore.dart';
import '../utils/constants.dart';

class TransactionModel {
  final String transactionId;
  final String reservationId;
  final String customerId;
  final String businessId;
  final double amount;
  final double? cashTendered;
  final double? changeGiven;
  final String paymentMethod;
  final String paymentReference;
  final String paymentStatus;
  final DateTime transactionDate;
  final DateTime createdAt;

  TransactionModel({
    required this.transactionId,
    required this.reservationId,
    required this.customerId,
    required this.businessId,
    required this.amount,
    this.cashTendered,
    this.changeGiven,
    required this.paymentMethod,
    required this.paymentReference,
    this.paymentStatus = PaymentStatus.paid,
    DateTime? transactionDate,
    DateTime? createdAt,
  })  : transactionDate = transactionDate ?? DateTime.now(),
        createdAt = createdAt ?? DateTime.now();

  factory TransactionModel.fromMap(Map<String, dynamic> data, String id) {
    DateTime parseDate(dynamic val, DateTime fallback) {
      if (val == null) return fallback;
      if (val is Timestamp) return val.toDate();
      return DateTime.tryParse(val.toString()) ?? fallback;
    }

    return TransactionModel(
      transactionId: id,
      reservationId: data['reservationId'] as String? ?? '',
      customerId: data['customerId'] as String? ?? '',
      businessId: data['businessId'] as String? ?? '',
      amount:
          (data['amount'] is num) ? (data['amount'] as num).toDouble() : 0.0,
      cashTendered: (data['cashTendered'] is num)
          ? (data['cashTendered'] as num).toDouble()
          : null,
      changeGiven: (data['changeGiven'] is num)
          ? (data['changeGiven'] as num).toDouble()
          : null,
      paymentMethod: data['paymentMethod'] as String? ?? 'Simulated Payment',
      paymentReference: data['paymentReference'] as String? ?? '',
      paymentStatus: data['paymentStatus'] as String? ?? PaymentStatus.paid,
      transactionDate: parseDate(data['transactionDate'], DateTime.now()),
      createdAt: parseDate(data['createdAt'], DateTime.now()),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'transactionId': transactionId,
      'reservationId': reservationId,
      'customerId': customerId,
      'businessId': businessId,
      'amount': amount,
      if (cashTendered != null) 'cashTendered': cashTendered,
      if (changeGiven != null) 'changeGiven': changeGiven,
      'paymentMethod': paymentMethod,
      'paymentReference': paymentReference,
      'paymentStatus': paymentStatus,
      'transactionDate': Timestamp.fromDate(transactionDate),
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }
}
