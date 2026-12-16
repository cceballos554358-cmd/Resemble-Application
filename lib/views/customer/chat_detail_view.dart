import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/conversation_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/message_provider.dart';
import '../../theme/colors.dart';
import '../../theme/dimensions.dart';
import '../../theme/typography.dart';
import '../../utils/date_helpers.dart';

class ChatDetailView extends StatefulWidget {
  final ConversationModel conversation;

  const ChatDetailView({super.key, required this.conversation});

  @override
  State<ChatDetailView> createState() => _ChatDetailViewState();
}

class _ChatDetailViewState extends State<ChatDetailView> {
  final TextEditingController _msgCtrl = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  String? _inputError;
  int _lastMessageCount = 0;

  @override
  void dispose() {
    _msgCtrl.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _sendMessage() async {
    final text = _msgCtrl.text.trim();
    if (text.isEmpty) {
      setState(() => _inputError = 'Enter a message before sending.');
      return;
    }

    final auth = Provider.of<AuthProvider>(context, listen: false);
    final user = auth.currentUser;
    if (user == null) return;

    final msgProv = Provider.of<MessageProvider>(context, listen: false);
    final receiverId = widget.conversation.customerId == user.userId
        ? widget.conversation.businessOwnerId
        : widget.conversation.customerId;

    try {
      await msgProv.sendChatMessage(
        senderId: user.userId,
        receiverId: receiverId,
        text: text,
      );
      if (!mounted) return;
      _msgCtrl.clear();
      setState(() => _inputError = null);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Could not send message: ${error.toString().replaceAll('Exception: ', '')}',
          ),
          backgroundColor: context.appPalette.statusRejected,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    final currentUserId = auth.currentUser?.userId ?? '';
    final msgProv = Provider.of<MessageProvider>(context);
    final messages = msgProv.currentMessages;
    if (messages.length != _lastMessageCount) {
      _lastMessageCount = messages.length;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scrollController.hasClients) {
          _scrollController.animateTo(
            _scrollController.position.maxScrollExtent,
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOut,
          );
        }
      });
    }
    final isBusinessOwner = auth.isBusinessOwner;
    final title = isBusinessOwner
        ? (widget.conversation.customerName.isNotEmpty
              ? widget.conversation.customerName
              : 'Customer')
        : (widget.conversation.businessName.isNotEmpty
              ? widget.conversation.businessName
              : 'Boutique');

    return Scaffold(
      backgroundColor: context.appPalette.background,
      appBar: AppBar(
        title: Column(
          children: [
            Text(title, style: context.appTypography.heading3),
            if (widget.conversation.relatedCostumeName != null)
              Text(
                widget.conversation.relatedCostumeName!,
                style: TextStyle(
                  fontSize: 11,
                  color: context.appPalette.primary,
                ),
              ),
          ],
        ),
      ),
      body: Column(
        children: [
          // Messages list
          Expanded(
            child: msgProv.isLoadingMessages
                ? const Center(child: CircularProgressIndicator())
                : msgProv.errorMessage != null && messages.isEmpty
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Padding(
                          padding: const EdgeInsets.all(AppDimensions.xl),
                          child: Text(
                            'Could not load messages: ${msgProv.errorMessage}',
                            textAlign: TextAlign.center,
                            style: context.appTypography.bodySecondary,
                          ),
                        ),
                        TextButton(
                          onPressed: msgProv.retryMessages,
                          child: const Text('Try again'),
                        ),
                      ],
                    ),
                  )
                : messages.isEmpty
                ? Center(
                    child: Text(
                      'No messages yet. Send a message to start.',
                      style: context.appTypography.caption,
                    ),
                  )
                : ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.all(AppDimensions.lg),
                    itemCount: messages.length,
                    itemBuilder: (context, index) {
                      final msg = messages[index];
                      final isMe = msg.senderId == currentUserId;

                      return Align(
                        alignment: isMe
                            ? Alignment.centerRight
                            : Alignment.centerLeft,
                        child: Container(
                          margin: const EdgeInsets.only(
                            bottom: AppDimensions.sm,
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppDimensions.lg,
                            vertical: AppDimensions.md,
                          ),
                          constraints: BoxConstraints(
                            maxWidth: MediaQuery.of(context).size.width * 0.75,
                          ),
                          decoration: BoxDecoration(
                            color: isMe
                                ? context.appPalette.primary
                                : context.appPalette.card,
                            borderRadius: BorderRadius.only(
                              topLeft: const Radius.circular(
                                AppDimensions.radiusMd,
                              ),
                              topRight: const Radius.circular(
                                AppDimensions.radiusMd,
                              ),
                              bottomLeft: Radius.circular(
                                isMe ? AppDimensions.radiusMd : 2,
                              ),
                              bottomRight: Radius.circular(
                                isMe ? 2 : AppDimensions.radiusMd,
                              ),
                            ),
                            border: isMe
                                ? null
                                : Border.all(color: context.appPalette.border),
                            boxShadow: [
                              BoxShadow(
                                color: context.appPalette.shadow,
                                blurRadius: 4,
                                offset: Offset(0, 1),
                              ),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: isMe
                                ? CrossAxisAlignment.end
                                : CrossAxisAlignment.start,
                            children: [
                              Text(
                                msg.message,
                                style: TextStyle(
                                  fontSize: 14,
                                  color: isMe
                                      ? context.appPalette.textLight
                                      : context.appPalette.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                DateHelpers.formatTime(msg.timestamp),
                                style: TextStyle(
                                  fontSize: 10,
                                  color: isMe
                                      ? context.appPalette.textLight.withValues(
                                          alpha: 0.78,
                                        )
                                      : context.appPalette.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),

          // Message input bar
          Container(
            padding: const EdgeInsets.all(AppDimensions.md),
            decoration: BoxDecoration(
              color: context.appPalette.surface,
              border: Border(top: BorderSide(color: context.appPalette.border)),
            ),
            child: SafeArea(
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _msgCtrl,
                      enabled: !msgProv.isSending,
                      decoration: InputDecoration(
                        hintText: 'Type your message...',
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: AppDimensions.lg,
                          vertical: AppDimensions.sm,
                        ),
                        errorText: _inputError,
                      ),
                      onChanged: (value) {
                        if (_inputError != null && value.trim().isNotEmpty) {
                          setState(() => _inputError = null);
                        }
                      },
                      onSubmitted: (_) => _sendMessage(),
                    ),
                  ),
                  const SizedBox(width: AppDimensions.sm),
                  CircleAvatar(
                    backgroundColor: context.appPalette.primary,
                    child: IconButton(
                      icon: msgProv.isSending
                          ? const SizedBox(
                              height: 18,
                              width: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(
                              Icons.send_rounded,
                              color: Colors.white,
                              size: 20,
                            ),
                      onPressed: msgProv.isSending ? null : _sendMessage,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
