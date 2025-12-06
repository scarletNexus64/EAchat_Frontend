import 'package:flutter/material.dart';

class NotificationModel {
  final int id;
  final String content;
  final bool unread;
  final bool read;
  final int userId;
  final DateTime createdAt;

  NotificationModel({
    required this.id,
    required this.content,
    required this.unread,
    required this.read,
    required this.userId,
    required this.createdAt,
  });

IconData get icon {
  if (content.toLowerCase().contains('commentaire')) {
    return Icons.rate_review;
  } else if (content.toLowerCase().contains('épinglé') || 
      content.toLowerCase().contains('favoris')) {
    return Icons.favorite;
  } else if (content.toLowerCase().contains('message')) {
    return Icons.message;
  } else if (content.toLowerCase().contains('paiement')) {
    return Icons.payment;
  } else if (content.toLowerCase().contains('premium')) {
    return Icons.workspace_premium;
  } else {
    return Icons.notifications;
  }
}

  String get type {
    if (content.toLowerCase().contains('commentaire')) return 'comment';
    if (content.toLowerCase().contains('épinglé') || content.toLowerCase().contains('favoris')) return 'wishlist_add';
    if (content.toLowerCase().contains('abonn')) return 'subscription';
    if (content.toLowerCase().contains('produit') || content.toLowerCase().contains('article')) return 'product_frozen';
    if (content.toLowerCase().contains('stockage') || content.toLowerCase().contains('espace')) return 'storage';
    if (content.toLowerCase().contains('cni') || content.toLowerCase().contains('identité')) return 'cni';
    if (content.toLowerCase().contains('message')) return 'message';
    return 'default';
  }

Color get iconColor {
  if (content.toLowerCase().contains('commentaire')) {
    return Colors.purple;
  } else if (content.toLowerCase().contains('épinglé') || 
      content.toLowerCase().contains('favoris')) {
    return Colors.pink;
  } else if (content.toLowerCase().contains('message')) {
    return Colors.green;
  } else if (content.toLowerCase().contains('paiement')) {
    return Colors.blue;
  } else if (content.toLowerCase().contains('premium')) {
    return Colors.amber;
  } else {
    return Colors.orange;
  }
}

  factory NotificationModel.fromJson(Map<String, dynamic> json) {
    return NotificationModel(
      id: json['id'],
      content: json['content'] ?? '',
      unread: json['unread'] ?? true,
      read: json['read'] ?? false,
      userId: json['user'] ?? 0,
      createdAt: json['created_at'] != null 
          ? DateTime.parse(json['created_at']) 
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'content': content,
      'unread': unread,
      'read': read,
      'user': userId,
      'created_at': createdAt.toIso8601String(),
    };
  }
  
}

extension NotificationUIHelper on NotificationModel {
  String get title {
    List<String> parts = content.split('. ');
    return parts.first;
  }
  
  DateTime get time => createdAt;
  
  bool get isRead => read;
  
IconData get icon {
  if (content.toLowerCase().contains('commentaire')) {
    return Icons.rate_review;
  } else if (content.toLowerCase().contains('épinglé') || 
      content.toLowerCase().contains('favoris')) {
    return Icons.favorite;
  } else if (content.toLowerCase().contains('message')) {
    return Icons.message;
  } else if (content.toLowerCase().contains('paiement')) {
    return Icons.payment;
  } else if (content.toLowerCase().contains('premium')) {
    return Icons.workspace_premium;
  } else {
    return Icons.notifications;
  }
}
  
Color get iconColor {
  if (content.toLowerCase().contains('commentaire')) {
    return Colors.purple;
  } else if (content.toLowerCase().contains('épinglé') || 
      content.toLowerCase().contains('favoris')) {
    return Colors.pink;
  } else if (content.toLowerCase().contains('message')) {
    return Colors.green;
  } else if (content.toLowerCase().contains('paiement')) {
    return Colors.blue;
  } else if (content.toLowerCase().contains('premium')) {
    return Colors.amber;
  } else {
    return Colors.orange;
  }
}

}