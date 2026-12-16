class AppConstants {
  static const String appName = 'Resemble';
  static const String appTagline = 'Reveal Another Side of You';

  // Shared preferences keys
  static const String prefOnboardingCompleted = 'onboarding_completed';
  static const String prefFavoriteCostumeIds = 'favorite_costume_ids';

  // Default fees & policy rules
  static const double defaultRefundableDeposit = 500.0;
  static const double defaultCleaningFee = 100.0;

  // Rental policy & expiry starter constants
  static const int dateChangeCutoffHours = 24;
  static const int lateReturnGraceHours = 2;
  static const double lateReturnDailyFeeMultiplier = 1.0;
  static const double defaultDepositPercentage = 30.0;
  static const int codCancelCutoffHours = 48;
  static const int cashHoldHours = 24;
  static const int onlineProofHoldHours = 2;
  static const int onlineProofReminderMinutes = 30;
  static const int cashReminderHours = 6;
  static const int proofResubmitHours = 12;
  static const int adminVerifyReminderHours = 12;
  static const int adminVerifyOverdueHours = 24;
  static const int cashAbuseThreshold = 3;
  static const int cashAbuseWindowDays = 90;
}

class UserRoles {
  static const String customer = 'customer';
  static const String businessOwner = 'businessOwner';
}

class FulfillmentType {
  static const String storePickup = 'storePickup';
  static const String delivery = 'delivery';

  static String getLabel(String type) {
    return type == delivery ? 'Delivery' : 'Store Pickup';
  }
}

class PaymentMethods {
  static const String gcash = 'GCash';
  static const String maribank = 'Maribank';
  static const String cod = 'COD';
  static const String cash = 'Cash';

  static const List<String> all = [gcash, maribank, cod, cash];
}

class DepositType {
  static const String percentage = 'percentage';
  static const String fixed = 'fixed';
}

class ReservationStatus {
  static const String pending = 'pending';
  static const String approved = 'approved';
  static const String rejected = 'rejected';
  static const String readyForPickup = 'readyForPickup';
  static const String activeRental = 'activeRental';
  static const String returned = 'returned';
  static const String cancelled = 'cancelled';
  static const String expired = 'expired';

  static const List<String> all = [
    pending,
    approved,
    readyForPickup,
    activeRental,
    returned,
    rejected,
    cancelled,
    expired,
  ];

  static String getLabel(String status) {
    switch (status) {
      case pending:
        return 'Awaiting Approval';
      case approved:
        return 'Approved';
      case rejected:
        return 'Rejected';
      case readyForPickup:
        return 'Ready for Pickup';
      case activeRental:
        return 'Active Rental';
      case returned:
        return 'Returned';
      case cancelled:
        return 'Cancelled';
      case expired:
        return 'Expired';
      default:
        return status;
    }
  }
}

class DateChangeStatus {
  static const String pending = 'pending';
  static const String approved = 'approved';
  static const String declined = 'declined';

  static String getLabel(String status) {
    switch (status) {
      case pending:
        return 'Pending';
      case approved:
        return 'Approved';
      case declined:
        return 'Declined';
      default:
        return status;
    }
  }
}

class PaymentStatus {
  static const String unpaid = 'unpaid';
  static const String pending = 'pending';
  static const String pendingVerification = 'pendingVerification';
  static const String depositPaid = 'depositPaid';
  static const String paid = 'paid';
  static const String failed = 'failed';
  static const String refunded = 'refunded';
  static const String partiallyRefunded = 'partiallyRefunded';

  static String getLabel(String status) {
    switch (status) {
      case unpaid:
        return 'Unpaid';
      case pending:
        return 'Pending Payment';
      case pendingVerification:
        return 'Pending verification';
      case depositPaid:
        return 'Deposit paid';
      case paid:
        return 'Paid';
      case failed:
        return 'Failed';
      case refunded:
        return 'Refunded';
      case partiallyRefunded:
        return 'Partially refunded';
      default:
        return status;
    }
  }
}

class DeliveryStatus {
  static const String notScheduled = 'notScheduled';
  static const String forDelivery = 'forDelivery';
  static const String outForDelivery = 'outForDelivery';
  static const String delivered = 'delivered';

  static String getLabel(String status) {
    switch (status) {
      case forDelivery:
        return 'For delivery';
      case outForDelivery:
        return 'Out for delivery';
      case delivered:
        return 'Delivered';
      default:
        return 'Not scheduled';
    }
  }
}

class ReturnOption {
  static const String storeDropOff = 'storeDropOff';
  static const String meetUp = 'meetUp';
  static const String shopPickup = 'shopPickup';

  static String getLabel(String option) {
    switch (option) {
      case storeDropOff:
        return 'Return at Store';
      case meetUp:
        return 'Meet-up';
      case shopPickup:
        return 'Shop Pickup';
      default:
        return option;
    }
  }
}

class ReturnStatus {
  static const String none = 'none';
  static const String returnNotified = 'returnNotified';
  static const String returnScheduled = 'returnScheduled';
  static const String returned = 'returned';
  static const String underInspection = 'underInspection';
  static const String completed = 'completed';

  static String getLabel(String status) {
    switch (status) {
      case returnNotified:
        return 'Return notified';
      case returnScheduled:
        return 'Return scheduled';
      case returned:
        return 'Returned';
      case underInspection:
        return 'Under inspection';
      case completed:
        return 'Completed';
      default:
        return 'Not initiated';
    }
  }
}

class MeetUpStatus {
  static const String pending = 'pending';
  static const String confirmed = 'confirmed';
  static const String counterProposed = 'counterProposed';
  static const String declined = 'declined';

  static String getLabel(String status) {
    switch (status) {
      case confirmed:
        return 'Meet-up confirmed';
      case counterProposed:
        return 'Counter-proposed';
      case declined:
        return 'Declined';
      default:
        return 'Meet-up pending';
    }
  }
}

class ReturnCondition {
  static const String good = 'Good';
  static const String damaged = 'Damaged';
  static const String missingItems = 'Missing items';

  static const List<String> all = [good, damaged, missingItems];
}

class DepositDecision {
  static const String refundFull = 'refundFull';
  static const String refundPartial = 'refundPartial';
  static const String withhold = 'withhold';

  static String getLabel(String decision) {
    switch (decision) {
      case refundFull:
        return 'Refunded in full';
      case refundPartial:
        return 'Partially refunded';
      case withhold:
        return 'Withheld';
      default:
        return decision;
    }
  }
}
