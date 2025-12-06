import 'package:flutter/material.dart';
import 'package:get/get.dart'  hide Trans;
import 'package:easy_localization/easy_localization.dart';
import 'package:eachat/app/utils/theme/app_theme_system.dart';
import 'package:eachat/app/modules/messages/controllers/messages_controller.dart';
import 'package:eachat/app/data/models/message_model.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:eachat/app/modules/messages/widgets/message_bubble.dart';
import 'package:eachat/app/modules/messages/widgets/message_input.dart';
import 'package:get_storage/get_storage.dart';

class ChatView extends GetView<MessagesController> {
  const ChatView({super.key});

  @override
  Widget build(BuildContext context) {
    final ConversationModel conversation = Get.arguments;
    final storage = GetStorage();
    final currentUserId = storage.read('user_id') ?? 0;
    
    return Scaffold(
      backgroundColor: context.backgroundColor,
      appBar: AppBar(
        backgroundColor: context.backgroundColor,
        elevation: 0,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back_ios_rounded,
            color: context.primaryTextColor,
          ),
          onPressed: () {
            controller.clearCurrentConversation();
            Get.back();
          },
        ),
        title: InkWell(
          onTap: () {
            // Navigate to user profile
          },
          child: Row(
            children: [
              Stack(
                children: [
                  CircleAvatar(
                    radius: 20,
                    backgroundColor: AppThemeSystem.primaryColor.withValues(alpha: 0.1),
                    backgroundImage: conversation.user.profile != null
                        ? CachedNetworkImageProvider(conversation.user.profile!)
                        : null,
                    child: conversation.user.profile == null
                        ? Text(
                            conversation.user.username[0].toUpperCase(),
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: AppThemeSystem.primaryColor,
                            ),
                          )
                        : null,
                  ),
                  Obx(() {
                    final isOnline = controller.isUserOnline(conversation.user.id);
                    return isOnline
                        ? Positioned(
                            right: 0,
                            bottom: 0,
                            child: Container(
                              width: 12,
                              height: 12,
                              decoration: BoxDecoration(
                                color: Colors.green,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: context.backgroundColor,
                                  width: 2,
                                ),
                              ),
                            ),
                          )
                        : const SizedBox.shrink();
                  }),
                ],
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      conversation.user.username,
                      style: context.textStyle(
                        FontSizeType.body1,
                        fontWeight: FontWeight.bold,
                        color: context.primaryTextColor,
                        shadows: [],
                      ),
                    ),
                    Obx(() {
                      final isTyping = controller.isUserTyping(conversation.user.id);
                      final isOnline = controller.isUserOnline(conversation.user.id);
                      
                      if (isTyping) {
                        return Text(
                          'typing'.tr(),
                          style: context.textStyle(
                            FontSizeType.caption,
                            color: AppThemeSystem.primaryColor,
                            shadows: [],
                          ),
                        );
                      } else if (isOnline) {
                        return Text(
                          'online'.tr(),
                          style: context.textStyle(
                            FontSizeType.caption,
                            color: Colors.green,
                            shadows: [],
                          ),
                        );
                      } else {
                        return Text(
                          'offline'.tr(),
                          style: context.textStyle(
                            FontSizeType.caption,
                            color: context.secondaryTextColor,
                            shadows: [],
                          ),
                        );
                      }
                    }),
                  ],
                ),
              ),
            ],
          ),
        ),
        actions: [
          PopupMenuButton<String>(
            icon: Icon(
              Icons.more_vert_rounded,
              color: context.primaryTextColor,
            ),
            onSelected: (value) {
              switch (value) {
                case 'clear':
                  _showClearChatDialog(context);
                  break;
                case 'block':
                  _showBlockUserDialog(context, conversation.user.username);
                  break;
                case 'report':
                  _showReportDialog(context);
                  break;
              }
            },
            itemBuilder: (BuildContext context) => [
              PopupMenuItem<String>(
                value: 'clear',
                child: Row(
                  children: [
                    const Icon(Icons.delete_outline_rounded),
                    const SizedBox(width: 12),
                    Text('clear_chat'.tr()),
                  ],
                ),
              ),
              PopupMenuItem<String>(
                value: 'block',
                child: Row(
                  children: [
                    const Icon(Icons.block_rounded),
                    const SizedBox(width: 12),
                    Text('block_user'.tr()),
                  ],
                ),
              ),
              PopupMenuItem<String>(
                value: 'report',
                child: Row(
                  children: [
                    const Icon(Icons.report_outlined),
                    const SizedBox(width: 12),
                    Text('report'.tr()),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          // Messages list
          Expanded(
            child: Obx(() {
              if (controller.isLoading.value && controller.messages.isEmpty) {
                return const Center(
                  child: CircularProgressIndicator(),
                );
              }

              if (controller.messages.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.chat_bubble_outline_rounded,
                        size: 64,
                        color: context.secondaryTextColor.withValues(alpha: 0.5),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'start_conversation'.tr(),
                        style: context.textStyle(
                          FontSizeType.body1,
                          color: context.secondaryTextColor,
                          shadows: [],
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'say_hello'.tr(),
                        style: context.textStyle(
                          FontSizeType.body2,
                          color: context.secondaryTextColor.withValues(alpha: 0.7),
                          shadows: [],
                        ),
                      ),
                    ],
                  ),
                );
              }

              return Stack(
                children: [
                  ListView.builder(
                    controller: controller.scrollController,
                    reverse: true,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    itemCount: controller.messages.length + 
                        (controller.isLoadingMore.value ? 1 : 0),
                    itemBuilder: (context, index) {
                      if (controller.isLoadingMore.value && index == controller.messages.length) {
                        return const Center(
                          child: Padding(
                            padding: EdgeInsets.all(8.0),
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        );
                      }

                      final message = controller.messages[index];
                      final isMe = message.sender.id == currentUserId;
                      final showAvatar = index == 0 || 
                          controller.messages[index - 1].sender.id != message.sender.id;
                      final showTime = index == controller.messages.length - 1 ||
                          _shouldShowTime(
                            message.createdAt,
                            controller.messages[index + 1].createdAt,
                          );

                      return MessageBubble(
                        message: message,
                        isMe: isMe,
                        showAvatar: showAvatar,
                        showTime: showTime,
                        onLongPress: () => _showMessageOptions(context, message, isMe),
                      );
                    },
                  ),
                  
                  // Typing indicator
                  Obx(() {
                    final isTyping = controller.isUserTyping(conversation.user.id);
                    return AnimatedPositioned(
                      duration: const Duration(milliseconds: 200),
                      bottom: isTyping ? 10 : -50,
                      left: 16,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: Theme.of(context).brightness == Brightness.dark ? Colors.grey[800] : Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.1),
                              blurRadius: 4,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            CircleAvatar(
                              radius: 12,
                              backgroundColor: AppThemeSystem.primaryColor.withValues(alpha: 0.1),
                              backgroundImage: conversation.user.profile != null
                                  ? CachedNetworkImageProvider(conversation.user.profile!)
                                  : null,
                              child: conversation.user.profile == null
                                  ? Text(
                                      conversation.user.username[0].toUpperCase(),
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                        color: AppThemeSystem.primaryColor,
                                      ),
                                    )
                                  : null,
                            ),
                            const SizedBox(width: 8),
                            _buildTypingIndicator(),
                          ],
                        ),
                      ),
                    );
                  }),
                ],
              );
            }),
          ),
          
          // Message input
          MessageInput(
            controller: controller.messageController,
            onSend: controller.sendMessage,
            onImageTap: controller.sendImage,
            onVideoTap: controller.sendVideo,
            onTypingChanged: (isTyping) {
              controller.sendTypingNotification(isTyping);
            },
          ),
        ],
      ),
    );
  }

  Widget _buildTypingIndicator() {
    return Row(
      children: List.generate(3, (index) {
        return AnimatedContainer(
          duration: Duration(milliseconds: 300 + (index * 100)),
          margin: const EdgeInsets.symmetric(horizontal: 2),
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            color: Colors.grey,
            shape: BoxShape.circle,
          ),
        );
      }),
    );
  }

  bool _shouldShowTime(DateTime current, DateTime next) {
    return current.difference(next).inMinutes.abs() > 5;
  }

  void _showMessageOptions(BuildContext context, MessageModel message, bool isMe) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Theme.of(context).brightness == Brightness.dark ? Colors.grey[800] : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (BuildContext context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (message.media.isEmpty)
                ListTile(
                  leading: const Icon(Icons.copy_rounded),
                  title: Text('copy'.tr()),
                  onTap: () {
                    // Copy to clipboard
                    Get.back();
                  },
                ),
              if (isMe)
                ListTile(
                  leading: const Icon(Icons.edit_rounded),
                  title: Text('edit'.tr()),
                  onTap: () {
                    Get.back();
                    _showEditMessageDialog(context, message);
                  },
                ),
              if (isMe)
                ListTile(
                  leading: const Icon(Icons.delete_rounded, color: Colors.red),
                  title: Text('delete'.tr(), style: const TextStyle(color: Colors.red)),
                  onTap: () {
                    Get.back();
                    controller.deleteMessage(message.id!);
                  },
                ),
              ListTile(
                leading: const Icon(Icons.reply_rounded),
                title: Text('reply'.tr()),
                onTap: () {
                  Get.back();
                  // Implement reply functionality
                },
              ),
              ListTile(
                leading: const Icon(Icons.forward_rounded),
                title: Text('forward'.tr()),
                onTap: () {
                  Get.back();
                  // Implement forward functionality
                },
              ),
            ],
          ),
        );
      },
    );
  }

  void _showEditMessageDialog(BuildContext context, MessageModel message) {
    final editController = TextEditingController(text: message.contentMessage);
    
    Get.dialog(
      AlertDialog(
        title: Text('edit_message'.tr()),
        content: TextField(
          controller: editController,
          maxLines: null,
          decoration: InputDecoration(
            hintText: 'enter_new_message'.tr(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: Text('cancel'.tr()),
          ),
          TextButton(
            onPressed: () {
              final newContent = editController.text.trim();
              if (newContent.isNotEmpty) {
                controller.editMessage(message.id!, newContent);
              }
              Get.back();
            },
            child: Text('save'.tr()),
          ),
        ],
      ),
    );
  }

  void _showClearChatDialog(BuildContext context) {
    Get.dialog(
      AlertDialog(
        title: Text('clear_chat'.tr()),
        content: Text('clear_chat_confirmation'.tr()),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: Text('cancel'.tr()),
          ),
          TextButton(
            onPressed: () {
              // Implement clear chat
              Get.back();
            },
            child: Text('clear'.tr(), style: const TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  void _showBlockUserDialog(BuildContext context, String username) {
    Get.dialog(
      AlertDialog(
        title: Text('block_user'.tr()),
        content: Text('block_user_confirmation'.tr(namedArgs: {'username': username})),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: Text('cancel'.tr()),
          ),
          TextButton(
            onPressed: () {
              // Implement block user
              Get.back();
            },
            child: Text('block'.tr(), style: const TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  void _showReportDialog(BuildContext context) {
    Get.dialog(
      AlertDialog(
        title: Text('report_user'.tr()),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('report_reason'.tr()),
            // Add report reasons
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: Text('cancel'.tr()),
          ),
          TextButton(
            onPressed: () {
              // Implement report
              Get.back();
            },
            child: Text('report'.tr(), style: const TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
}