import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/conversation_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/message_provider.dart';
import '../../theme/colors.dart';
import '../../theme/dimensions.dart';
import '../../theme/typography.dart';
import '../../utils/date_helpers.dart';
import '../shared/widgets/empty_state.dart';
import 'chat_detail_view.dart';

class MessagesView extends StatefulWidget {
  const MessagesView({super.key});

  @override
  State<MessagesView> createState() => _MessagesViewState();
}

class _MessagesViewState extends State<MessagesView> {
  String? _boundUserId;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final userId = Provider.of<AuthProvider>(context).currentUser?.userId;
    if (userId == null) {
      Provider.of<MessageProvider>(context, listen: false).clearBinding();
      _boundUserId = null;
      return;
    }
    if (userId == _boundUserId) return;
    _boundUserId = userId;
    Provider.of<MessageProvider>(context, listen: false).bindUser(userId);
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    final msgProv = Provider.of<MessageProvider>(context);

    if (auth.isGuest) {
      return Scaffold(
        appBar: AppBar(title: const Text('Messages')),
        body: const EmptyState(
          icon: Icons.chat_bubble_outline_rounded,
          title: 'Guest Browsing',
          message:
              'Log in to communicate directly with costume rental boutiques.',
        ),
      );
    }

    final conversations = msgProv.conversations;

    return Scaffold(
      backgroundColor: context.appPalette.background,
      appBar: AppBar(title: const Text('Messages')),
      body: msgProv.isLoading
          ? const Center(child: CircularProgressIndicator())
          : msgProv.errorMessage != null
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
                    onPressed: msgProv.retryBinding,
                    child: const Text('Try again'),
                  ),
                ],
              ),
            )
          : conversations.isEmpty
          ? const EmptyState(
              icon: Icons.chat_bubble_outline_rounded,
              title: 'No Conversations Yet',
              message:
                  'Message a boutique from a costume details page to start a conversation.',
            )
          : ListView.separated(
              padding: const EdgeInsets.all(AppDimensions.lg),
              itemCount: conversations.length,
              separatorBuilder: (_, __) =>
                  const SizedBox(height: AppDimensions.sm),
              itemBuilder: (context, index) {
                final conv = conversations[index];
                return _buildConversationItem(context, conv, msgProv);
              },
            ),
    );
  }

  Widget _buildConversationItem(
    BuildContext context,
    ConversationModel conv,
    MessageProvider msgProv,
  ) {
    return Container(
      decoration: BoxDecoration(
        color: context.appPalette.card,
        borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
        border: Border.all(color: context.appPalette.border),
      ),
      child: Material(
        color: Colors.transparent,
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(
            horizontal: AppDimensions.lg,
            vertical: AppDimensions.xs,
          ),
          leading: CircleAvatar(
            backgroundColor: context.appPalette.primarySubtle,
            backgroundImage: conv.businessImage?.isNotEmpty == true
                ? CachedNetworkImageProvider(conv.businessImage!)
                : null,
            child: conv.businessImage?.isNotEmpty != true
                ? Icon(
                    Icons.storefront_rounded,
                    color: context.appPalette.primary,
                  )
                : null,
          ),
          title: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  conv.businessName.isNotEmpty
                      ? conv.businessName
                      : 'Boutique Concierge',
                  style: context.appTypography.heading3,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Text(
                DateHelpers.formatTime(conv.lastMessageAt),
                style: context.appTypography.caption,
              ),
            ],
          ),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (conv.relatedCostumeName != null) ...[
                const SizedBox(height: 2),
                Text(
                  'Regarding: ${conv.relatedCostumeName}',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: context.appPalette.primary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
              const SizedBox(height: 2),
              Text(
                conv.lastMessage.isEmpty ? 'No messages yet' : conv.lastMessage,
                style: context.appTypography.bodySecondary,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
          onTap: () {
            msgProv.selectConversation(conv);
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => ChatDetailView(conversation: conv),
              ),
            );
          },
        ),
      ),
    );
  }
}
