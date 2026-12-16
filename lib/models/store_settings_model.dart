import '../utils/constants.dart';
import '../utils/currency_formatter.dart';

class DeliveryZone {
  final String id;
  final String city;
  final String province;
  final double fee;
  final bool isEnabled;

  const DeliveryZone({
    required this.id,
    required this.city,
    this.province = '',
    required this.fee,
    this.isEnabled = true,
  });

  factory DeliveryZone.fromMap(Map<String, dynamic> map) {
    return DeliveryZone(
      id: map['id'] as String? ?? '',
      city: map['city'] as String? ?? '',
      province: map['province'] as String? ?? '',
      fee: (map['fee'] is num) ? (map['fee'] as num).toDouble() : 0.0,
      isEnabled: map['isEnabled'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toMap() => {
    'id': id,
    'city': city,
    'province': province,
    'fee': fee,
    'isEnabled': isEnabled,
  };

  DeliveryZone copyWith({
    String? city,
    String? province,
    double? fee,
    bool? isEnabled,
  }) {
    return DeliveryZone(
      id: id,
      city: city ?? this.city,
      province: province ?? this.province,
      fee: fee ?? this.fee,
      isEnabled: isEnabled ?? this.isEnabled,
    );
  }
}

class DepositCalculation {
  final double amount;
  final String depositType;
  final double depositValue;
  final String explanation;

  const DepositCalculation({
    required this.amount,
    required this.depositType,
    required this.depositValue,
    required this.explanation,
  });
}

class StoreSettingsModel {
  static const String defaultStoreAddress =
      'Store address not set (edit in Admin > Settings)';
  static const String defaultStoreHours =
      'Mon-Sat 9:00 AM - 6:00 PM, Sunday closed';
  static const String defaultPayByDeadlineText =
      'Pay at the store before your reservation hold expires (see the expiry rules).';
  static const String defaultAccountPlaceholder = 'Account name not set';
  static const String defaultNumberPlaceholder = '0000 000 0000';

  final String businessId;
  final String storeAddress;
  final String storeHours;
  final String payByDeadlineText;

  // Payment accounts
  final String gcashAccountName;
  final String gcashNumber;
  final String gcashQrUrl;
  final String maribankAccountName;
  final String maribankNumber;
  final String maribankQrUrl;

  // Deposit configuration
  final String depositType; // DepositType.percentage or DepositType.fixed
  final double depositValue;
  final int codCancelCutoffHours;

  // Expiry & abuse configuration
  final int cashHoldHours;
  final int onlineProofHoldHours;
  final int proofResubmitHours;
  final int cashAbuseThreshold;
  final int cashAbuseWindowDays;

  final List<DeliveryZone> deliveryZones;

  const StoreSettingsModel({
    this.businessId = 'default',
    this.storeAddress = defaultStoreAddress,
    this.storeHours = defaultStoreHours,
    this.payByDeadlineText = defaultPayByDeadlineText,
    this.gcashAccountName = defaultAccountPlaceholder,
    this.gcashNumber = defaultNumberPlaceholder,
    this.gcashQrUrl = '',
    this.maribankAccountName = defaultAccountPlaceholder,
    this.maribankNumber = defaultNumberPlaceholder,
    this.maribankQrUrl = '',
    this.depositType = DepositType.percentage,
    this.depositValue = AppConstants.defaultDepositPercentage,
    this.codCancelCutoffHours = AppConstants.codCancelCutoffHours,
    this.cashHoldHours = AppConstants.cashHoldHours,
    this.onlineProofHoldHours = AppConstants.onlineProofHoldHours,
    this.proofResubmitHours = AppConstants.proofResubmitHours,
    this.cashAbuseThreshold = AppConstants.cashAbuseThreshold,
    this.cashAbuseWindowDays = AppConstants.cashAbuseWindowDays,
    this.deliveryZones = defaultZones,
  });

  static const List<DeliveryZone> defaultZones = [
    DeliveryZone(
      id: 'davao_city',
      city: 'Davao City',
      province: 'Davao del Sur',
      fee: 100.0,
    ),
    DeliveryZone(
      id: 'panabo_city',
      city: 'Panabo City',
      province: 'Davao del Norte',
      fee: 200.0,
    ),
    DeliveryZone(
      id: 'samal',
      city: 'Island Garden City of Samal',
      province: 'Davao del Norte',
      fee: 200.0,
    ),
    DeliveryZone(
      id: 'carmen',
      city: 'Carmen',
      province: 'Davao del Norte',
      fee: 200.0,
    ),
    DeliveryZone(
      id: 'santo_tomas',
      city: 'Santo Tomas',
      province: 'Davao del Norte',
      fee: 200.0,
    ),
    DeliveryZone(
      id: 'digos_city',
      city: 'Digos City',
      province: 'Davao del Sur',
      fee: 200.0,
    ),
    DeliveryZone(
      id: 'sta_cruz',
      city: 'Sta. Cruz',
      province: 'Davao del Sur',
      fee: 200.0,
    ),
  ];

  bool get isGcashConfigured =>
      gcashAccountName.trim().isNotEmpty &&
      gcashAccountName.trim() != defaultAccountPlaceholder &&
      gcashNumber.trim().isNotEmpty &&
      gcashNumber.trim() != defaultNumberPlaceholder;

  bool get isMaribankConfigured =>
      maribankAccountName.trim().isNotEmpty &&
      maribankAccountName.trim() != defaultAccountPlaceholder &&
      maribankNumber.trim().isNotEmpty &&
      maribankNumber.trim() != defaultNumberPlaceholder;

  bool isMethodConfigured(String method) {
    if (method == PaymentMethods.gcash) return isGcashConfigured;
    if (method == PaymentMethods.maribank) return isMaribankConfigured;
    if (method == PaymentMethods.cod) {
      return isGcashConfigured || isMaribankConfigured;
    }
    return true;
  }

  /// Normalize city/province string: lowercase, strip common accents, collapse whitespace.
  static String normalizeZoneText(String input) {
    const accents = {
      'á': 'a',
      'à': 'a',
      'â': 'a',
      'ä': 'a',
      'ã': 'a',
      'å': 'a',
      'é': 'e',
      'è': 'e',
      'ê': 'e',
      'ë': 'e',
      'í': 'i',
      'ì': 'i',
      'î': 'i',
      'ï': 'i',
      'ó': 'o',
      'ò': 'o',
      'ô': 'o',
      'ö': 'o',
      'õ': 'o',
      'ú': 'u',
      'ù': 'u',
      'û': 'u',
      'ü': 'u',
      'ñ': 'n',
      'ç': 'c',
    };
    final lower = input.toLowerCase().trim();
    final buffer = StringBuffer();
    for (final rune in lower.runes) {
      final ch = String.fromCharCode(rune);
      buffer.write(accents[ch] ?? ch);
    }
    return buffer.toString().replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  /// Match a renter's city & province against enabled delivery zones.
  DeliveryZone? matchZone(String city, String province) {
    final normCity = normalizeZoneText(city);
    final normProvince = normalizeZoneText(province);
    if (normCity.isEmpty) return null;

    final matches = deliveryZones
        .where(
          (zone) => zone.isEnabled && normalizeZoneText(zone.city) == normCity,
        )
        .toList();
    if (matches.length <= 1) return matches.isEmpty ? null : matches.single;

    if (normProvince.isEmpty) return null;
    final provinceMatches = matches
        .where((zone) => normalizeZoneText(zone.province) == normProvince)
        .toList();
    return provinceMatches.length == 1 ? provinceMatches.single : null;
  }

  DepositCalculation computeDeposit({
    required double costumeRentalPrice,
    String? costumeOverrideType,
    double? costumeOverrideValue,
  }) {
    final type = costumeOverrideType ?? depositType;
    final value = costumeOverrideValue ?? depositValue;

    if (type == DepositType.fixed) {
      final amount = value < 0 ? 0.0 : value;
      return DepositCalculation(
        amount: amount,
        depositType: type,
        depositValue: value,
        explanation: 'Fixed deposit = ${CurrencyFormatter.format(amount)}',
      );
    }

    final amount = (costumeRentalPrice * (value / 100.0)).roundToDouble();
    final pctLabel = value == value.roundToDouble()
        ? '${value.toInt()}%'
        : '${value.toStringAsFixed(1)}%';
    return DepositCalculation(
      amount: amount,
      depositType: type,
      depositValue: value,
      explanation:
          '${CurrencyFormatter.format(costumeRentalPrice)} costume × $pctLabel = ${CurrencyFormatter.format(amount)} deposit',
    );
  }

  factory StoreSettingsModel.fromMap(Map<String, dynamic> data, String id) {
    final rawZones = data['deliveryZones'];
    final zones = rawZones is List
        ? rawZones
              .whereType<Map<String, dynamic>>()
              .map(DeliveryZone.fromMap)
              .toList()
        : defaultZones;

    return StoreSettingsModel(
      businessId: id,
      storeAddress: data['storeAddress'] as String? ?? defaultStoreAddress,
      storeHours: data['storeHours'] as String? ?? defaultStoreHours,
      payByDeadlineText:
          data['payByDeadlineText'] as String? ?? defaultPayByDeadlineText,
      gcashAccountName:
          data['gcashAccountName'] as String? ?? defaultAccountPlaceholder,
      gcashNumber: data['gcashNumber'] as String? ?? defaultNumberPlaceholder,
      gcashQrUrl: data['gcashQrUrl'] as String? ?? '',
      maribankAccountName:
          data['maribankAccountName'] as String? ?? defaultAccountPlaceholder,
      maribankNumber:
          data['maribankNumber'] as String? ?? defaultNumberPlaceholder,
      maribankQrUrl: data['maribankQrUrl'] as String? ?? '',
      depositType: data['depositType'] as String? ?? DepositType.percentage,
      depositValue: (data['depositValue'] is num)
          ? (data['depositValue'] as num).toDouble()
          : AppConstants.defaultDepositPercentage,
      codCancelCutoffHours: (data['codCancelCutoffHours'] is num)
          ? (data['codCancelCutoffHours'] as num).toInt()
          : AppConstants.codCancelCutoffHours,
      cashHoldHours: (data['cashHoldHours'] is num)
          ? (data['cashHoldHours'] as num).toInt()
          : AppConstants.cashHoldHours,
      onlineProofHoldHours: (data['onlineProofHoldHours'] is num)
          ? (data['onlineProofHoldHours'] as num).toInt()
          : AppConstants.onlineProofHoldHours,
      proofResubmitHours: (data['proofResubmitHours'] is num)
          ? (data['proofResubmitHours'] as num).toInt()
          : AppConstants.proofResubmitHours,
      cashAbuseThreshold: (data['cashAbuseThreshold'] is num)
          ? (data['cashAbuseThreshold'] as num).toInt()
          : AppConstants.cashAbuseThreshold,
      cashAbuseWindowDays: (data['cashAbuseWindowDays'] is num)
          ? (data['cashAbuseWindowDays'] as num).toInt()
          : AppConstants.cashAbuseWindowDays,
      deliveryZones: zones,
    );
  }

  Map<String, dynamic> toMap() => {
    'businessId': businessId,
    'storeAddress': storeAddress,
    'storeHours': storeHours,
    'payByDeadlineText': payByDeadlineText,
    'gcashAccountName': gcashAccountName,
    'gcashNumber': gcashNumber,
    'gcashQrUrl': gcashQrUrl,
    'maribankAccountName': maribankAccountName,
    'maribankNumber': maribankNumber,
    'maribankQrUrl': maribankQrUrl,
    'depositType': depositType,
    'depositValue': depositValue,
    'codCancelCutoffHours': codCancelCutoffHours,
    'cashHoldHours': cashHoldHours,
    'onlineProofHoldHours': onlineProofHoldHours,
    'proofResubmitHours': proofResubmitHours,
    'cashAbuseThreshold': cashAbuseThreshold,
    'cashAbuseWindowDays': cashAbuseWindowDays,
    'deliveryZones': deliveryZones.map((z) => z.toMap()).toList(),
  };

  StoreSettingsModel copyWith({
    String? storeAddress,
    String? storeHours,
    String? payByDeadlineText,
    String? gcashAccountName,
    String? gcashNumber,
    String? gcashQrUrl,
    String? maribankAccountName,
    String? maribankNumber,
    String? maribankQrUrl,
    String? depositType,
    double? depositValue,
    int? codCancelCutoffHours,
    int? cashHoldHours,
    int? onlineProofHoldHours,
    int? proofResubmitHours,
    int? cashAbuseThreshold,
    int? cashAbuseWindowDays,
    List<DeliveryZone>? deliveryZones,
  }) {
    return StoreSettingsModel(
      businessId: businessId,
      storeAddress: storeAddress ?? this.storeAddress,
      storeHours: storeHours ?? this.storeHours,
      payByDeadlineText: payByDeadlineText ?? this.payByDeadlineText,
      gcashAccountName: gcashAccountName ?? this.gcashAccountName,
      gcashNumber: gcashNumber ?? this.gcashNumber,
      gcashQrUrl: gcashQrUrl ?? this.gcashQrUrl,
      maribankAccountName: maribankAccountName ?? this.maribankAccountName,
      maribankNumber: maribankNumber ?? this.maribankNumber,
      maribankQrUrl: maribankQrUrl ?? this.maribankQrUrl,
      depositType: depositType ?? this.depositType,
      depositValue: depositValue ?? this.depositValue,
      codCancelCutoffHours: codCancelCutoffHours ?? this.codCancelCutoffHours,
      cashHoldHours: cashHoldHours ?? this.cashHoldHours,
      onlineProofHoldHours: onlineProofHoldHours ?? this.onlineProofHoldHours,
      proofResubmitHours: proofResubmitHours ?? this.proofResubmitHours,
      cashAbuseThreshold: cashAbuseThreshold ?? this.cashAbuseThreshold,
      cashAbuseWindowDays: cashAbuseWindowDays ?? this.cashAbuseWindowDays,
      deliveryZones: deliveryZones ?? this.deliveryZones,
    );
  }
}
