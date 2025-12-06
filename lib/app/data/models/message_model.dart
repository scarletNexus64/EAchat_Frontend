import 'package:get/get.dart';

class MessageModel {
  final String? id;
  final String contentMessage;
  final UserModel sender;
  final UserModel receiver;
  final DateTime createdAt;
  final DateTime updatedAt;
  final bool isRead;
  final bool active;
  final List<MediaModel> media;

  MessageModel({
    this.id,
    required this.contentMessage,
    required this.sender,
    required this.receiver,
    required this.createdAt,
    required this.updatedAt,
    this.isRead = false,
    this.active = true,
    this.media = const [],
  });

  factory MessageModel.fromJson(Map<String, dynamic> json) {
    return MessageModel(
      id: json['id']?.toString(),
      contentMessage: json['content_message'] ?? '',
      sender: UserModel.fromJson(json['sender'] ?? {}),
      receiver: UserModel.fromJson(json['receiver'] ?? {}),
      createdAt: DateTime.parse(json['created_at'] ?? DateTime.now().toIso8601String()),
      updatedAt: DateTime.parse(json['updated_at'] ?? DateTime.now().toIso8601String()),
      isRead: json['isread'] ?? false,
      active: json['active'] ?? true,
      media: (json['media'] as List?)
          ?.map((m) => MediaModel.fromJson(m))
          .toList() ?? [],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'content_message': contentMessage,
      'sender': sender.toJson(),
      'receiver': receiver.toJson(),
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
      'isread': isRead,
      'active': active,
      'media': media.map((m) => m.toJson()).toList(),
    };
  }
}

class UserModel {
  final int id;
  final String username;
  final String? profile;

  UserModel({
    required this.id,
    required this.username,
    this.profile,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id'] ?? 0,
      username: json['username'] ?? '',
      profile: json['profile'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'username': username,
      'profile': profile,
    };
  }
}

class MediaModel {
  final String type;
  final String url;
  final Map<String, dynamic>? metadata;

  MediaModel({
    required this.type,
    required this.url,
    this.metadata,
  });

  factory MediaModel.fromJson(Map<String, dynamic> json) {
    return MediaModel(
      type: json['type'] ?? '',
      url: json['url'] ?? '',
      metadata: json['metadata'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'type': type,
      'url': url,
      'metadata': metadata,
    };
  }
}

class ConversationModel {
  final UserModel user;
  final MessageModel? lastMessage;
  final int unreadCount;
  final RxList<MessageModel> messages = <MessageModel>[].obs;

  ConversationModel({
    required this.user,
    this.lastMessage,
    this.unreadCount = 0,
  });

  factory ConversationModel.fromJson(Map<String, dynamic> json) {
    return ConversationModel(
      user: UserModel.fromJson(json['user'] ?? {}),
      lastMessage: json['last_message'] != null 
          ? MessageModel.fromJson(json['last_message']) 
          : null,
      unreadCount: json['unread_count'] ?? 0,
    );
  }
}