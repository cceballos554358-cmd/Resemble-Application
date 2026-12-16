import '../models/store_settings_model.dart';
import '../services/firestore_service.dart';
import '../utils/constants.dart';

class StoreSettingsRepository {
  final FirestoreService _firestoreService;
  static const String collectionName = 'store_settings';
  static const String defaultDocId = 'default';

  StoreSettingsRepository({FirestoreService? firestoreService})
      : _firestoreService = firestoreService ?? FirestoreService();

  Stream<StoreSettingsModel> streamSettings([String businessId = defaultDocId]) {
    return _firestoreService
        .collection(collectionName)
        .doc(businessId)
        .snapshots()
        .map((doc) {
      if (!doc.exists || doc.data() == null) {
        return StoreSettingsModel(businessId: businessId);
      }
      return StoreSettingsModel.fromMap(doc.data()!, doc.id);
    });
  }

  Future<StoreSettingsModel> getSettings([String businessId = defaultDocId]) async {
    final doc = await _firestoreService
        .collection(collectionName)
        .doc(businessId)
        .get()
        .timeout(const Duration(seconds: 10));
    if (!doc.exists || doc.data() == null) {
      return StoreSettingsModel(businessId: businessId);
    }
    return StoreSettingsModel.fromMap(doc.data()!, doc.id);
  }

  Future<void> saveSettings(StoreSettingsModel settings) async {
    await _firestoreService
        .collection(collectionName)
        .doc(settings.businessId)
        .set(settings.toMap())
        .timeout(const Duration(seconds: 10));
  }

  /// Compute hold expiration timestamp per Section 7 rules.
  static DateTime computeHoldExpiry({
    required DateTime now,
    required DateTime pickupDate,
    required String paymentMethod,
    required StoreSettingsModel settings,
  }) {
    if (paymentMethod == PaymentMethods.cash) {
      final hoursUntilPickup = pickupDate.difference(now).inHours;
      if (hoursUntilPickup <= 24) {
        return DateTime(now.year, now.month, now.day, 23, 59, 59);
      }
      final plusHold = now.add(Duration(hours: settings.cashHoldHours));
      final dayBefore = pickupDate.subtract(const Duration(days: 1));
      final noonBefore = DateTime(
        dayBefore.year,
        dayBefore.month,
        dayBefore.day,
        12,
        0,
      );
      return plusHold.isBefore(noonBefore) ? plusHold : noonBefore;
    }

    // Online transfer (GCash / Maribank / COD deposit)
    return now.add(Duration(hours: settings.onlineProofHoldHours));
  }
}
