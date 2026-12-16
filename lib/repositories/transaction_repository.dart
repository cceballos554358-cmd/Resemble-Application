import '../models/transaction_model.dart';
import '../services/firestore_service.dart';

class TransactionRepository {
  final FirestoreService _firestoreService;
  static const String collectionName = 'transactions';

  TransactionRepository({FirestoreService? firestoreService})
      : _firestoreService = firestoreService ?? FirestoreService();

  Future<void> createTransaction(TransactionModel transaction) async {
    await _firestoreService
        .collection(collectionName)
        .doc(transaction.transactionId)
        .set(transaction.toMap());
  }

  Stream<List<TransactionModel>> streamCustomerTransactions(String customerId) {
    return _firestoreService
        .collection(collectionName)
        .where('customerId', isEqualTo: customerId)
        .snapshots()
        .map((snapshot) {
      final list = snapshot.docs
          .map((doc) => TransactionModel.fromMap(doc.data(), doc.id))
          .toList();
      list.sort((a, b) => b.transactionDate.compareTo(a.transactionDate));
      return list;
    });
  }

  Stream<List<TransactionModel>> streamBusinessTransactions(String businessId) {
    return _firestoreService
        .collection(collectionName)
        .where('businessId', isEqualTo: businessId)
        .snapshots()
        .map((snapshot) {
      final list = snapshot.docs
          .map((doc) => TransactionModel.fromMap(doc.data(), doc.id))
          .toList();
      list.sort((a, b) => b.transactionDate.compareTo(a.transactionDate));
      return list;
    });
  }

  Future<List<TransactionModel>> getCustomerReservationTransactions({
    required String customerId,
    required String reservationId,
  }) async {
    final snapshot = await _firestoreService
        .collection(collectionName)
        .where('customerId', isEqualTo: customerId)
        .get();
    final transactions = snapshot.docs
        .map((doc) => TransactionModel.fromMap(doc.data(), doc.id))
        .where((transaction) => transaction.reservationId == reservationId)
        .toList()
      ..sort((a, b) => b.transactionDate.compareTo(a.transactionDate));
    return transactions;
  }

  Future<List<TransactionModel>> getBusinessTransactions(
      String businessId) async {
    final query = await _firestoreService
        .collection(collectionName)
        .where('businessId', isEqualTo: businessId)
        .get();

    final list = query.docs
        .map((doc) => TransactionModel.fromMap(doc.data(), doc.id))
        .toList();
    list.sort((a, b) => b.transactionDate.compareTo(a.transactionDate));
    return list;
  }
}
