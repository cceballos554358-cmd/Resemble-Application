class SavedAddressModel {
  final String id;
  final String fullName;
  final String contactNumber;
  final String street;
  final String barangay;
  final String city;
  final String province;
  final String landmark;
  final double? latitude;
  final double? longitude;
  final bool isDefault;

  const SavedAddressModel({
    required this.id,
    required this.fullName,
    required this.contactNumber,
    required this.street,
    required this.barangay,
    required this.city,
    required this.province,
    this.landmark = '',
    this.latitude,
    this.longitude,
    this.isDefault = false,
  });

  String get formattedAddress {
    final parts = [
      street.trim(),
      if (barangay.trim().isNotEmpty) 'Brgy. ${barangay.trim()}',
      city.trim(),
      province.trim(),
    ].where((p) => p.isNotEmpty).toList();
    return parts.join(', ');
  }

  factory SavedAddressModel.fromMap(Map<String, dynamic> map) {
    return SavedAddressModel(
      id: map['id'] as String? ?? '',
      fullName: map['fullName'] as String? ?? '',
      contactNumber: map['contactNumber'] as String? ?? '',
      street: map['street'] as String? ?? '',
      barangay: map['barangay'] as String? ?? '',
      city: map['city'] as String? ?? '',
      province: map['province'] as String? ?? '',
      landmark: map['landmark'] as String? ?? '',
      latitude:
          (map['latitude'] is num) ? (map['latitude'] as num).toDouble() : null,
      longitude: (map['longitude'] is num)
          ? (map['longitude'] as num).toDouble()
          : null,
      isDefault: map['isDefault'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'fullName': fullName,
        'contactNumber': contactNumber,
        'street': street,
        'barangay': barangay,
        'city': city,
        'province': province,
        'landmark': landmark,
        if (latitude != null) 'latitude': latitude,
        if (longitude != null) 'longitude': longitude,
        'isDefault': isDefault,
      };

  SavedAddressModel copyWith({
    String? fullName,
    String? contactNumber,
    String? street,
    String? barangay,
    String? city,
    String? province,
    String? landmark,
    double? latitude,
    double? longitude,
    bool? isDefault,
  }) {
    return SavedAddressModel(
      id: id,
      fullName: fullName ?? this.fullName,
      contactNumber: contactNumber ?? this.contactNumber,
      street: street ?? this.street,
      barangay: barangay ?? this.barangay,
      city: city ?? this.city,
      province: province ?? this.province,
      landmark: landmark ?? this.landmark,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      isDefault: isDefault ?? this.isDefault,
    );
  }
}
