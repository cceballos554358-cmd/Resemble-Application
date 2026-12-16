import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../models/reservation_model.dart';
import '../models/store_settings_model.dart';
import '../repositories/reservation_repository.dart';
import '../services/firestore_service.dart';
import '../utils/constants.dart';
import 'local_notification_service.dart';

/// Checks reservation hold expiries, repeat-abuse cash thresholds, and
/// overdue admin proof verifications on app launch, resume, and periodic ticks.
class ExpiryMonitorService {
  final FirestoreService _firestore;
  Timer? _timer;
  bool _isRunning = false;

  ExpiryMonitorService({FirestoreService? firestore})
    : _firestore = firestore ?? FirestoreService();

  void startPeriodicChecks({
    required String? Function() getUserId,
    required String? Function() getBusinessId,
    required bool Function() isBusinessOwner,
    required StoreSettingsModel Function() getSettings,
  }) {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(minutes: 2), (_) {
      runCheck(
        userId: getUserId(),
        businessId: getBusinessId(),
        isBusinessOwner: isBusinessOwner(),
        settings: getSettings(),
      );
    });
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
  }

  Future<void> runCheck({
    required String? userId,
    String? businessId,
    required bool isBusinessOwner,
    required StoreSettingsModel settings,
  }) async {
    if (userId == null || userId.isEmpty || _isRunning) return;
    _isRunning = true;
    try {
      final now = DateTime.now();
      final col = _firestore.collection(ReservationRepository.collectionName);
      final query = isBusinessOwner
          ? await col
                .where('businessId', isEqualTo: businessId)
                .get()
                .timeout(const Duration(seconds: 8))
          : await col
                .where('customerId', isEqualTo: userId)
                .get()
                .timeout(const Duration(seconds: 8));

      final reservations = query.docs
          .map((d) => ReservationModel.fromMap(d.data(), d.id))
          .toList();

      int expiredCashInWindow = 0;
      final windowCutoff = now.subtract(
        Duration(days: settings.cashAbuseWindowDays),
      );
      for (final res in reservations) {
        // Count expired cash bookings in abuse window for customer
        if (!isBusinessOwner &&
            res.reservationStatus == ReservationStatus.expired &&
            res.paymentMethod == PaymentMethods.cash &&
            (res.expiredAt ?? res.updatedAt).isAfter(windowCutoff)) {
          expiredCashInWindow++;
        }

        // Never auto-expire paid or pendingVerification holds
        final isUnpaidHold =
            res.paymentStatus == PaymentStatus.unpaid ||
            res.paymentStatus == PaymentStatus.pending ||
            res.paymentStatus == PaymentStatus.failed;
        final isActiveHoldStatus =
            res.reservationStatus == ReservationStatus.pending ||
            res.reservationStatus == ReservationStatus.approved;

        if (isActiveHoldStatus &&
            isUnpaidHold &&
            res.holdExpiresAt != null &&
            now.isAfter(res.holdExpiresAt!)) {
          final expired = await _expireBooking(res, now);
          if (!expired) continue;
          await LocalNotificationService.instance.cancelBookingReminders(
            res.reservationId,
          );

          if (!isBusinessOwner && res.paymentMethod == PaymentMethods.cash) {
            expiredCashInWindow++;
          }

          if (!isBusinessOwner) {
            await LocalNotificationService.instance.showImmediateAlert(
              id: res.reservationId.hashCode & 0x0FFFFFFF,
              title: 'Booking Expired',
              body:
                  'Your hold for ${res.costumeName} expired because payment was not completed in time.',
            );
          }
        }

        // Record each overdue threshold once; the owner shell surfaces it in-app.
        if (isBusinessOwner &&
            res.paymentStatus == PaymentStatus.pendingVerification &&
            res.proofUploadedAt != null) {
          final hoursWaiting = now.difference(res.proofUploadedAt!).inHours;
          for (final threshold in [
            AppConstants.adminVerifyReminderHours,
            AppConstants.adminVerifyOverdueHours,
          ]) {
            if (hoursWaiting >= threshold) {
              await _recordOverdueNotification(res, threshold, now);
            }
          }
        }
      }

      if (!isBusinessOwner &&
          expiredCashInWindow >= settings.cashAbuseThreshold) {
        await _firestore.collection('users').doc(userId).update({
          'requireOnlineDeposit': true,
          'updatedAt': Timestamp.fromDate(now),
        });
      }
    } on FirebaseException catch (error) {
      debugPrint('Expiry monitor Firestore check failed: $error');
    } on Exception catch (error) {
      debugPrint('Expiry monitor check failed: $error');
    } finally {
      _isRunning = false;
    }
  }

  Future<bool> _expireBooking(ReservationModel booking, DateTime now) {
    final reference = _firestore
        .collection(ReservationRepository.collectionName)
        .doc(booking.reservationId);
    return _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(reference);
      if (!snapshot.exists || snapshot.data() == null) return false;
      final current = ReservationModel.fromMap(snapshot.data()!, snapshot.id);
      final activeStatus =
          current.reservationStatus == ReservationStatus.pending ||
          current.reservationStatus == ReservationStatus.approved;
      final unpaid =
          current.paymentStatus == PaymentStatus.unpaid ||
          current.paymentStatus == PaymentStatus.pending ||
          current.paymentStatus == PaymentStatus.failed;
      if (!activeStatus ||
          !unpaid ||
          current.holdExpiresAt == null ||
          !now.isAfter(current.holdExpiresAt!)) {
        return false;
      }

      final notifications = [
        ...current.inAppNotifications,
        {
          'notificationId': 'expired_${booking.reservationId}',
          'title': 'Booking expired',
          'message':
              'Your hold for ${current.costumeName} expired because payment was not completed in time.',
          'targetRole': UserRoles.customer,
          'createdAt': Timestamp.fromDate(now),
          'isRead': false,
        },
      ];
      transaction.update(reference, {
        'reservationStatus': ReservationStatus.expired,
        'expiredAt': Timestamp.fromDate(now),
        'inAppNotifications': notifications,
        'updatedAt': Timestamp.fromDate(now),
      });
      return true;
    });
  }

  Future<void> _recordOverdueNotification(
    ReservationModel booking,
    int thresholdHours,
    DateTime now,
  ) async {
    final reference = _firestore
        .collection(ReservationRepository.collectionName)
        .doc(booking.reservationId);
    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(reference);
      if (!snapshot.exists || snapshot.data() == null) return;
      final current = ReservationModel.fromMap(snapshot.data()!, snapshot.id);
      final notificationId =
          'verification_${booking.reservationId}_${thresholdHours}h';
      final alreadyRecorded = current.inAppNotifications.any(
        (notification) => notification['notificationId'] == notificationId,
      );
      if (alreadyRecorded ||
          current.paymentStatus != PaymentStatus.pendingVerification ||
          current.proofUploadedAt == null ||
          now.difference(current.proofUploadedAt!).inHours < thresholdHours) {
        return;
      }

      final notification = <String, dynamic>{
        'notificationId': notificationId,
        'title': 'Payment proof awaiting verification',
        'message':
            '${current.costumeName} payment proof has been waiting over $thresholdHours hours.',
        'targetRole': UserRoles.businessOwner,
        'createdAt': Timestamp.fromDate(now),
        'isRead': false,
      };
      transaction.update(reference, {
        'inAppNotifications': [...current.inAppNotifications, notification],
        'updatedAt': Timestamp.fromDate(now),
      });
    });
  }
}
