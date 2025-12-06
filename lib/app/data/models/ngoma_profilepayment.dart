import 'package:flutter/foundation.dart';
import 'package:eachat/app/data/models/ngoma_user.dart';
import 'package:eachat/app/data/models/ngoma_location.dart';
import 'package:eachat/app/data/models/ngoma_category.dart' as cat;
import 'package:eachat/app/data/models/ngoma_subscription.dart';

class ProfilePaymentResponse {
  final ProfilePayment profile;
  final List<Subscription> subscriptions;
  final int subscriptionsCount;

  ProfilePaymentResponse({
    required this.profile,
    required this.subscriptions,
    required this.subscriptionsCount,
  });

  factory ProfilePaymentResponse.fromJson(Map<String, dynamic> json) {
    try {
      return ProfilePaymentResponse(
        profile: ProfilePayment.fromJson(json['profile']),
        subscriptions: (json['subscriptions'] as List?)
                ?.map((e) => Subscription.fromJson(e))
                .toList() ??
            [],
        subscriptionsCount: json['subscriptions_count'] ?? 0,
      );
    } catch (e, stackTrace) {
      if (kDebugMode) {
        print('❌ Error parsing ProfilePaymentResponse: $e');
        print('🔍 JSON received: $json');
        print('📍 Stack trace: $stackTrace');
      }
      rethrow;
    }
  }
}

class ProfilePayment {
  final int id;
  final User user;
  final List<Location> localisations;
  final bool isActive;
  final String? cniRecto;
  final String? cniVerso;
  final DateTime createdAt;
  final DateTime updatedAt;
  final List<cat.Category> categories;
  final bool isVisible;

  ProfilePayment({
    required this.id,
    required this.user,
    required this.localisations,
    required this.isActive,
    this.cniRecto,
    this.cniVerso,
    required this.createdAt,
    required this.updatedAt,
    required this.categories,
    required this.isVisible,
  });

  factory ProfilePayment.fromJson(Map<String, dynamic> json) {
    try {
      return ProfilePayment(
        id: json['id'] ?? 0,
        user: User.fromJson(json['user']),
        localisations: json['localisations'] != null
            ? List<Location>.from(
                json['localisations'].map((e) => Location.fromJson(e)))
            : [],
        isActive: json['is_active'] ?? false,
        cniRecto: json['cni_recto'],
        cniVerso: json['cni_verso'],
        createdAt: DateTime.parse(json['created_at']),
        updatedAt: DateTime.parse(json['updated_at']),
        categories: json['categories'] != null
            ? List<cat.Category>.from(
                json['categories'].map((e) => cat.Category.fromJson(e)))
            : [],
        isVisible: json['is_visible'] ?? true,
      );
    } catch (e, stackTrace) {
      if (kDebugMode) {
        print('❌ Error parsing ProfilePayment: $e');
        print('🔍 JSON received: $json');
        print('📍 Stack trace: $stackTrace');
      }
      rethrow;
    }
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user': user.toJson(),
      'localisations': localisations.map((e) => e.toJson()).toList(),
      'is_active': isActive,
      'cni_recto': cniRecto,
      'cni_verso': cniVerso,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
      'categories': categories.map((e) => e.toJson()).toList(),
      'is_visible': isVisible,
    };
  }
}
