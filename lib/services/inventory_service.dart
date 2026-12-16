import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/costume_model.dart';
import '../repositories/costume_repository.dart';
import 'firestore_service.dart';

class InventoryService {
  final FirestoreService _firestoreService;

  InventoryService({FirestoreService? firestoreService})
      : _firestoreService = firestoreService ?? FirestoreService();

  /// Safely deduct available quantity upon pickup/handover
  Future<void> deductStock({
    required String costumeId,
    required int quantity,
  }) async {
    await _firestoreService.runTransaction((tx) async {
      final ref = _firestoreService
          .collection(CostumeRepository.collectionName)
          .doc(costumeId);
      final doc = await tx.get(ref);
      if (!doc.exists || doc.data() == null) {
        throw Exception('Costume not found');
      }

      final costume = CostumeModel.fromMap(doc.data()!, doc.id);
      final newAvailable = costume.availableQuantity - quantity;
      if (newAvailable < 0) {
        throw Exception('Cannot deduct below 0 available items');
      }

      tx.update(ref, {
        'availableQuantity': newAvailable,
        'updatedAt': Timestamp.now(),
      });
    });
  }

  /// Safely restore available quantity upon return
  Future<void> restoreStock({
    required String costumeId,
    required int quantity,
  }) async {
    await _firestoreService.runTransaction((tx) async {
      final ref = _firestoreService
          .collection(CostumeRepository.collectionName)
          .doc(costumeId);
      final doc = await tx.get(ref);
      if (!doc.exists || doc.data() == null) {
        throw Exception('Costume not found');
      }

      final costume = CostumeModel.fromMap(doc.data()!, doc.id);
      final newAvailable = costume.availableQuantity + quantity;
      // Cannot exceed total quantity
      final clamped = newAvailable > costume.totalQuantity
          ? costume.totalQuantity
          : newAvailable;

      tx.update(ref, {
        'availableQuantity': clamped,
        'updatedAt': Timestamp.now(),
      });
    });
  }
}
