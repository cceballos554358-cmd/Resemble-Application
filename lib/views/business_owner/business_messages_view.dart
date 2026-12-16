import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/message_provider.dart';
import '../../theme/colors.dart';
import '../../theme/dimensions.dart';
import '../../theme/typography.dart';
import '../../utils/date_helpers.dart';
import '../customer/chat_detail_view.dart';
import '../shared/widgets/empty_state.dart';

class BusinessMessagesView extends StatefulWidget {
  const BusinessMessagesView({super.key});

  @override
  State<BusinessMessagesView> createState() => _BusinessMessagesViewState();
}

class _BusinessMessagesViewState extends State<BusinessMessagesView> {
  @override
  void initState() {
    super.initState();
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final bizId =
        auth.currentBusiness?.businessId ?? 'biz_${auth.currentUser?.userId}';
    final msgProv = Provider.of<MessageProvider>(context, listen: false);
    msgProv.bindBusiness(bizId);
  }

  @override
  Widget build(BuildContext context) {
    final msgProv = Provider.of<MessageProvider>(context);
    final conversations = msgProv.conversations;

    return Scaffold(
      backgroundColor: context.appPalette.background,
      appBar: AppBar(title: const Text('Customer Inquiries')),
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
              title: 'No Inquiries Yet',
              message:
                  'Direct customer questions and rental inquiries will appear here.',
            )
          : ListView.separated(
              padding: const EdgeInsets.all(AppDimensions.lg),
              itemCount: conversations.length,
              separatorBuilder: (_, _) =>
                  const SizedBox(height: AppDimensions.sm),
              itemBuilder: (context, index) {
                final conv = conversations[index];
                return Container(
                  decoration: BoxDecoration(
                    color: context.appPalette.card,
                    borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
                    border: Border.all(color: context.appPalette.border),
                  ),
                  child: Material(
                    color: Colors.transparent,
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: context.appPalette.primarySubtle,
                        backgroundImage: conv.customerImage?.isNotEmpty == true
                            ? CachedNetworkImageProvider(conv.customerImage!)
                            : null,
                        child: conv.customerImage?.isNotEmpty != true
                            ? Text(
                                conv.customerName.isNotEmpty
                                    ? conv.customerName[0].toUpperCase()
                                    : 'C',
                                style: TextStyle(
                                  color: context.appPalette.primary,
                                  fontWeight: FontWeight.bold,
                                ),
                              )
                            : null,
                      ),
                      title: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              conv.customerName.isNotEmpty
                                  ? conv.customerName
                                  : 'Customer',
                              style: context.appTypography.heading3,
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
                              'Costume: ${conv.relatedCostumeName}',
                              style: TextStyle(
                                fontSize: 11,
                                color: context.appPalette.primary,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                          const SizedBox(height: 2),
                          Text(
                            conv.lastMessage.isEmpty
                                ? 'No messages yet'
                                : conv.lastMessage,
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
              },
            ),
    );
  }
}
