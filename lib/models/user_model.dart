import 'package:cloud_firestore/cloud_firestore.dart';
import '../utils/constants.dart';
import 'saved_address_model.dart';

class UserModel {
  final String userId;
  final String fullName;
  final String email;
  final String contactNumber;
  final String? profileImage;
  final String role; // 'customer' or 'businessOwner'
  final String accountStatus; // 'active', 'suspended'
  final List<SavedAddressModel> savedAddresses;
  final bool requireOnlineDeposit;
  final DateTime createdAt;
  final DateTime updatedAt;

  UserModel({
    required this.userId,
    required this.fullName,
    required this.email,
    this.contactNumber = '',
    this.profileImage,
    this.role = UserRoles.customer,
    this.accountStatus = 'active',
    this.savedAddresses = const [],
    this.requireOnlineDeposit = false,
    DateTime? createdAt,
    DateTime? updatedAt,
  })  : createdAt = createdAt ?? DateTime.now(),
        updatedAt = updatedAt ?? DateTime.now();

  bool get isBusinessOwner => role == UserRoles.businessOwner;
  bool get isCustomer => role == UserRoles.customer;

  SavedAddressModel? get defaultAddress {
    if (savedAddresses.isEmpty) return null;
    for (final addr in savedAddresses) {
      if (addr.isDefault) return addr;
    }
    return savedAddresses.first;
  }

  factory UserModel.fromMap(Map<String, dynamic> data, String id) {
    final rawAddresses = data['savedAddresses'];
    final addresses = (rawAddresses is List)
        ? rawAddresses
            .whereType<Map<String, dynamic>>()
            .map(SavedAddressModel.fromMap)
            .toList()
        : <SavedAddressModel>[];

    return UserModel(
      userId: id,
      fullName: data['fullName'] as String? ?? '',
      email: data['email'] as String? ?? '',
      contactNumber: data['contactNumber'] as String? ?? '',
      profileImage: data['profileImage'] as String?,
      role: data['role'] as String? ?? UserRoles.customer,
      accountStatus: data['accountStatus'] as String? ?? 'active',
      savedAddresses: addresses,
      requireOnlineDeposit: data['requireOnlineDeposit'] as bool? ?? false,
      createdAt: data['createdAt'] != null
          ? (data['createdAt'] is Timestamp
              ? (data['createdAt'] as Timestamp).toDate()
              : DateTime.tryParse(data['createdAt'].toString()) ??
                  DateTime.now())
          : DateTime.now(),
      updatedAt: data['updatedAt'] != null
          ? (data['updatedAt'] is Timestamp
              ? (data['updatedAt'] as Timestamp).toDate()
              : DateTime.tryParse(data['updatedAt'].toString()) ??
                  DateTime.now())
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'fullName': fullName,
      'email': email,
      'contactNumber': contactNumber,
      'profileImage': profileImage,
      'role': role,
      'accountStatus': accountStatus,
      'savedAddresses': savedAddresses.map((a) => a.toMap()).toList(),
      'requireOnlineDeposit': requireOnlineDeposit,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }

  UserModel copyWith({
    String? fullName,
    String? email,
    String? contactNumber,
    String? profileImage,
    String? role,
    String? accountStatus,
    List<SavedAddressModel>? savedAddresses,
    bool? requireOnlineDeposit,
    DateTime? updatedAt,
  }) {
    return UserModel(
      userId: userId,
      fullName: fullName ?? this.fullName,
      email: email ?? this.email,
      contactNumber: contactNumber ?? this.contactNumber,
      profileImage: profileImage ?? this.profileImage,
      role: role ?? this.role,
      accountStatus: accountStatus ?? this.accountStatus,
      savedAddresses: savedAddresses ?? this.savedAddresses,
      requireOnlineDeposit: requireOnlineDeposit ?? this.requireOnlineDeposit,
      createdAt: createdAt,
      updatedAt: updatedAt ?? DateTime.now(),
    );
  }
}
