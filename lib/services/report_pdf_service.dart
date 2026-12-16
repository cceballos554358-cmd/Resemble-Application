import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../models/transaction_model.dart';
import '../utils/date_helpers.dart';

class ReportPdfService {
  static const List<String> _weekdays = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];

  static Future<Uint8List> generateBusinessReport({
    required String businessName,
    required DateTime generatedAt,
    required double totalRevenue,
    required int totalReservations,
    required int completedRentals,
    required int activeRentals,
    required int pendingRequests,
    required int inventoryCount,
    required List<MapEntry<String, int>> topRentedCostumes,
    required Map<int, double> weekdayRevenue,
    required List<TransactionModel> transactions,
  }) async {
    final document = pw.Document();
    document.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        maxPages: transactions.length + 10,
        header: (_) => pw.Container(
          alignment: pw.Alignment.centerLeft,
          margin: const pw.EdgeInsets.only(bottom: 12),
          child: pw.Text(
            businessName,
            style: const pw.TextStyle(
              fontSize: 12,
              fontWeight: pw.FontWeight.bold,
              color: PdfColors.deepPurple,
            ),
          ),
        ),
        footer: (context) => pw.Container(
          alignment: pw.Alignment.centerRight,
          margin: const pw.EdgeInsets.only(top: 12),
          child: pw.Text(
            'Page ${context.pageNumber} of ${context.pagesCount}',
            style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey600),
          ),
        ),
        build: (_) => [
          pw.Text(
            'Business Performance Report',
            style: const pw.TextStyle(
              fontSize: 22,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
          pw.SizedBox(height: 4),
          pw.Text(
            'Generated ${DateHelpers.formatDateTime(generatedAt)}',
            style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700),
          ),
          pw.SizedBox(height: 20),
          _sectionTitle('Summary'),
          _table(
            ['Metric', 'Value'],
            [
              ['Paid revenue', _formatCurrency(totalRevenue)],
              ['Total bookings', '$totalReservations'],
              ['Completed rentals', '$completedRentals'],
              ['Active rentals', '$activeRentals'],
              ['Pending requests', '$pendingRequests'],
              ['Costumes in inventory', '$inventoryCount'],
            ],
            columnWidths: const {
              0: pw.FlexColumnWidth(2),
              1: pw.FlexColumnWidth(1),
            },
          ),
          pw.SizedBox(height: 20),
          _sectionTitle('Paid Revenue by Weekday'),
          pw.Text(
            'Totals include all recorded paid transactions, grouped by the weekday they were recorded.',
            style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700),
          ),
          pw.SizedBox(height: 8),
          _table(
            ['Weekday', 'Revenue'],
            [
              for (var day = 1; day <= _weekdays.length; day++)
                [_weekdays[day - 1], _formatCurrency(weekdayRevenue[day] ?? 0)],
            ],
            columnWidths: const {
              0: pw.FlexColumnWidth(2),
              1: pw.FlexColumnWidth(1),
            },
          ),
          pw.SizedBox(height: 20),
          _sectionTitle('Most Rented Costumes'),
          _table(
            ['Costume', 'Units rented'],
            [
              for (final entry in topRentedCostumes.take(5))
                [entry.key, '${entry.value}'],
            ],
            emptyMessage: 'No rental activity recorded.',
            columnWidths: const {
              0: pw.FlexColumnWidth(2),
              1: pw.FlexColumnWidth(1),
            },
          ),
          pw.SizedBox(height: 20),
          _sectionTitle('Transaction History'),
          _table(
            ['Reference', 'Date', 'Method', 'Status', 'Amount'],
            [
              for (final transaction in transactions)
                [
                  transaction.paymentReference,
                  DateHelpers.formatShort(transaction.transactionDate),
                  transaction.paymentMethod,
                  transaction.paymentStatus,
                  _formatCurrency(transaction.amount),
                ],
            ],
            emptyMessage: 'No transactions recorded.',
            columnWidths: const {
              0: pw.FlexColumnWidth(1.5),
              1: pw.FlexColumnWidth(1.2),
              2: pw.FlexColumnWidth(1.2),
              3: pw.FlexColumnWidth(1),
              4: pw.FlexColumnWidth(1.2),
            },
          ),
        ],
      ),
    );
    return document.save();
  }

  static pw.Widget _sectionTitle(String title) => pw.Padding(
    padding: const pw.EdgeInsets.only(bottom: 8),
    child: pw.Text(
      title,
      style: const pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold),
    ),
  );

  static pw.Widget _table(
    List<String> headings,
    List<List<String>> rows, {
    required Map<int, pw.TableColumnWidth> columnWidths,
    String? emptyMessage,
  }) {
    final dataRows = rows.isEmpty && emptyMessage != null
        ? [
            [emptyMessage, ...List<String>.filled(headings.length - 1, '')],
          ]
        : rows;
    return pw.Table(
      border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.5),
      columnWidths: columnWidths,
      children: [
        _tableRow(headings, isHeader: true),
        for (final row in dataRows) _tableRow(row),
      ],
    );
  }

  static pw.TableRow _tableRow(List<String> cells, {bool isHeader = false}) {
    return pw.TableRow(
      repeat: isHeader,
      decoration: isHeader
          ? const pw.BoxDecoration(color: PdfColors.grey200)
          : null,
      children: [
        for (final cell in cells)
          pw.Padding(
            padding: const pw.EdgeInsets.all(6),
            child: pw.Text(
              cell,
              style: isHeader
                  ? const pw.TextStyle(
                      fontSize: 8,
                      fontWeight: pw.FontWeight.bold,
                    )
                  : const pw.TextStyle(
                      fontSize: 8,
                      fontWeight: pw.FontWeight.normal,
                    ),
            ),
          ),
      ],
    );
  }

  static String _formatCurrency(double amount) =>
      'PHP ${amount.toStringAsFixed(2)}';
}
