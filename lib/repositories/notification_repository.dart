import '../models/notification_model.dart';
import '../services/firestore_service.dart';

class NotificationRepository {
  final FirestoreService _firestoreService;
  static const String collectionName = 'notifications';

  NotificationRepository({FirestoreService? firestoreService})
      : _firestoreService = firestoreService ?? FirestoreService();

  Stream<List<NotificationModel>> streamUserNotifications(String userId) {
    return _firestoreService
        .collection(collectionName)
        .where('userId', isEqualTo: userId)
        .snapshots()
        .map((snapshot) {
      final list = snapshot.docs
          .map((doc) => NotificationModel.fromMap(doc.data(), doc.id))
          .toList();
      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return list;
    });
  }

  Future<void> createNotification(NotificationModel notification) async {
    await _firestoreService
        .collection(collectionName)
        .doc(notification.notificationId)
        .set(notification.toMap());
  }

  Future<void> markAsRead(String notificationId) async {
    await _firestoreService
        .collection(collectionName)
        .doc(notificationId)
        .update({'isRead': true});
  }
}
