import 'package:flutter/foundation.dart';
import 'package:eachat/app/utils/string_utils.dart';

class User {
  final String? id;
  final String username;
  final String firstname;
  final String lastname;
  final String mobileNumber;
  final DateTime birthday;
  final String gender;
  final String? bio;
  final String? profile;
  final String accountType;
  final String? token;
  final String? email;
  final List<dynamic>? settings;
  final String? location;
  final DateTime createdAt;
  final bool emailVerified;
  final bool mobileVerified;
  final bool isOnline;
  final DateTime? lastSeen;

  User({
    this.id,
    required this.username,
    required this.firstname,
    required this.lastname,
    required this.mobileNumber,
    required this.birthday,
    required this.gender,
    this.bio,
    this.profile,
    required this.accountType,
    this.token,
    this.email,
    this.settings,
    this.location,
    required this.createdAt,
    this.emailVerified = false,
    this.mobileVerified = false,
    this.isOnline = false,
    this.lastSeen,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'username': username,
        'firstname': firstname,
        'lastname': lastname,
        'mobile_number': mobileNumber,
        'birthday': birthday.toIso8601String(),
        'gender': gender,
        'bio': StringUtils.decodeString(bio!),
        'profile': profile,
        'accountType': accountType,
        'token': token,
        'email': email,
        'settings': settings,
        'location': StringUtils.decodeString(location!),
        'created_at': createdAt.toIso8601String(),
        'email_verified': emailVerified,
        'mobile_verified': mobileVerified,
        'is_online': isOnline,
        'last_seen': lastSeen?.toIso8601String(),
      };

  factory User.fromJson(Map<String, dynamic> json) {
    try {
      return User(
        id: json['id']?.toString(),
        username: StringUtils.decodeString(json['username'] ?? 'New User'),
        firstname: StringUtils.decodeString(json['firstname'] ?? ''),
        lastname: StringUtils.decodeString(json['lastname'] ?? ''),
        mobileNumber: json['mobile_number'] ?? '',
        birthday: DateTime.parse(
            json['birthday'] ?? DateTime.now().toIso8601String()),
        gender: json['gender'] ?? '',
        bio: StringUtils.decodeString(json['bio'] ?? ''),
        profile: json['profile'],
        accountType: json['accountType'] ?? 'personal',
        token: json['token'],
        email: json['email'],
        settings: json['settings'],
        location: StringUtils.decodeString(json['location'] ?? ''),
        createdAt: DateTime.parse(
            json['created_at'] ?? DateTime.now().toIso8601String()),
        emailVerified: json['email_verified'] ?? false,
        mobileVerified: json['mobile_verified'] ?? false,
        isOnline: json['is_online'] ?? false,
        lastSeen: json['last_seen'] != null
            ? DateTime.parse(json['last_seen'])
            : null,
      );
    } catch (e, stackTrace) {
      if (kDebugMode) {
        print('❌ Erreur parsing User: $e');
        print('🔍 JSON User reçu: $json');
        print('📍 Stack trace User: $stackTrace');
      }

      rethrow;
    }
  }
}
