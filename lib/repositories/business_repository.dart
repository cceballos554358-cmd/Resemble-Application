import '../models/business_model.dart';
import '../services/firestore_service.dart';

class BusinessRepository {
  final FirestoreService _firestoreService;
  static const String collectionName = 'businesses';

  BusinessRepository({FirestoreService? firestoreService})
      : _firestoreService = firestoreService ?? FirestoreService();

  Future<void> createBusiness(BusinessModel business) async {
    await _firestoreService
        .collection(collectionName)
        .doc(business.businessId)
        .set(business.toMap());
  }

  Future<BusinessModel?> getBusinessById(String businessId) async {
    final doc = await _firestoreService
        .collection(collectionName)
        .doc(businessId)
        .get();
    if (!doc.exists || doc.data() == null) return null;
    return BusinessModel.fromMap(doc.data()!, doc.id);
  }

  Future<BusinessModel?> getBusinessByOwnerId(String ownerId) async {
    final query = await _firestoreService
        .collection(collectionName)
        .where('ownerId', isEqualTo: ownerId)
        .limit(1)
        .get();
    if (query.docs.isEmpty) return null;
    return BusinessModel.fromMap(query.docs.first.data(), query.docs.first.id);
  }

  Stream<BusinessModel?> streamBusinessByOwnerId(String ownerId) {
    return _firestoreService
        .collection(collectionName)
        .where('ownerId', isEqualTo: ownerId)
        .limit(1)
        .snapshots()
        .map((snapshot) {
      if (snapshot.docs.isEmpty) return null;
      return BusinessModel.fromMap(
          snapshot.docs.first.data(), snapshot.docs.first.id);
    });
  }

  Future<void> updateBusiness(BusinessModel business) async {
    await _firestoreService
        .collection(collectionName)
        .doc(business.businessId)
        .update(business.toMap());
  }
}
