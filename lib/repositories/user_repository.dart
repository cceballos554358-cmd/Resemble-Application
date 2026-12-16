import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/user_model.dart';
import '../services/firestore_service.dart';

class UserRepository {
  final FirestoreService _firestoreService;
  static const String collectionName = 'users';

  UserRepository({FirestoreService? firestoreService})
      : _firestoreService = firestoreService ?? FirestoreService();

  Future<void> createUser(UserModel user) async {
    await _firestoreService
        .collection(collectionName)
        .doc(user.userId)
        .set(user.toMap());
  }

  Future<UserModel?> getUserById(String userId) async {
    final doc =
        await _firestoreService.collection(collectionName).doc(userId).get();
    if (!doc.exists || doc.data() == null) return null;
    return UserModel.fromMap(doc.data()!, doc.id);
  }

  Stream<UserModel?> streamUser(String userId) {
    return _firestoreService
        .collection(collectionName)
        .doc(userId)
        .snapshots()
        .map((snapshot) {
      if (!snapshot.exists || snapshot.data() == null) return null;
      return UserModel.fromMap(snapshot.data()!, snapshot.id);
    });
  }

  Future<void> updateUser(UserModel user) async {
    await _firestoreService
        .collection(collectionName)
        .doc(user.userId)
        .update(user.toMap());
  }

  Future<void> updateUserFields(
      String userId, Map<String, dynamic> fields) async {
    fields['updatedAt'] = Timestamp.now();
    await _firestoreService
        .collection(collectionName)
        .doc(userId)
        .update(fields);
  }
}
