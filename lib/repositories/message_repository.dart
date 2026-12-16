import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/conversation_model.dart';
import '../models/message_model.dart';
import '../services/firestore_service.dart';

class MessageRepository {
  final FirestoreService _firestoreService;
  static const String convCollection = 'conversations';
  static const String msgCollection = 'messages';

  MessageRepository({FirestoreService? firestoreService})
    : _firestoreService = firestoreService ?? FirestoreService();

  Stream<List<ConversationModel>> streamUserConversations(String userId) {
    return _firestoreService
        .collection(convCollection)
        .where('participantIds', arrayContains: userId)
        .snapshots()
        .map((snapshot) {
          final list = snapshot.docs
              .map((doc) => ConversationModel.fromMap(doc.data(), doc.id))
              .toList();
          list.sort((a, b) => b.lastMessageAt.compareTo(a.lastMessageAt));
          return list;
        });
  }

  Stream<List<ConversationModel>> streamBusinessConversations(
    String businessId,
  ) {
    return _firestoreService
        .collection(convCollection)
        .where('businessId', isEqualTo: businessId)
        .snapshots()
        .map((snapshot) {
          final list = snapshot.docs
              .map((doc) => ConversationModel.fromMap(doc.data(), doc.id))
              .toList();
          list.sort((a, b) => b.lastMessageAt.compareTo(a.lastMessageAt));
          return list;
        });
  }

  Stream<List<MessageModel>> streamMessages(String conversationId) {
    return _firestoreService
        .collection(convCollection)
        .doc(conversationId)
        .collection(msgCollection)
        .orderBy('timestamp', descending: false)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => MessageModel.fromMap(doc.data(), doc.id))
              .toList(),
        );
  }

  Future<void> markConversationRead({
    required String conversationId,
    required String participantId,
  }) async {
    await _firestoreService
        .collection(convCollection)
        .doc(conversationId)
        .update({'unreadCounts.$participantId': 0});
  }

  Future<void> sendMessage({
    required ConversationModel conversation,
    required MessageModel message,
  }) async {
    final batch = _firestoreService.batch();

    // Upsert conversation metadata
    final convRef = _firestoreService
        .collection(convCollection)
        .doc(conversation.conversationId);
    batch.set(convRef, {
      'customerId': conversation.customerId,
      'customerName': conversation.customerName,
      'businessId': conversation.businessId,
      'businessName': conversation.businessName,
      'lastMessage': conversation.lastMessage,
      'lastMessageAt': FieldValue.serverTimestamp(),
      'lastSenderId': message.senderId,
      'unreadCounts.${message.receiverId}': FieldValue.increment(1),
    }, SetOptions(merge: true));

    // Add message
    final msgRef = convRef.collection(msgCollection).doc(message.messageId);
    batch.set(
      msgRef,
      message.toMap()..['timestamp'] = FieldValue.serverTimestamp(),
    );

    await batch.commit();
  }

  Future<ConversationModel> getOrCreateConversation(
    ConversationModel conversation,
  ) async {
    final existing = await findExistingConversation(
      customerId: conversation.customerId,
      businessId: conversation.businessId,
    );
    if (existing != null) {
      return _refreshConversationDetails(existing, conversation);
    }

    return _firestoreService.runTransaction((transaction) async {
      final reference = _firestoreService
          .collection(convCollection)
          .doc(conversation.conversationId);
      final snapshot = await transaction.get(reference);
      if (snapshot.exists && snapshot.data() != null) {
        return ConversationModel.fromMap(snapshot.data()!, snapshot.id);
      }

      transaction.set(reference, conversation.toMap());
      return conversation;
    });
  }

  Future<ConversationModel> _refreshConversationDetails(
    ConversationModel existing,
    ConversationModel requested,
  ) async {
    final updates = <String, dynamic>{};
    if (requested.businessName.isNotEmpty &&
        existing.businessName != requested.businessName) {
      updates['businessName'] = requested.businessName;
    }
    if (existing.businessImage != requested.businessImage) {
      updates['businessImage'] = requested.businessImage;
    }
    if (requested.relatedCostumeId != null &&
        existing.relatedCostumeId != requested.relatedCostumeId) {
      updates['relatedCostumeId'] = requested.relatedCostumeId;
      updates['relatedCostumeName'] = requested.relatedCostumeName;
    }
    if (requested.relatedReservationId != null &&
        existing.relatedReservationId != requested.relatedReservationId) {
      updates['relatedReservationId'] = requested.relatedReservationId;
    }
    if (updates.isEmpty) {
      return existing;
    }

    return _firestoreService.runTransaction((transaction) async {
      final reference = _firestoreService
          .collection(convCollection)
          .doc(existing.conversationId);
      final snapshot = await transaction.get(reference);
      if (!snapshot.exists || snapshot.data() == null) {
        throw Exception('Conversation no longer exists');
      }

      final latest = ConversationModel.fromMap(snapshot.data()!, snapshot.id);
      final latestUpdates = <String, dynamic>{};
      if (requested.businessName.isNotEmpty &&
          latest.businessName != requested.businessName) {
        latestUpdates['businessName'] = requested.businessName;
      }
      if (latest.businessImage != requested.businessImage) {
        latestUpdates['businessImage'] = requested.businessImage;
      }
      if (requested.relatedCostumeId != null &&
          latest.relatedCostumeId != requested.relatedCostumeId) {
        latestUpdates['relatedCostumeId'] = requested.relatedCostumeId;
        latestUpdates['relatedCostumeName'] = requested.relatedCostumeName;
      }
      if (requested.relatedReservationId != null &&
          latest.relatedReservationId != requested.relatedReservationId) {
        latestUpdates['relatedReservationId'] =
            requested.relatedReservationId;
      }
      if (latestUpdates.isEmpty) return latest;

      transaction.update(reference, latestUpdates);
      return ConversationModel.fromMap({
        ...snapshot.data()!,
        ...latestUpdates,
      }, snapshot.id);
    });
  }

  Future<ConversationModel?> findExistingConversation({
    required String customerId,
    required String businessId,
    String? relatedCostumeId,
  }) async {
    final query = await _firestoreService
        .collection(convCollection)
        .where('customerId', isEqualTo: customerId)
        .where('businessId', isEqualTo: businessId)
        .limit(1)
        .get();

    if (query.docs.isEmpty) return null;
    return ConversationModel.fromMap(
      query.docs.first.data(),
      query.docs.first.id,
    );
  }
}
