import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:eachat/app/data/core/api_constants.dart';
import 'package:eachat/app/data/models/ngoma_user.dart';
import 'package:eachat/app/utils/string_utils.dart';

class Message {
  String id;
  User sender;
  User receiver;
  String contentMessage;
  DateTime createdAt;
  DateTime updatedAt;
  bool active;
  bool isRead;
  final List<MessageMedia> media;

  Message({
    required this.id,
    required this.sender,
    required this.receiver,
    required this.contentMessage,
    required this.createdAt,
    required this.updatedAt,
    this.active = true,
    this.isRead = false,
    this.media = const [],
  });

  factory Message.fromJson(Map<String, dynamic> json) {
    String contentMessage = StringUtils.decodeString(json['content_message']);
    try {
      final bytes = utf8.encode(contentMessage);
      contentMessage = utf8.decode(bytes, allowMalformed: true);
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur lors du décodage du message: $e');
      }
    }
    return Message(
      id: json['id'].toString(),
      sender: User.fromJson(json['sender']),
      receiver: User.fromJson(json['receiver']),
      contentMessage: StringUtils.decodeString(json['content_message']),
      createdAt: DateTime.parse(json['created_at']),
      updatedAt: DateTime.parse(json['updated_at']),
      active: json['active'] ?? true,
      isRead: json['isread'] ?? false,
      media: (json['media'] as List? ?? [])
          .map((m) => MessageMedia.fromJson(m))
          .toList(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'sender_id': sender.id,
      'receiver_id': receiver.id,
      'content_message': StringUtils.decodeString(contentMessage),
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
      'active': active,
      'isread': isRead,
      'media': media.map((m) => m.toJson()).toList(),
    };
  }

  Message copyWith({
    String? id,
    User? sender,
    User? receiver,
    String? contentMessage,
    DateTime? createdAt,
    DateTime? updatedAt,
    bool? active,
    bool? isRead,
    List<MessageMedia>? media,
  }) {
    return Message(
      id: id ?? this.id,
      sender: sender ?? this.sender,
      receiver: receiver ?? this.receiver,
      contentMessage: StringUtils.decodeString(contentMessage!),
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      active: active ?? this.active,
      isRead: isRead ?? this.isRead,
      media: media ?? this.media,
    );
  }
}

class MessageMedia {
  final String type;
  final String url;
  final Map<String, dynamic>? metadata;

  MessageMedia({
    required this.type,
    required this.url,
    this.metadata,
  });

  factory MessageMedia.fromJson(Map<String, dynamic> json) {
    return MessageMedia(
      type: json['type'] ?? '',
      url: json['url'] ?? '',
      metadata: json['metadata'] is Map
          ? Map<String, dynamic>.from(json['metadata'])
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'type': type,
      'url': url,
      'metadata': metadata,
    };
  }

  bool get isAudio => type == 'audio';
  bool get isImage => type == 'image';
  bool get isVideo => type == 'video';
  String getFullUrl(String baseUrl) {
    String mediaUrl = ApiConstants.mediaBaseUrl;

    if (url.startsWith('http://') || url.startsWith('https://')) {
      return url;
    }

    if (mediaUrl.endsWith('/')) {
      mediaUrl = mediaUrl.substring(0, mediaUrl.length - 1);
    }

    String cleanUrl = url;
    if (cleanUrl.startsWith('/')) {
      cleanUrl = cleanUrl.substring(1);
    }

    if (cleanUrl.startsWith('media/')) {
      return '$mediaUrl/$cleanUrl';
    } else {
      return '$mediaUrl/media/$cleanUrl';
    }
  }
}
