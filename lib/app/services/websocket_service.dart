import 'dart:async';
import 'dart:convert';
import 'package:get/get.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import 'package:eachat/app/data/models/message_model.dart';
import 'package:eachat/app/services/auth_service.dart';
import 'package:get_storage/get_storage.dart';

class WebSocketService extends GetxService {
  WebSocketChannel? _channel;
  final _messageController = StreamController<MessageModel>.broadcast();
  final _connectionStatus = Rx<WebSocketStatus>(WebSocketStatus.disconnected);
  final _typingUsers = <int>{}.obs;
  final _onlineUsers = <int>{}.obs;
  Timer? _reconnectTimer;
  Timer? _pingTimer;
  
  String? _baseUrl;
  String? _token;
  int _reconnectAttempts = 0;
  static const _maxReconnectAttempts = 5;
  static const _reconnectDelay = Duration(seconds: 3);

  Stream<MessageModel> get messageStream => _messageController.stream;
  WebSocketStatus get connectionStatus => _connectionStatus.value;
  bool get isConnected => _connectionStatus.value == WebSocketStatus.connected;
  Set<int> get typingUsers => _typingUsers;
  Set<int> get onlineUsers => _onlineUsers;

  Future<WebSocketService> init() async {
    try {
      final authService = Get.find<AuthService>();
      _token = authService.token;
    } catch (e) {
      // If AuthService is not found, try to get token from storage
      final storage = GetStorage();
      _token = storage.read('token');
    }
    
    // Configure base URL based on your backend
    const backendUrl = 'ws://localhost:8000'; // Adjust to your backend URL
    _baseUrl = backendUrl;
    
    return this;
  }

  void connect() {
    if (_channel != null) {
      disconnect();
    }

    if (_token == null || _baseUrl == null) {
      print('WebSocket: Cannot connect - missing token or URL');
      return;
    }

    try {
      _connectionStatus.value = WebSocketStatus.connecting;
      
      final wsUrl = '$_baseUrl/ws/chat/?token=$_token';
      _channel = WebSocketChannel.connect(Uri.parse(wsUrl));
      
      _channel!.stream.listen(
        _handleMessage,
        onError: _handleError,
        onDone: _handleDone,
      );
      
      _connectionStatus.value = WebSocketStatus.connected;
      _reconnectAttempts = 0;
      _startPingTimer();
      
      print('WebSocket: Connected successfully');
    } catch (e) {
      print('WebSocket: Connection error: $e');
      _handleError(e);
    }
  }

  void _handleMessage(dynamic message) {
    try {
      final data = json.decode(message);
      final type = data['type'] ?? '';
      
      switch (type) {
        case 'chat_message':
          final messageData = data['message'];
          if (messageData != null) {
            final msg = MessageModel.fromJson(messageData);
            _messageController.add(msg);
          }
          break;
          
        case 'read_receipt':
          final messageInfo = data['message'];
          if (messageInfo != null) {
            // Handle read receipt
            Get.find<MessagesController>().updateMessageReadStatus(
              messageInfo['id'],
              messageInfo['isread'] ?? true,
            );
          }
          break;
          
        case 'typing_notification':
          final senderId = data['sender_id'];
          final isTyping = data['is_typing'] ?? false;
          if (senderId != null) {
            if (isTyping) {
              _typingUsers.add(int.parse(senderId.toString()));
            } else {
              _typingUsers.remove(int.parse(senderId.toString()));
            }
          }
          break;
          
        case 'user_presence':
          final userId = data['user_id'];
          final action = data['action'];
          if (userId != null) {
            final id = int.parse(userId.toString());
            if (action == 'online') {
              _onlineUsers.add(id);
            } else if (action == 'offline') {
              _onlineUsers.remove(id);
            }
          }
          break;
          
        case 'message_action':
          final action = data['action'];
          if (action == 'delete') {
            final messageId = data['message_id'];
            Get.find<MessagesController>().removeMessage(messageId);
          } else if (action == 'edit') {
            final messageData = data['message'];
            if (messageData != null) {
              final msg = MessageModel.fromJson(messageData);
              Get.find<MessagesController>().updateMessage(msg);
            }
          }
          break;
          
        case 'pong':
          // Ping response received
          break;
          
        case 'error':
          final errorCode = data['code'];
          final errorMessage = data['message'];
          print('WebSocket Error: $errorCode - $errorMessage');
          Get.snackbar('Erreur', errorMessage ?? 'Une erreur est survenue');
          break;
      }
    } catch (e) {
      print('WebSocket: Error handling message: $e');
    }
  }

  void sendMessage({
    required int receiverId,
    required String message,
    List<Map<String, dynamic>>? media,
  }) {
    if (!isConnected) {
      print('WebSocket: Cannot send - not connected');
      return;
    }

    final data = {
      'type': 'chat_message',
      'receiver_id': receiverId,
      'message': message,
      if (media != null && media.isNotEmpty) 'media': media,
    };

    _send(data);
  }

  void sendReadReceipt(String messageId) {
    if (!isConnected) return;

    final data = {
      'type': 'read_receipt',
      'message_id': messageId,
    };

    _send(data);
  }

  void sendTypingNotification({
    required int receiverId,
    required bool isTyping,
  }) {
    if (!isConnected) return;

    final data = {
      'type': 'typing_notification',
      'receiver_id': receiverId,
      'is_typing': isTyping,
    };

    _send(data);
  }

  void sendUserPresence({
    required int userId,
    required String action,
  }) {
    if (!isConnected) return;

    final data = {
      'type': 'user_presence',
      'user_id': userId,
      'action': action, // 'online' or 'offline'
    };

    _send(data);
  }

  void deleteMessage(String messageId) {
    if (!isConnected) return;

    final data = {
      'type': 'message_action',
      'action': 'delete',
      'message_id': messageId,
    };

    _send(data);
  }

  void editMessage({
    required String messageId,
    required String newContent,
  }) {
    if (!isConnected) return;

    final data = {
      'type': 'message_action',
      'action': 'edit',
      'message': {
        'id': messageId,
        'content_message': newContent,
      },
    };

    _send(data);
  }

  void _send(Map<String, dynamic> data) {
    try {
      _channel?.sink.add(json.encode(data));
    } catch (e) {
      print('WebSocket: Error sending message: $e');
    }
  }

  void _handleError(error) {
    print('WebSocket: Error: $error');
    _connectionStatus.value = WebSocketStatus.error;
    _scheduleReconnect();
  }

  void _handleDone() {
    print('WebSocket: Connection closed');
    _connectionStatus.value = WebSocketStatus.disconnected;
    _stopPingTimer();
    _scheduleReconnect();
  }

  void _scheduleReconnect() {
    if (_reconnectAttempts >= _maxReconnectAttempts) {
      print('WebSocket: Max reconnect attempts reached');
      return;
    }

    _reconnectTimer?.cancel();
    _reconnectTimer = Timer(_reconnectDelay, () {
      _reconnectAttempts++;
      print('WebSocket: Attempting reconnect $_reconnectAttempts/$_maxReconnectAttempts');
      connect();
    });
  }

  void _startPingTimer() {
    _stopPingTimer();
    _pingTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (isConnected) {
        _send({'type': 'ping'});
      }
    });
  }

  void _stopPingTimer() {
    _pingTimer?.cancel();
    _pingTimer = null;
  }

  void disconnect() {
    _reconnectTimer?.cancel();
    _stopPingTimer();
    _channel?.sink.close();
    _channel = null;
    _connectionStatus.value = WebSocketStatus.disconnected;
    _typingUsers.clear();
    _onlineUsers.clear();
  }

  @override
  void onClose() {
    disconnect();
    _messageController.close();
    super.onClose();
  }
}

enum WebSocketStatus {
  disconnected,
  connecting,
  connected,
  error,
}

// Import this in messages controller
class MessagesController extends GetxController {
  void updateMessageReadStatus(String messageId, bool isRead) {
    // Implement in controller
  }

  void removeMessage(String messageId) {
    // Implement in controller
  }

  void updateMessage(MessageModel message) {
    // Implement in controller
  }
}