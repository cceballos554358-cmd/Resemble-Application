import 'package:cloud_firestore/cloud_firestore.dart';

class ConversationModel {
  final String conversationId;
  final String customerId;
  final String customerName;
  final String businessId;
  final String businessOwnerId;
  final String businessName;
  final String? businessImage;
  final String? customerImage;
  final String? relatedReservationId;
  final String? relatedCostumeId;
  final String? relatedCostumeName;
  final List<String> participantIds;
  final Map<String, int> unreadCounts;
  final String? lastSenderId;
  final String lastMessage;
  final DateTime lastMessageAt;
  final DateTime createdAt;

  ConversationModel({
    required this.conversationId,
    required this.customerId,
    this.customerName = '',
    required this.businessId,
    this.businessOwnerId = '',
    this.businessName = '',
    this.businessImage,
    this.customerImage,
    this.relatedReservationId,
    this.relatedCostumeId,
    this.relatedCostumeName,
    required this.participantIds,
    this.unreadCounts = const {},
    this.lastSenderId,
    this.lastMessage = '',
    DateTime? lastMessageAt,
    DateTime? createdAt,
  }) : lastMessageAt = lastMessageAt ?? DateTime.now(),
       createdAt = createdAt ?? DateTime.now();

  factory ConversationModel.fromMap(Map<String, dynamic> data, String id) {
    DateTime parseDate(dynamic val, DateTime fallback) {
      if (val == null) return fallback;
      if (val is Timestamp) return val.toDate();
      return DateTime.tryParse(val.toString()) ?? fallback;
    }

    return ConversationModel(
      conversationId: id,
      customerId: data['customerId'] as String? ?? '',
      customerName: data['customerName'] as String? ?? '',
      businessId: data['businessId'] as String? ?? '',
      businessOwnerId:
          data['businessOwnerId'] as String? ??
          ((data['businessId'] as String? ?? '').startsWith('biz_')
              ? (data['businessId'] as String).substring(4)
              : ''),
      businessName: data['businessName'] as String? ?? '',
      businessImage: data['businessImage'] as String?,
      customerImage: data['customerImage'] as String?,
      relatedReservationId: data['relatedReservationId'] as String?,
      relatedCostumeId: data['relatedCostumeId'] as String?,
      relatedCostumeName: data['relatedCostumeName'] as String?,
      participantIds:
          (data['participantIds'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
      unreadCounts: ((data['unreadCounts'] as Map<String, dynamic>?) ?? {}).map(
        (key, value) => MapEntry(
          key,
          value is num ? value.toInt() : int.tryParse('$value') ?? 0,
        ),
      ),
      lastSenderId: data['lastSenderId'] as String?,
      lastMessage: data['lastMessage'] as String? ?? '',
      lastMessageAt: parseDate(data['lastMessageAt'], DateTime.now()),
      createdAt: parseDate(data['createdAt'], DateTime.now()),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'conversationId': conversationId,
      'customerId': customerId,
      'customerName': customerName,
      'businessId': businessId,
      'businessOwnerId': businessOwnerId,
      'businessName': businessName,
      'businessImage': businessImage,
      'customerImage': customerImage,
      'relatedReservationId': relatedReservationId,
      'relatedCostumeId': relatedCostumeId,
      'relatedCostumeName': relatedCostumeName,
      'participantIds': participantIds,
      'unreadCounts': unreadCounts,
      'lastSenderId': lastSenderId,
      'lastMessage': lastMessage,
      'lastMessageAt': Timestamp.fromDate(lastMessageAt),
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  int unreadCountFor(String participantId) => unreadCounts[participantId] ?? 0;

  ConversationModel copyWithCostumeContext({
    String? costumeId,
    String? costumeName,
  }) {
    return ConversationModel(
      conversationId: conversationId,
      customerId: customerId,
      customerName: customerName,
      businessId: businessId,
      businessOwnerId: businessOwnerId,
      businessName: businessName,
      businessImage: businessImage,
      customerImage: customerImage,
      relatedReservationId: relatedReservationId,
      relatedCostumeId: relatedCostumeId ?? costumeId,
      relatedCostumeName: relatedCostumeName ?? costumeName,
      participantIds: participantIds,
      lastMessage: lastMessage,
      lastMessageAt: lastMessageAt,
      createdAt: createdAt,
    );
  }
}
