import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:resemble/models/transaction_model.dart';
import 'package:resemble/services/report_pdf_service.dart';
import 'package:resemble/utils/constants.dart';

void main() {
  test('generates a valid PDF report with no transactions', () async {
    final bytes = await ReportPdfService.generateBusinessReport(
      businessName: 'Sample Boutique',
      generatedAt: DateTime(2026, 12, 7, 17, 0),
      totalRevenue: 0,
      totalReservations: 0,
      completedRentals: 0,
      activeRentals: 0,
      pendingRequests: 0,
      inventoryCount: 0,
      topRentedCostumes: const [],
      weekdayRevenue: const {},
      transactions: const [],
    );

    expect(utf8.decode(bytes.take(5).toList()), '%PDF-');
    expect(bytes.length, greaterThan(100));
  });

  test('generates a PDF report containing transaction rows', () async {
    final transaction = TransactionModel(
      transactionId: 'transaction-1',
      reservationId: 'reservation-1',
      customerId: 'customer-1',
      businessId: 'business-1',
      amount: 1250,
      paymentMethod: 'Cash',
      paymentReference: 'PAY-001',
      paymentStatus: PaymentStatus.paid,
      transactionDate: DateTime(2026, 12, 6),
    );

    final bytes = await ReportPdfService.generateBusinessReport(
      businessName: 'Sample Boutique',
      generatedAt: DateTime(2026, 12, 7),
      totalRevenue: 1250,
      totalReservations: 1,
      completedRentals: 1,
      activeRentals: 0,
      pendingRequests: 0,
      inventoryCount: 2,
      topRentedCostumes: const [MapEntry('Festival Costume', 1)],
      weekdayRevenue: const {7: 1250},
      transactions: [transaction],
    );

    expect(utf8.decode(bytes.take(5).toList()), '%PDF-');
    expect(bytes.length, greaterThan(100));
  });
}
