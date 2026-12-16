import 'dart:convert';

import '../models/conversation_model.dart';
import '../models/costume_model.dart';
import '../models/message_model.dart';
import '../models/reservation_model.dart';
import '../models/user_model.dart';
import '../repositories/business_repository.dart';
import '../repositories/message_repository.dart';
import '../services/messaging_service.dart';

class MessageController {
  final MessageRepository _repository;
  final BusinessRepository _businessRepository;
  final MessagingService _service;

  MessageController({
    MessageRepository? repository,
    BusinessRepository? businessRepository,
    MessagingService? service,
  }) : _repository = repository ?? MessageRepository(),
       _businessRepository = businessRepository ?? BusinessRepository(),
       _service = service ?? MessagingService();

  Stream<List<ConversationModel>> streamConversations(String userId) {
    return _repository.streamUserConversations(userId);
  }

  Stream<List<MessageModel>> streamMessages(String conversationId) {
    return _repository.streamMessages(conversationId);
  }

  Future<void> markConversationRead({
    required String conversationId,
    required String participantId,
  }) {
    return _repository.markConversationRead(
      conversationId: conversationId,
      participantId: participantId,
    );
  }

  Stream<List<ConversationModel>> streamBusinessConversations(
    String businessId,
  ) {
    return _repository.streamBusinessConversations(businessId);
  }

  Future<void> sendMessage({
    required ConversationModel conversation,
    required String senderId,
    required String receiverId,
    required String text,
  }) async {
    final isCustomer = senderId == conversation.customerId;
    final isBusinessOwner = senderId == conversation.businessOwnerId;
    final expectedReceiver = isCustomer
        ? conversation.businessOwnerId
        : conversation.customerId;
    if ((!isCustomer && !isBusinessOwner) ||
        receiverId != expectedReceiver ||
        text.trim().isEmpty) {
      throw ArgumentError('Message participants or content are invalid.');
    }

    await _service.sendChatMessage(
      conversation: conversation,
      senderId: senderId,
      receiverId: receiverId,
      text: text,
    );
  }

  Future<ConversationModel> getOrCreateConversation({
    required UserModel currentUser,
    required String businessId,
    String businessName = 'Costume Shop',
    CostumeModel? costume,
    ReservationModel? reservation,
  }) async {
    final business = await _businessRepository.getBusinessById(businessId);
    if (business == null || business.ownerId.isEmpty) {
      throw Exception('Business information is not available.');
    }

    final newConv = ConversationModel(
      conversationId: _conversationDocumentId(currentUser.userId, businessId),
      customerId: currentUser.userId,
      customerName: currentUser.fullName,
      businessId: businessId,
      businessOwnerId: business.ownerId,
      businessName: business.businessName.isNotEmpty
          ? business.businessName
          : businessName,
      businessImage: business.businessImage,
      customerImage: currentUser.profileImage,
      relatedCostumeId: costume?.costumeId ?? reservation?.costumeId,
      relatedCostumeName: costume?.costumeName ?? reservation?.costumeName,
      relatedReservationId: reservation?.reservationId,
      participantIds: [currentUser.userId, business.ownerId],
      lastMessage: '',
      lastMessageAt: DateTime.now(),
      createdAt: DateTime.now(),
    );

    return _repository.getOrCreateConversation(newConv);
  }

  String _conversationDocumentId(String customerId, String businessId) {
    String encode(String value) =>
        base64Url.encode(utf8.encode(value)).replaceAll('=', '');
    return 'customer.${encode(customerId)}.business.${encode(businessId)}';
  }
}
