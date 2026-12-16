import 'package:cloud_firestore/cloud_firestore.dart';

class BusinessModel {
  final String businessId;
  final String ownerId;
  final String businessName;
  final String businessDescription;
  final String contactInformation;
  final String businessAddress;
  final String? businessImage;
  final String accountStatus; // 'active', 'inactive'
  final DateTime createdAt;
  final DateTime updatedAt;

  BusinessModel({
    required this.businessId,
    required this.ownerId,
    required this.businessName,
    this.businessDescription = '',
    this.contactInformation = '',
    this.businessAddress = '',
    this.businessImage,
    this.accountStatus = 'active',
    DateTime? createdAt,
    DateTime? updatedAt,
  }) : createdAt = createdAt ?? DateTime.now(),
       updatedAt = updatedAt ?? DateTime.now();

  factory BusinessModel.fromMap(Map<String, dynamic> data, String id) {
    return BusinessModel(
      businessId: id,
      ownerId: data['ownerId'] as String? ?? '',
      businessName: data['businessName'] as String? ?? '',
      businessDescription: data['businessDescription'] as String? ?? '',
      contactInformation: data['contactInformation'] as String? ?? '',
      businessAddress: data['businessAddress'] as String? ?? '',
      businessImage: data['businessImage'] as String?,
      accountStatus: data['accountStatus'] as String? ?? 'active',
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
      'businessId': businessId,
      'ownerId': ownerId,
      'businessName': businessName,
      'businessDescription': businessDescription,
      'contactInformation': contactInformation,
      'businessAddress': businessAddress,
      'businessImage': businessImage,
      'accountStatus': accountStatus,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }

  BusinessModel copyWith({
    String? businessName,
    String? businessDescription,
    String? contactInformation,
    String? businessAddress,
    String? businessImage,
    String? accountStatus,
    DateTime? updatedAt,
  }) {
    return BusinessModel(
      businessId: businessId,
      ownerId: ownerId,
      businessName: businessName ?? this.businessName,
      businessDescription: businessDescription ?? this.businessDescription,
      contactInformation: contactInformation ?? this.contactInformation,
      businessAddress: businessAddress ?? this.businessAddress,
      businessImage: businessImage ?? this.businessImage,
      accountStatus: accountStatus ?? this.accountStatus,
      createdAt: createdAt,
      updatedAt: updatedAt ?? DateTime.now(),
    );
  }
}
