import 'package:flutter_test/flutter_test.dart';
import 'package:resemble/controllers/message_controller.dart';
import 'package:resemble/models/business_model.dart';
import 'package:resemble/models/conversation_model.dart';
import 'package:resemble/models/costume_model.dart';
import 'package:resemble/models/message_model.dart';
import 'package:resemble/models/user_model.dart';
import 'package:resemble/repositories/business_repository.dart';
import 'package:resemble/repositories/message_repository.dart';
import 'package:resemble/services/messaging_service.dart';

void main() {
  test(
    'conversation creation reuses the same customer-business chat',
    () async {
      final conversations = _InMemoryMessageRepository();
      final controller = MessageController(
        repository: conversations,
        businessRepository: _FakeBusinessRepository(),
        service: _RecordingMessagingService(),
      );
      final customer = UserModel(
        userId: 'customer-1',
        fullName: 'Customer',
        email: 'customer@example.com',
      );
      final costume = CostumeModel(
        costumeId: 'costume-1',
        businessId: 'biz-owner-1',
        costumeName: 'Royal Outfit',
        description: '',
        categoryId: 'formal',
        imageUrls: const [],
        availableSizes: const ['M'],
        rentalPrice: 100,
        totalQuantity: 1,
        availableQuantity: 1,
      );

      final first = await controller.getOrCreateConversation(
        currentUser: customer,
        businessId: costume.businessId,
        costume: costume,
      );
      final reopened = await controller.getOrCreateConversation(
        currentUser: customer,
        businessId: costume.businessId,
        costume: costume,
      );

      expect(reopened.conversationId, first.conversationId);
      expect(conversations.createCount, 1);
      expect(first.businessOwnerId, 'owner-1');
      expect(first.participantIds, ['customer-1', 'owner-1']);
      expect(first.relatedCostumeId, 'costume-1');
    },
  );

  test('a customer gets a separate chat for each business owner', () async {
    final controller = MessageController(
      repository: _InMemoryMessageRepository(),
      businessRepository: _FakeBusinessRepository(
        ownerIds: {'shop-1': 'owner-1', 'shop-2': 'owner-2'},
        businessNames: {
          'shop-1': 'Resemble Boutique',
          'shop-2': 'Polaries Ambience Threads',
        },
      ),
      service: _RecordingMessagingService(),
    );
    final customer = UserModel(
      userId: 'customer-1',
      fullName: 'Customer',
      email: 'customer@example.com',
    );

    final first = await controller.getOrCreateConversation(
      currentUser: customer,
      businessId: 'shop-1',
    );
    final second = await controller.getOrCreateConversation(
      currentUser: customer,
      businessId: 'shop-2',
    );

    expect(first.conversationId, isNot(second.conversationId));
    expect(first.businessOwnerId, 'owner-1');
    expect(second.businessOwnerId, 'owner-2');
    expect(first.businessName, 'Resemble Boutique');
    expect(second.businessName, 'Polaries Ambience Threads');
    expect(first.participantIds, ['customer-1', 'owner-1']);
    expect(second.participantIds, ['customer-1', 'owner-2']);
  });

  test('message delivery validates sender and receiver identities', () async {
    final service = _RecordingMessagingService();
    final controller = MessageController(
      repository: _InMemoryMessageRepository(),
      businessRepository: _FakeBusinessRepository(),
      service: service,
    );
    final conversation = ConversationModel(
      conversationId: 'conversation-1',
      customerId: 'customer-1',
      businessId: 'biz-owner-1',
      businessOwnerId: 'owner-1',
      participantIds: const ['customer-1', 'owner-1'],
    );

    await controller.sendMessage(
      conversation: conversation,
      senderId: 'owner-1',
      receiverId: 'customer-1',
      text: '  Hello  ',
    );

    expect(service.lastSenderId, 'owner-1');
    expect(service.lastReceiverId, 'customer-1');
    expect(service.lastText, '  Hello  ');
    await expectLater(
      controller.sendMessage(
        conversation: conversation,
        senderId: 'unrelated-user',
        receiverId: 'customer-1',
        text: 'No access',
      ),
      throwsArgumentError,
    );
    expect(service.sendCount, 1);
  });

  test('sending a message updates its conversation preview', () async {
    final repository = _InMemoryMessageRepository();
    final service = MessagingService(repository: repository);
    final conversation = ConversationModel(
      conversationId: 'conversation-1',
      customerId: 'customer-1',
      businessId: 'biz-owner-1',
      businessOwnerId: 'owner-1',
      participantIds: const ['customer-1', 'owner-1'],
    );

    await service.sendChatMessage(
      conversation: conversation,
      senderId: 'customer-1',
      receiverId: 'owner-1',
      text: '  Is this available?  ',
    );

    expect(repository.lastConversation?.lastMessage, 'Is this available?');
    expect(repository.lastMessage?.senderId, 'customer-1');
    expect(repository.lastMessage?.receiverId, 'owner-1');
    expect(repository.lastMessage?.message, 'Is this available?');
  });
}

class _FakeBusinessRepository extends Fake implements BusinessRepository {
  _FakeBusinessRepository({
    this.ownerIds = const {},
    this.businessNames = const {},
  });

  final Map<String, String> ownerIds;
  final Map<String, String> businessNames;

  @override
  Future<BusinessModel?> getBusinessById(String businessId) async {
    return BusinessModel(
      businessId: businessId,
      ownerId: ownerIds[businessId] ?? 'owner-1',
      businessName: businessNames[businessId] ?? 'Resemble Boutique',
    );
  }
}

class _InMemoryMessageRepository extends Fake implements MessageRepository {
  final Map<String, ConversationModel> _conversations = {};
  int createCount = 0;
  ConversationModel? lastConversation;
  MessageModel? lastMessage;

  String _key(ConversationModel conversation) =>
      '${conversation.customerId}:${conversation.businessId}';

  @override
  Future<ConversationModel> getOrCreateConversation(
    ConversationModel conversation,
  ) async {
    final key = _key(conversation);
    final existing = _conversations[key];
    if (existing != null) return existing;
    createCount++;
    _conversations[key] = conversation;
    return conversation;
  }

  @override
  Future<void> sendMessage({
    required ConversationModel conversation,
    required MessageModel message,
  }) async {
    lastConversation = conversation;
    lastMessage = message;
  }
}

class _RecordingMessagingService extends Fake implements MessagingService {
  int sendCount = 0;
  String? lastSenderId;
  String? lastReceiverId;
  String? lastText;

  @override
  Future<void> sendChatMessage({
    required ConversationModel conversation,
    required String senderId,
    required String receiverId,
    required String text,
  }) async {
    sendCount++;
    lastSenderId = senderId;
    lastReceiverId = receiverId;
    lastText = text;
  }
}
