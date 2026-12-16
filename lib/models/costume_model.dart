import 'package:cloud_firestore/cloud_firestore.dart';

class CostumeModel {
  final String costumeId;
  final String businessId;
  final String costumeName;
  final String description;
  final String categoryId;
  final List<String> imageUrls;
  final List<String> availableSizes;
  final double rentalPrice;
  final int totalQuantity;
  final int availableQuantity;
  final String rentalPolicies;
  final String? depositTypeOverride;
  final double? depositValueOverride;
  final bool isActive;
  final DateTime createdAt;
  final DateTime updatedAt;

  CostumeModel({
    required this.costumeId,
    required this.businessId,
    required this.costumeName,
    required this.description,
    required this.categoryId,
    required this.imageUrls,
    required this.availableSizes,
    required this.rentalPrice,
    required this.totalQuantity,
    required this.availableQuantity,
    this.rentalPolicies =
        'Standard 3-day return policy. Deposit refundable upon inspection.',
    this.depositTypeOverride,
    this.depositValueOverride,
    this.isActive = true,
    DateTime? createdAt,
    DateTime? updatedAt,
  })  : createdAt = createdAt ?? DateTime.now(),
        updatedAt = updatedAt ?? DateTime.now();

  bool get isAvailable => availableQuantity > 0 && isActive;

  String get primaryImageUrl => imageUrls.isNotEmpty ? imageUrls.first : '';

  factory CostumeModel.fromMap(Map<String, dynamic> data, String id) {
    return CostumeModel(
      costumeId: id,
      businessId: data['businessId'] as String? ?? '',
      costumeName: data['costumeName'] as String? ?? '',
      description: data['description'] as String? ?? '',
      categoryId: data['categoryId'] as String? ?? '',
      imageUrls: (data['imageUrls'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
      availableSizes: (data['availableSizes'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          ['Standard'],
      rentalPrice: (data['rentalPrice'] is num)
          ? (data['rentalPrice'] as num).toDouble()
          : 0.0,
      totalQuantity: (data['totalQuantity'] is num)
          ? (data['totalQuantity'] as num).toInt()
          : 0,
      availableQuantity: (data['availableQuantity'] is num)
          ? (data['availableQuantity'] as num).toInt()
          : 0,
      rentalPolicies: data['rentalPolicies'] as String? ??
          'Standard 3-day return policy. Deposit refundable upon inspection.',
      depositTypeOverride: data['depositTypeOverride'] as String?,
      depositValueOverride: (data['depositValueOverride'] is num)
          ? (data['depositValueOverride'] as num).toDouble()
          : null,
      isActive: data['isActive'] as bool? ?? true,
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
      'costumeId': costumeId,
      'businessId': businessId,
      'costumeName': costumeName,
      'description': description,
      'categoryId': categoryId,
      'imageUrls': imageUrls,
      'availableSizes': availableSizes,
      'rentalPrice': rentalPrice,
      'totalQuantity': totalQuantity,
      'availableQuantity': availableQuantity,
      'rentalPolicies': rentalPolicies,
      if (depositTypeOverride != null)
        'depositTypeOverride': depositTypeOverride,
      if (depositValueOverride != null)
        'depositValueOverride': depositValueOverride,
      'isActive': isActive,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }

  CostumeModel copyWith({
    String? businessId,
    String? costumeName,
    String? description,
    String? categoryId,
    List<String>? imageUrls,
    List<String>? availableSizes,
    double? rentalPrice,
    int? totalQuantity,
    int? availableQuantity,
    String? rentalPolicies,
    String? depositTypeOverride,
    double? depositValueOverride,
    bool? isActive,
    DateTime? updatedAt,
  }) {
    return CostumeModel(
      costumeId: costumeId,
      businessId: businessId ?? this.businessId,
      costumeName: costumeName ?? this.costumeName,
      description: description ?? this.description,
      categoryId: categoryId ?? this.categoryId,
      imageUrls: imageUrls ?? this.imageUrls,
      availableSizes: availableSizes ?? this.availableSizes,
      rentalPrice: rentalPrice ?? this.rentalPrice,
      totalQuantity: totalQuantity ?? this.totalQuantity,
      availableQuantity: availableQuantity ?? this.availableQuantity,
      rentalPolicies: rentalPolicies ?? this.rentalPolicies,
      depositTypeOverride: depositTypeOverride ?? this.depositTypeOverride,
      depositValueOverride: depositValueOverride ?? this.depositValueOverride,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt,
      updatedAt: updatedAt ?? DateTime.now(),
    );
  }
}
