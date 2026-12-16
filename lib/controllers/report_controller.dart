import '../models/costume_model.dart';
import '../models/reservation_model.dart';
import '../models/transaction_model.dart';
import '../repositories/transaction_repository.dart';
import '../utils/constants.dart';

class ReportController {
  final TransactionRepository _transactionRepository;

  ReportController({TransactionRepository? transactionRepository})
      : _transactionRepository =
            transactionRepository ?? TransactionRepository();

  Future<List<TransactionModel>> getBusinessTransactions(
      String businessId) async {
    return await _transactionRepository.getBusinessTransactions(businessId);
  }

  /// Compute performance metrics from real database records
  Map<String, dynamic> generateReportMetrics({
    required List<ReservationModel> reservations,
    required List<TransactionModel> transactions,
    required List<CostumeModel> costumes,
  }) {
    // 1. Total revenue strictly from paid transactions
    double totalRevenue = 0.0;
    for (final txn in transactions) {
      if (txn.paymentStatus == PaymentStatus.paid) {
        totalRevenue += txn.amount;
      }
    }

    // 2. Counts
    final completedRentals = reservations
        .where((r) => r.reservationStatus == ReservationStatus.returned)
        .length;
    final activeRentals = reservations
        .where((r) => r.reservationStatus == ReservationStatus.activeRental)
        .length;
    final pendingRequests = reservations
        .where((r) => r.reservationStatus == ReservationStatus.pending)
        .length;

    // 3. Most rented costume distribution
    final Map<String, int> costumeRentalCounts = {};
    for (final r in reservations) {
      if (r.reservationStatus != ReservationStatus.rejected &&
          r.reservationStatus != ReservationStatus.cancelled) {
        costumeRentalCounts[r.costumeName] =
            (costumeRentalCounts[r.costumeName] ?? 0) + r.quantity;
      }
    }

    // Sort top rented
    final sortedCostumes = costumeRentalCounts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    // 4. Monthly/daily distribution for revenue charts
    final Map<int, double> weekdayRevenue = {
      1: 0, // Mon
      2: 0, // Tue
      3: 0, // Wed
      4: 0, // Thu
      5: 0, // Fri
      6: 0, // Sat
      7: 0, // Sun
    };

    for (final txn in transactions) {
      if (txn.paymentStatus == PaymentStatus.paid) {
        final day = txn.transactionDate.weekday;
        weekdayRevenue[day] = (weekdayRevenue[day] ?? 0) + txn.amount;
      }
    }

    return {
      'totalRevenue': totalRevenue,
      'completedRentals': completedRentals,
      'activeRentals': activeRentals,
      'pendingRequests': pendingRequests,
      'totalReservations': reservations.length,
      'topRentedCostumes': sortedCostumes,
      'weekdayRevenue': weekdayRevenue,
    };
  }
}
