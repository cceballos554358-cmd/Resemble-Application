import 'package:uuid/uuid.dart';
import '../models/conversation_model.dart';
import '../models/message_model.dart';
import '../repositories/message_repository.dart';

class MessagingService {
  final MessageRepository _repository;

  MessagingService({MessageRepository? repository})
    : _repository = repository ?? MessageRepository();

  Future<void> sendChatMessage({
    required ConversationModel conversation,
    required String senderId,
    required String receiverId,
    required String text,
  }) async {
    final message = MessageModel(
      messageId: const Uuid().v4(),
      conversationId: conversation.conversationId,
      senderId: senderId,
      receiverId: receiverId,
      message: text.trim(),
      timestamp: DateTime.now(),
      readStatus: false,
    );

    final updatedConv = ConversationModel(
      conversationId: conversation.conversationId,
      customerId: conversation.customerId,
      customerName: conversation.customerName,
      businessId: conversation.businessId,
      businessOwnerId: conversation.businessOwnerId,
      businessName: conversation.businessName,
      businessImage: conversation.businessImage,
      customerImage: conversation.customerImage,
      relatedReservationId: conversation.relatedReservationId,
      relatedCostumeId: conversation.relatedCostumeId,
      relatedCostumeName: conversation.relatedCostumeName,
      participantIds: conversation.participantIds,
      lastMessage: text.trim(),
      lastMessageAt: DateTime.now(),
      createdAt: conversation.createdAt,
    );

    await _repository.sendMessage(conversation: updatedConv, message: message);
  }
}
