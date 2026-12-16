import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/costume_model.dart';
import '../services/firestore_service.dart';

class CostumeRepository {
  final FirestoreService _firestoreService;
  static const String collectionName = 'costumes';

  CostumeRepository({FirestoreService? firestoreService})
      : _firestoreService = firestoreService ?? FirestoreService();

  Stream<List<CostumeModel>> streamActiveCostumes() {
    return _firestoreService
        .collection(collectionName)
        .where('isActive', isEqualTo: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => CostumeModel.fromMap(doc.data(), doc.id))
            .toList());
  }

  Future<List<CostumeModel>> getActiveCostumes() async {
    final query = await _firestoreService
        .collection(collectionName)
        .where('isActive', isEqualTo: true)
        .get();
    return query.docs
        .map((doc) => CostumeModel.fromMap(doc.data(), doc.id))
        .toList();
  }

  Stream<List<CostumeModel>> streamBusinessCostumes(String businessId) {
    return _firestoreService
        .collection(collectionName)
        .where('businessId', isEqualTo: businessId)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => CostumeModel.fromMap(doc.data(), doc.id))
            .toList());
  }

  Future<CostumeModel?> getCostumeById(String costumeId) async {
    final doc =
        await _firestoreService.collection(collectionName).doc(costumeId).get();
    if (!doc.exists || doc.data() == null) return null;
    return CostumeModel.fromMap(doc.data()!, doc.id);
  }

  Future<void> addCostume(CostumeModel costume) async {
    await _firestoreService
        .collection(collectionName)
        .doc(costume.costumeId)
        .set(costume.toMap());
  }

  Future<void> updateCostume(CostumeModel costume) async {
    await _firestoreService
        .collection(collectionName)
        .doc(costume.costumeId)
        .update(costume.toMap());
  }

  Future<void> archiveCostume(String costumeId) async {
    await _firestoreService
        .collection(collectionName)
        .doc(costumeId)
        .update({'isActive': false, 'updatedAt': Timestamp.now()});
  }

  Future<void> deleteCostume(String costumeId) async {
    await _firestoreService.collection(collectionName).doc(costumeId).delete();
  }
}
