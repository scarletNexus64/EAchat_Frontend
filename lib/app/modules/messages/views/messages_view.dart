import 'package:flutter/material.dart';
import 'package:get/get.dart' hide Trans;
import 'package:easy_localization/easy_localization.dart';
import 'package:eachat/app/utils/theme/app_theme_system.dart';
import 'package:eachat/app/modules/messages/controllers/messages_controller.dart';
import 'package:eachat/app/data/models/message_model.dart';
import 'package:cached_network_image/cached_network_image.dart';

class MessagesView extends GetView<MessagesController> {
  const MessagesView({super.key});

  @override
  Widget build(BuildContext context) {
    Get.put(MessagesController());
    
    return Scaffold(
      backgroundColor: context.backgroundColor,
      appBar: AppBar(
        title: Text(
          'messages'.tr(),
          style: context.textStyle(
            FontSizeType.h5,
            fontWeight: FontWeight.bold,
            color: context.primaryTextColor,
            shadows: [],
          ),
        ),
        backgroundColor: context.backgroundColor,
        elevation: 0,
        centerTitle: true,
        automaticallyImplyLeading: false,
        actions: [
          IconButton(
            icon: Icon(
              Icons.search_rounded,
              color: AppThemeSystem.primaryColor,
            ),
            onPressed: () {
              // Search conversations
            },
          ),
        ],
      ),
      body: Obx(() {
        if (controller.isLoading.value && controller.conversations.isEmpty) {
          return const Center(
            child: CircularProgressIndicator(),
          );
        }

        if (controller.conversations.isEmpty) {
          return _buildEmptyState(context);
        }

        return RefreshIndicator(
          onRefresh: controller.loadConversations,
          child: ListView.builder(
            itemCount: controller.conversations.length,
            itemBuilder: (context, index) {
              final conversation = controller.conversations[index];
              final isOnline = controller.isUserOnline(conversation.user.id);
              
              return _buildConversationTile(
                context,
                conversation,
                isOnline,
              );
            },
          ),
        );
      }),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppThemeSystem.primaryColor.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.chat_bubble_outline_rounded,
              size: 80,
              color: AppThemeSystem.primaryColor,
            ),
          ),
          const SizedBox(height: 24),
          Text(
            'no_messages_yet'.tr(),
            style: context.textStyle(
              FontSizeType.h5,
              fontWeight: FontWeight.bold,
              color: context.primaryTextColor,
              shadows: [],
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'start_conversation_to_buy_sell'.tr(),
            style: context.textStyle(
              FontSizeType.body2,
              color: context.secondaryTextColor,
              shadows: [],
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 32),
          ElevatedButton.icon(
            onPressed: () {
              Get.offAllNamed('/main', arguments: {'initialIndex': 1});
            },
            icon: const Icon(Icons.explore_rounded),
            label: Text('explore_products'.tr()),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppThemeSystem.primaryColor,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildConversationTile(
    BuildContext context,
    ConversationModel conversation,
    bool isOnline,
  ) {
    final lastMessage = conversation.lastMessage;
    final hasUnread = conversation.unreadCount > 0;
    
    return InkWell(
      onTap: () => controller.openConversation(conversation),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: Colors.grey.withValues(alpha: 0.2),
              width: 0.5,
            ),
          ),
        ),
        child: Row(
          children: [
            // Avatar with online indicator
            Stack(
              children: [
                CircleAvatar(
                  radius: 28,
                  backgroundColor: AppThemeSystem.primaryColor.withValues(alpha: 0.1),
                  backgroundImage: conversation.user.profile != null
                      ? CachedNetworkImageProvider(conversation.user.profile!)
                      : null,
                  child: conversation.user.profile == null
                      ? Text(
                          conversation.user.username[0].toUpperCase(),
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: AppThemeSystem.primaryColor,
                          ),
                        )
                      : null,
                ),
                if (isOnline)
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: Container(
                      width: 16,
                      height: 16,
                      decoration: BoxDecoration(
                        color: Colors.green,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: context.backgroundColor,
                          width: 2,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(width: 12),
            
            // Conversation details
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          conversation.user.username,
                          style: context.textStyle(
                            FontSizeType.body1,
                            fontWeight: hasUnread ? FontWeight.bold : FontWeight.w500,
                            color: context.primaryTextColor,
                            shadows: [],
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (lastMessage != null)
                        Text(
                          _formatTime(lastMessage.createdAt),
                          style: context.textStyle(
                            FontSizeType.caption,
                            color: hasUnread 
                                ? AppThemeSystem.primaryColor 
                                : context.secondaryTextColor,
                            shadows: [],
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          lastMessage?.contentMessage ?? 'no_messages'.tr(),
                          style: context.textStyle(
                            FontSizeType.body2,
                            color: hasUnread 
                                ? context.primaryTextColor 
                                : context.secondaryTextColor,
                            fontWeight: hasUnread ? FontWeight.w500 : FontWeight.normal,
                            shadows: [],
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (hasUnread)
                        Container(
                          margin: const EdgeInsets.only(left: 8),
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: AppThemeSystem.primaryColor,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            conversation.unreadCount > 99 
                                ? '99+' 
                                : conversation.unreadCount.toString(),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatTime(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);
    
    if (difference.inDays > 7) {
      return DateFormat('dd/MM/yyyy').format(dateTime);
    } else if (difference.inDays > 0) {
      return '${difference.inDays}j';
    } else if (difference.inHours > 0) {
      return '${difference.inHours}h';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes}m';
    } else {
      return 'now'.tr();
    }
  }
}