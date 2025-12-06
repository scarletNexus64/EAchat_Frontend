import 'dart:async';
import 'package:dio/dio.dart' as dio;
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:eachat/app/data/models/message_model.dart';
import 'package:eachat/app/services/websocket_service.dart';
import 'package:eachat/app/utils/constants.dart';
import 'package:get_storage/get_storage.dart';

class MessagesController extends GetxController {
  final WebSocketService _webSocketService = Get.find<WebSocketService>();
  final dio.Dio _dio = dio.Dio();
  final storage = GetStorage();
  
  final conversations = <ConversationModel>[].obs;
  final currentConversation = Rxn<ConversationModel>();
  final messages = <MessageModel>[].obs;
  final isLoading = false.obs;
  final isLoadingMore = false.obs;
  final isSending = false.obs;
  final typingUsers = <int>{}.obs;
  final onlineUsers = <int>{}.obs;
  
  final messageController = TextEditingController();
  final scrollController = ScrollController();
  final ImagePicker _picker = ImagePicker();
  
  StreamSubscription? _messageSubscription;
  Timer? _typingTimer;
  int? _currentReceiverId;
  int _currentPage = 1;
  bool _hasMore = true;
  
  @override
  void onInit() {
    super.onInit();
    _setupWebSocket();
    _setupScrollListener();
    loadConversations();
  }

  void _setupWebSocket() {
    _webSocketService.connect();
    
    _messageSubscription = _webSocketService.messageStream.listen((message) {
      _handleNewMessage(message);
    });
    
    ever(_webSocketService.typingUsers.obs, (_) {
      typingUsers.value = _webSocketService.typingUsers;
    });
    
    ever(_webSocketService.onlineUsers.obs, (_) {
      onlineUsers.value = _webSocketService.onlineUsers;
    });
  }

  void _setupScrollListener() {
    scrollController.addListener(() {
      if (scrollController.position.pixels == scrollController.position.maxScrollExtent) {
        if (!isLoadingMore.value && _hasMore) {
          loadMoreMessages();
        }
      }
    });
  }

  void _handleNewMessage(MessageModel message) {
    // Add to messages if in current conversation
    if (_currentReceiverId != null &&
        (message.sender.id == _currentReceiverId || 
         message.receiver.id == _currentReceiverId)) {
      messages.insert(0, message);
    }
    
    // Update conversation list
    final conversationIndex = conversations.indexWhere((c) =>
        c.user.id == message.sender.id || c.user.id == message.receiver.id);
    
    if (conversationIndex != -1) {
      final conv = conversations[conversationIndex];
      conversations[conversationIndex] = ConversationModel(
        user: conv.user,
        lastMessage: message,
        unreadCount: message.sender.id != _getCurrentUserId() && !message.isRead 
            ? conv.unreadCount + 1 
            : conv.unreadCount,
      );
      // Sort to bring recent conversation to top
      conversations.sort((a, b) => 
          (b.lastMessage?.createdAt ?? DateTime(2000))
          .compareTo(a.lastMessage?.createdAt ?? DateTime(2000)));
    }
  }

  Future<void> loadConversations() async {
    try {
      isLoading.value = true;
      
      final token = storage.read('token');
      _dio.options.headers['Authorization'] = 'Bearer $token';
      
      final response = await _dio.get('${Constants.baseUrl}/api/messages/');
      
      if (response.statusCode == 200) {
        final List data = response.data;
        conversations.value = data
            .map((json) => ConversationModel.fromJson(json))
            .toList();
      }
    } catch (e) {
      print('Error loading conversations: $e');
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> loadMessages(int userId) async {
    try {
      isLoading.value = true;
      _currentReceiverId = userId;
      _currentPage = 1;
      _hasMore = true;
      
      final token = storage.read('token');
      _dio.options.headers['Authorization'] = 'Bearer $token';
      
      final response = await _dio.get(
        '${Constants.baseUrl}/api/messages/detail/$userId/',
        queryParameters: {
          'page': _currentPage,
          'limit': 20,
        },
      );
      
      if (response.statusCode == 200) {
        final List data = response.data;
        messages.value = data
            .map((json) => MessageModel.fromJson(json))
            .toList()
            .reversed
            .toList();
        
        // Mark messages as read
        for (var msg in messages.where((m) => !m.isRead && m.sender.id == userId)) {
          _webSocketService.sendReadReceipt(msg.id!);
        }
        
        // Scroll to bottom after loading
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (scrollController.hasClients) {
            scrollController.jumpTo(0);
          }
        });
      }
    } catch (e) {
      Get.snackbar(
        'Erreur',
        'Impossible de charger les messages',
        backgroundColor: Colors.red.withValues(alpha: 0.1),
      );
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> loadMoreMessages() async {
    if (!_hasMore || _currentReceiverId == null) return;
    
    try {
      isLoadingMore.value = true;
      _currentPage++;
      
      final token = storage.read('token');
      _dio.options.headers['Authorization'] = 'Bearer $token';
      
      final response = await _dio.get(
        '${Constants.baseUrl}/api/messages/detail/$_currentReceiverId/',
        queryParameters: {
          'page': _currentPage,
          'limit': 20,
        },
      );
      
      if (response.statusCode == 200) {
        final List data = response.data;
        if (data.isEmpty) {
          _hasMore = false;
        } else {
          final newMessages = data
              .map((json) => MessageModel.fromJson(json))
              .toList()
              .reversed
              .toList();
          messages.addAll(newMessages);
        }
      }
    } catch (e) {
      _currentPage--; // Revert page on error
    } finally {
      isLoadingMore.value = false;
    }
  }

  void sendMessage() {
    final text = messageController.text.trim();
    if (text.isEmpty || _currentReceiverId == null) return;
    
    messageController.clear();
    _webSocketService.sendMessage(
      receiverId: _currentReceiverId!,
      message: text,
    );
  }

  Future<void> sendImage() async {
    final XFile? image = await _picker.pickImage(source: ImageSource.gallery);
    if (image == null || _currentReceiverId == null) return;
    
    try {
      isSending.value = true;
      
      final token = storage.read('token');
      final formData = dio.FormData.fromMap({
        'receiver_id': _currentReceiverId,
        'content_message': 'Photo',
        'image': await dio.MultipartFile.fromFile(image.path),
      });
      
      _dio.options.headers['Authorization'] = 'Bearer $token';
      
      final response = await _dio.post(
        '${Constants.baseUrl}/api/messages/',
        data: formData,
      );
      
      if (response.statusCode == 201) {
        final message = MessageModel.fromJson(response.data);
        messages.insert(0, message);
      }
    } catch (e) {
      Get.snackbar(
        'Erreur',
        'Impossible d\'envoyer l\'image',
        backgroundColor: Colors.red.withValues(alpha: 0.1),
      );
    } finally {
      isSending.value = false;
    }
  }

  Future<void> sendVideo() async {
    final XFile? video = await _picker.pickVideo(source: ImageSource.gallery);
    if (video == null || _currentReceiverId == null) return;
    
    try {
      isSending.value = true;
      
      final token = storage.read('token');
      final formData = dio.FormData.fromMap({
        'receiver_id': _currentReceiverId,
        'content_message': 'Vidéo',
        'video': await dio.MultipartFile.fromFile(video.path),
      });
      
      _dio.options.headers['Authorization'] = 'Bearer $token';
      
      final response = await _dio.post(
        '${Constants.baseUrl}/api/messages/',
        data: formData,
      );
      
      if (response.statusCode == 201) {
        final message = MessageModel.fromJson(response.data);
        messages.insert(0, message);
      }
    } catch (e) {
      Get.snackbar(
        'Erreur',
        'Impossible d\'envoyer la vidéo',
        backgroundColor: Colors.red.withValues(alpha: 0.1),
      );
    } finally {
      isSending.value = false;
    }
  }

  void sendTypingNotification(bool isTyping) {
    if (_currentReceiverId == null) return;
    
    _webSocketService.sendTypingNotification(
      receiverId: _currentReceiverId!,
      isTyping: isTyping,
    );
    
    if (isTyping) {
      _typingTimer?.cancel();
      _typingTimer = Timer(const Duration(seconds: 3), () {
        sendTypingNotification(false);
      });
    } else {
      _typingTimer?.cancel();
    }
  }

  void deleteMessage(String messageId) {
    _webSocketService.deleteMessage(messageId);
    messages.removeWhere((m) => m.id == messageId);
  }

  void editMessage(String messageId, String newContent) {
    _webSocketService.editMessage(
      messageId: messageId,
      newContent: newContent,
    );
  }

  void updateMessageReadStatus(String messageId, bool isRead) {
    final index = messages.indexWhere((m) => m.id == messageId);
    if (index != -1) {
      final oldMessage = messages[index];
      messages[index] = MessageModel(
        id: oldMessage.id,
        contentMessage: oldMessage.contentMessage,
        sender: oldMessage.sender,
        receiver: oldMessage.receiver,
        createdAt: oldMessage.createdAt,
        updatedAt: oldMessage.updatedAt,
        isRead: isRead,
        active: oldMessage.active,
        media: oldMessage.media,
      );
    }
  }

  void removeMessage(String messageId) {
    messages.removeWhere((m) => m.id == messageId);
  }

  void updateMessage(MessageModel updatedMessage) {
    final index = messages.indexWhere((m) => m.id == updatedMessage.id);
    if (index != -1) {
      messages[index] = updatedMessage;
    }
  }

  void openConversation(ConversationModel conversation) {
    currentConversation.value = conversation;
    loadMessages(conversation.user.id);
    Get.toNamed('/chat', arguments: conversation);
  }

  void clearCurrentConversation() {
    currentConversation.value = null;
    messages.clear();
    _currentReceiverId = null;
  }

  int _getCurrentUserId() {
    // Get from storage or auth service
    return storage.read('user_id') ?? 0;
  }

  bool isUserOnline(int userId) {
    return onlineUsers.contains(userId);
  }

  bool isUserTyping(int userId) {
    return typingUsers.contains(userId);
  }

  @override
  void onClose() {
    messageController.dispose();
    scrollController.dispose();
    _messageSubscription?.cancel();
    _typingTimer?.cancel();
    super.onClose();
  }
}