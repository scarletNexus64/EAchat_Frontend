import 'package:eachat/app/utils/string_utils.dart';

class Comment {
  final int? id;
  final int sender;
  final String senderUsername;
  final int receiver;
  final String receiverUsername;
  final String content;
  final int rating;
  final String created;
  final String updated;

  Comment({
    this.id,
    required this.sender,
    required this.senderUsername,
    required this.receiver,
    required this.receiverUsername,
    required this.content,
    required this.rating,
    required this.created,
    required this.updated,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'sender': sender,
      'sender_username': StringUtils.decodeString(senderUsername),
      'receiver': receiver,
      'receiver_username': StringUtils.decodeString(receiverUsername),
      'content': StringUtils.decodeString(content),
      'rating': rating,
      'created': created,
      'updated': updated,
    };
  }

  static Comment fromJson(Map<String, dynamic> json) {
    return Comment(
      id: json['id'],
      sender: json['sender'],
      senderUsername: StringUtils.decodeString(json['sender_username']),
      receiver: json['receiver'],
      receiverUsername: StringUtils.decodeString(json['receiver_username']),
      content: StringUtils.decodeString(json['content']),
      rating: json['rating'] ?? 0,
      created: json['created'],
      updated: json['updated'],
    );
  }
}
