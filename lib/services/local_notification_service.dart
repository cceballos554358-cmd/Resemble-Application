import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;
import '../models/reservation_model.dart';
import '../utils/constants.dart';

/// Local notification scheduler + in-app alert service.
/// Structured cleanly so FCM + Cloud Functions can be attached later
/// without rewriting booking or reminder logic.
class LocalNotificationService {
  static final LocalNotificationService instance = LocalNotificationService._();
  LocalNotificationService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;
  Future<void>? _initialization;

  Future<void> init() {
    if (_initialized) return Future<void>.value();
    return _initialization ??= _initialize();
  }

  Future<void> _initialize() async {
    try {
      tz_data.initializeTimeZones();
      const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
      const iosInit = DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      );
      await _plugin.initialize(
        settings: const InitializationSettings(
          android: androidInit,
          iOS: iosInit,
        ),
      );
      await _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >()
          ?.requestNotificationsPermission();
      await _plugin
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >()
          ?.requestPermissions(alert: true, badge: true, sound: true);
      _initialized = true;
    } on PlatformException catch (error) {
      debugPrint('Local notifications could not initialize: $error');
    } on MissingPluginException catch (error) {
      debugPrint(
        'Local notifications are unavailable on this platform: $error',
      );
    }
  }

  Future<void> showImmediateAlert({
    required int id,
    required String title,
    required String body,
  }) async {
    if (!_initialized) await init();
    if (!_initialized) return;
    try {
      const details = NotificationDetails(
        android: AndroidNotificationDetails(
          'resemble_alerts',
          'Resemble Alerts',
          channelDescription: 'Booking, payment, and return updates',
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: DarwinNotificationDetails(),
      );
      await _plugin.show(
        id: id,
        title: title,
        body: body,
        notificationDetails: details,
      );
    } on PlatformException catch (error) {
      debugPrint('Local notification could not be shown: $error');
    } on MissingPluginException catch (error) {
      debugPrint('Local notification plugin is unavailable: $error');
    }
  }

  Future<void> scheduleBookingReminders(ReservationModel booking) async {
    if (!_initialized) await init();
    if (!_initialized) return;

    await cancelBookingReminders(booking.reservationId);
    final baseId = booking.reservationId.hashCode & 0x0FFFFFFF;
    final now = DateTime.now();

    final activeStatus =
        booking.reservationStatus == ReservationStatus.pending ||
        booking.reservationStatus == ReservationStatus.approved;
    final unpaid =
        booking.paymentStatus == PaymentStatus.unpaid ||
        booking.paymentStatus == PaymentStatus.pending ||
        booking.paymentStatus == PaymentStatus.failed;
    if (activeStatus && unpaid && booking.holdExpiresAt != null) {
      final reminders = [
        (
          id: baseId + 1,
          offset: const Duration(hours: AppConstants.cashReminderHours),
          title: 'Reservation Hold Expires in 6 Hours',
        ),
        (
          id: baseId + 2,
          offset: const Duration(
            minutes: AppConstants.onlineProofReminderMinutes,
          ),
          title: 'Reservation Hold Expires in 30 Minutes',
        ),
      ];
      for (final reminder in reminders) {
        final remindAt = booking.holdExpiresAt!.subtract(reminder.offset);
        if (!remindAt.isAfter(now)) continue;
        await _scheduleAt(
          id: reminder.id,
          scheduledDate: remindAt,
          title: reminder.title,
          body: booking.paymentMethod == PaymentMethods.cash
              ? 'Complete payment at the store for ${booking.costumeName} before your hold expires.'
              : 'Upload payment proof for ${booking.costumeName} before your hold expires.',
        );
      }
    }

    final canStillReturn =
        booking.reservationStatus != ReservationStatus.cancelled &&
        booking.reservationStatus != ReservationStatus.rejected &&
        booking.reservationStatus != ReservationStatus.expired &&
        booking.reservationStatus != ReservationStatus.returned;
    if (canStillReturn) {
      final reminders = [
        (id: baseId + 3, offset: const Duration(hours: 24)),
        (id: baseId + 4, offset: const Duration(hours: 6)),
      ];
      for (final reminder in reminders) {
        final remindAt = booking.returnDate.subtract(reminder.offset);
        if (!remindAt.isAfter(now)) continue;
        await _scheduleAt(
          id: reminder.id,
          scheduledDate: remindAt,
          title: 'Costume Return Reminder',
          body:
              '${booking.costumeName} is due for return soon. Schedule your return in My Bookings.',
        );
      }
    }
  }

  Future<void> cancelBookingReminders(String reservationId) async {
    if (!_initialized) return;
    final baseId = reservationId.hashCode & 0x0FFFFFFF;
    try {
      await _plugin.cancel(id: baseId + 1);
      await _plugin.cancel(id: baseId + 2);
      await _plugin.cancel(id: baseId + 3);
      await _plugin.cancel(id: baseId + 4);
    } on PlatformException catch (error) {
      debugPrint('Booking reminders could not be cancelled: $error');
    } on MissingPluginException catch (error) {
      debugPrint('Local notification plugin is unavailable: $error');
    }
  }

  Future<void> _scheduleAt({
    required int id,
    required DateTime scheduledDate,
    required String title,
    required String body,
  }) async {
    try {
      final tzDate = tz.TZDateTime.from(scheduledDate, tz.local);
      const details = NotificationDetails(
        android: AndroidNotificationDetails(
          'resemble_reminders',
          'Resemble Reminders',
          channelDescription: 'Payment hold and return reminders',
          importance: Importance.defaultImportance,
        ),
        iOS: DarwinNotificationDetails(),
      );
      await _plugin.zonedSchedule(
        id: id,
        title: title,
        body: body,
        scheduledDate: tzDate,
        notificationDetails: details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
    } on PlatformException catch (error) {
      debugPrint('Reminder could not be scheduled: $error');
    } on MissingPluginException catch (error) {
      debugPrint('Local notification plugin is unavailable: $error');
    }
  }
}
