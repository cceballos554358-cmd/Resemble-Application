import 'package:uuid/uuid.dart';
import '../models/notification_model.dart';
import '../repositories/notification_repository.dart';

class NotificationService {
  final NotificationRepository _repository;

  NotificationService({NotificationRepository? repository})
      : _repository = repository ?? NotificationRepository();

  Future<void> sendNotification({
    required String userId,
    required String title,
    required String message,
    String type = 'general',
    String? relatedReservationId,
  }) async {
    final notification = NotificationModel(
      notificationId: const Uuid().v4(),
      userId: userId,
      title: title,
      message: message,
      notificationType: type,
      relatedReservationId: relatedReservationId,
      isRead: false,
      createdAt: DateTime.now(),
    );
    await _repository.createNotification(notification);
  }
}
