import 'dart:convert';
import 'dart:math';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart';
import 'package:eachat/app/data/core/api_constants.dart';
import 'package:eachat/app/data/models/ngoma_notification.dart';
import 'package:eachat/app/data/storage/temp_storage_service.dart';

class NotificationProvider extends GetxService {
  final TempStorageService _tempStorage = Get.find<TempStorageService>();

  Future<List<NotificationModel>> getNotifications() async {
    try {
      final token = _tempStorage.getAuthToken();
      final userId = _tempStorage.getUserId();

      if (kDebugMode) {
        print('🔐 Token: ${token != null ? "disponible" : "non disponible"}');
        print('👤 UserID: $userId');
      }

      if (token == null || userId == null) {
        if (kDebugMode) {
          print(
              '⚠️ Authentification incomplète - Token: ${token != null}, UserID: ${userId != null}');
        }
        throw Exception(
            'Token d\'authentification ou ID utilisateur non trouvé');
      }

      final url = '${ApiConstants.baseUrl}/notifications/?user_id=$userId';

      if (kDebugMode) {
        print('🌐 Appel API: $url');
      }

      final response = await http.get(
        Uri.parse(url),
        headers: {
          'Authorization': token,
          'Content-Type': 'application/json',
        },
      );

      if (kDebugMode) {
        print('📊 Statut réponse: ${response.statusCode}');
        print('📄 Contenu: ${_truncateResponse(response.body)}');
      }

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        final notifications =
            data.map((json) => NotificationModel.fromJson(json)).toList();

        if (kDebugMode) {
          print('📬 ${notifications.length} notifications récupérées');
          if (notifications.isNotEmpty) {
            print(
                '📝 Première notification: ${notifications.first.content.substring(0, min(50, notifications.first.content.length))}...');
          }
        }

        return notifications;
      } else {
        if (kDebugMode) {
          print('❌ Échec API: ${response.statusCode} - ${response.body}');
        }
        throw Exception(
            'Échec de récupération des notifications: ${response.statusCode}');
      }
    } catch (e) {
      if (kDebugMode) {
        print('💥 Exception: $e');
      }
      return [];
    }
  }

  Future<List<NotificationModel>> getUnreadNotifications() async {
    try {
      final token = _tempStorage.getAuthToken();
      final userId = _tempStorage.getUserId();

      if (token == null || userId == null) {
        if (kDebugMode) {
          print('⚠️ Authentification incomplète pour notifications non lues');
        }
        throw Exception(
            'Token d\'authentification ou ID utilisateur non trouvé');
      }

      final url =
          '${ApiConstants.baseUrl}/notifications/unread/?user_id=$userId';

      if (kDebugMode) {
        print('🌐 Appel API non lues: $url');
      }

      final response = await http.get(
        Uri.parse(url),
        headers: {
          'Authorization': token,
          'Content-Type': 'application/json',
        },
      );

      if (kDebugMode) {
        print('📊 Statut réponse non lues: ${response.statusCode}');
        print('📄 Contenu: ${_truncateResponse(response.body)}');
      }

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        final notifications =
            data.map((json) => NotificationModel.fromJson(json)).toList();

        if (kDebugMode) {
          print('🔔 ${notifications.length} notifications non lues récupérées');
        }

        return notifications;
      } else {
        if (kDebugMode) {
          print('❌ Échec API non lues: ${response.statusCode}');
        }
        throw Exception(
            'Échec de récupération des notifications non lues: ${response.statusCode}');
      }
    } catch (e) {
      if (kDebugMode) {
        print('💥 Exception non lues: $e');
      }
      return [];
    }
  }

  Future<bool> markAsRead(int notificationId) async {
    try {
      final token = _tempStorage.getAuthToken();
      if (token == null) {
        if (kDebugMode) {
          print('⚠️ Token manquant pour marquer comme lu');
        }
        throw Exception('Token d\'authentification non trouvé');
      }

      final url =
          '${ApiConstants.baseUrl}/notifications/$notificationId/update/';

      if (kDebugMode) {
        print('🌐 Marquer comme lu: $url');
        print('📝 Notification ID: $notificationId');
      }

      final response = await http.patch(
        Uri.parse(url),
        headers: {
          'Authorization': token,
          'Content-Type': 'application/json',
        },
        body: json.encode({
          'read': true,
          'unread': false,
        }),
      );

      if (kDebugMode) {
        print('📊 Statut marquer comme lu: ${response.statusCode}');
        print('📄 Réponse: ${_truncateResponse(response.body)}');
      }

      if (response.statusCode == 200) {
        if (kDebugMode) {
          print('✅ Notification $notificationId marquée comme lue avec succès');
        }
        return true;
      } else {
        if (kDebugMode) {
          print('❌ Échec marquer comme lu: ${response.statusCode}');
        }
        return false;
      }
    } catch (e) {
      if (kDebugMode) {
        print('💥 Exception marquer comme lu: $e');
      }
      return false;
    }
  }

  Future<bool> deleteNotification(int notificationId) async {
    try {
      final token = _tempStorage.getAuthToken();
      if (token == null) {
        if (kDebugMode) {
          print('⚠️ Token manquant pour suppression');
        }
        throw Exception('Token d\'authentification non trouvé');
      }

      final url = '${ApiConstants.baseUrl}/notifications/$notificationId/';

      if (kDebugMode) {
        print('🌐 Supprimer notification: $url');
        print('🗑️ Suppression de notification ID: $notificationId');
      }

      final response = await http.delete(
        Uri.parse(url),
        headers: {
          'Authorization': token,
        },
      );

      if (kDebugMode) {
        print('📊 Statut suppression: ${response.statusCode}');
      }

      final success = response.statusCode == 204 || response.statusCode == 200;

      if (kDebugMode) {
        if (success) {
          print('✅ Notification $notificationId supprimée avec succès');
        } else {
          print('❌ Échec suppression: ${response.statusCode}');
        }
      }

      return success;
    } catch (e) {
      if (kDebugMode) {
        print('💥 Exception suppression: $e');
      }
      return false;
    }
  }

  Future<bool> deleteAllNotifications() async {
    try {
      final token = _tempStorage.getAuthToken();
      final userId = _tempStorage.getUserId();

      if (token == null || userId == null) {
        if (kDebugMode) {
          print('⚠️ Authentification incomplète pour suppression massive');
        }
        throw Exception(
            'Token d\'authentification ou ID utilisateur non trouvé');
      }

      final url = '${ApiConstants.baseUrl}/notifications/delete-all/';

      if (kDebugMode) {
        print('🌐 Supprimer toutes: $url');
        print('🧹 Nettoyage des notifications pour user: $userId');
      }

      final response = await http.delete(
        Uri.parse(url),
        headers: {
          'Authorization': token,
          'Content-Type': 'application/json',
        },
        body: json.encode({
          'user_id': userId,
        }),
      );

      if (kDebugMode) {
        print('📊 Statut suppression massive: ${response.statusCode}');
      }

      final success = response.statusCode == 204 || response.statusCode == 200;

      if (kDebugMode) {
        if (success) {
          print('✅ Toutes les notifications supprimées avec succès');
        } else {
          print('❌ Échec suppression massive: ${response.statusCode}');
          if (response.body.isNotEmpty) {
            print('📄 Détails: ${response.body}');
          }
        }
      }

      return success;
    } catch (e) {
      if (kDebugMode) {
        print('💥 Exception suppression massive: $e');
      }
      return false;
    }
  }

  Future<NotificationModel?> getNotificationById(int notificationId) async {
    try {
      final token = _tempStorage.getAuthToken();
      if (token == null) {
        if (kDebugMode) {
          print('⚠️ Token manquant pour récupération détaillée');
        }
        throw Exception('Token d\'authentification non trouvé');
      }

      final url = '${ApiConstants.baseUrl}/notifications/$notificationId/';

      if (kDebugMode) {
        print('🌐 Récupération détaillée: $url');
        print('🔍 Recherche notification ID: $notificationId');
      }

      final response = await http.get(
        Uri.parse(url),
        headers: {
          'Authorization': token,
          'Content-Type': 'application/json',
        },
      );

      if (kDebugMode) {
        print('📊 Statut récupération détaillée: ${response.statusCode}');
      }

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final notification = NotificationModel.fromJson(data);

        if (kDebugMode) {
          print(
              '✅ Notification $notificationId récupérée: ${notification.content.substring(0, min(50, notification.content.length))}...');
        }

        return notification;
      } else {
        if (kDebugMode) {
          print('❌ Échec récupération détaillée: ${response.statusCode}');
        }
        return null;
      }
    } catch (e) {
      if (kDebugMode) {
        print('💥 Exception récupération détaillée: $e');
      }
      return null;
    }
  }

  String _truncateResponse(String response) {
    if (response.isEmpty) return "[]";
    try {
      return response.length <= 100
          ? response
          : '${response.substring(0, 100)}...';
    } catch (e) {
      return response.length <= 100
          ? response
          : '${response.substring(0, 100)}...';
    }
  }
}
