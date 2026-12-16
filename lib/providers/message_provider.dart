import 'dart:async';
import 'package:flutter/material.dart';
import '../controllers/message_controller.dart';
import '../models/conversation_model.dart';
import '../models/costume_model.dart';
import '../models/message_model.dart';
import '../models/user_model.dart';

class MessageProvider extends ChangeNotifier {
  final MessageController _controller;

  List<ConversationModel> _conversations = [];
  List<MessageModel> _currentMessages = [];
  ConversationModel? _activeConversation;
  bool _isLoading = false;
  bool _isLoadingMessages = false;
  bool _isSending = false;
  String? _errorMessage;
  String? _boundScope;

  StreamSubscription? _conversationsSub;
  StreamSubscription? _messagesSub;

  MessageProvider({MessageController? controller})
    : _controller = controller ?? MessageController();

  List<ConversationModel> get conversations => _conversations;
  List<MessageModel> get currentMessages => _currentMessages;
  ConversationModel? get activeConversation => _activeConversation;
  bool get isLoading => _isLoading;
  bool get isLoadingMessages => _isLoadingMessages;
  bool get isSending => _isSending;
  String? get errorMessage => _errorMessage;

  int unreadCountFor(String participantId) => _conversations.fold(
    0,
    (sum, conversation) => sum + conversation.unreadCountFor(participantId),
  );

  void bindUser(String userId) {
    final scope = 'user:$userId';
    if (_boundScope == scope) return;
    _prepareBinding(scope);
    _conversationsSub?.cancel();
    _isLoading = true;
    notifyListeners();

    _conversationsSub = _controller
        .streamConversations(userId)
        .listen(_handleConversations, onError: _handleStreamError);
  }

  void bindBusiness(String businessId) {
    final scope = 'business:$businessId';
    if (_boundScope == scope) return;
    _prepareBinding(scope);
    _conversationsSub?.cancel();
    _isLoading = true;
    notifyListeners();

    _conversationsSub = _controller
        .streamBusinessConversations(businessId)
        .listen(_handleConversations, onError: _handleStreamError);
  }

  void _prepareBinding(String scope) {
    _boundScope = scope;
    _messagesSub?.cancel();
    _currentMessages = [];
    _activeConversation = null;
    _isLoadingMessages = false;
    _errorMessage = null;
  }

  void retryBinding() {
    final scope = _boundScope;
    if (scope == null) return;
    _boundScope = null;
    if (scope.startsWith('user:')) {
      bindUser(scope.substring('user:'.length));
    } else {
      bindBusiness(scope.substring('business:'.length));
    }
  }

  void retryMessages() {
    final conversation = _activeConversation;
    if (conversation != null) selectConversation(conversation);
  }

  void clearBinding() {
    if (_boundScope == null) return;
    _boundScope = null;
    _conversationsSub?.cancel();
    _messagesSub?.cancel();
    _conversations = [];
    _currentMessages = [];
    _activeConversation = null;
    _errorMessage = null;
    _isLoading = false;
    _isLoadingMessages = false;
    notifyListeners();
  }

  void _handleConversations(List<ConversationModel> conversations) {
    _conversations = conversations;
    _isLoading = false;
    _errorMessage = null;
    notifyListeners();
  }

  void _handleStreamError(Object error) {
    _errorMessage = error.toString();
    _isLoading = false;
    _isLoadingMessages = false;
    notifyListeners();
  }

  void selectConversation(ConversationModel conv) {
    _activeConversation = conv;
    _currentMessages = [];
    _errorMessage = null;
    _isLoadingMessages = true;
    _messagesSub?.cancel();

    final boundScope = _boundScope;
    if (boundScope != null) {
      final participantId = boundScope.startsWith('user:')
          ? boundScope.substring('user:'.length)
          : conv.businessOwnerId;
      if (participantId.isNotEmpty) {
        _controller.markConversationRead(
          conversationId: conv.conversationId,
          participantId: participantId,
        );
      }
    }

    _messagesSub = _controller.streamMessages(conv.conversationId).listen((
      msgs,
    ) {
      _currentMessages = msgs;
      _isLoadingMessages = false;
      _errorMessage = null;
      notifyListeners();
    }, onError: _handleStreamError);
    notifyListeners();
  }

  Future<ConversationModel> getOrCreateConversation({
    required UserModel currentUser,
    required String businessId,
    String businessName = 'Costume Shop',
    CostumeModel? costume,
  }) async {
    _errorMessage = null;
    try {
      return await _controller.getOrCreateConversation(
        currentUser: currentUser,
        businessId: businessId,
        businessName: businessName,
        costume: costume,
      );
    } catch (error) {
      _errorMessage = error.toString().replaceAll('Exception: ', '');
      notifyListeners();
      rethrow;
    }
  }

  Future<void> sendChatMessage({
    required String senderId,
    required String receiverId,
    required String text,
  }) async {
    final conversation = _activeConversation;
    if (conversation == null || text.trim().isEmpty || _isSending) return;
    _isSending = true;
    _errorMessage = null;
    notifyListeners();
    try {
      await _controller.sendMessage(
        conversation: conversation,
        senderId: senderId,
        receiverId: receiverId,
        text: text,
      );
    } catch (error) {
      _errorMessage = error.toString().replaceAll('Exception: ', '');
      rethrow;
    } finally {
      _isSending = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _conversationsSub?.cancel();
    _messagesSub?.cancel();
    super.dispose();
  }
}
