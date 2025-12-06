// lib/app/modules/notification/controllers/notification_controller.dart
import 'package:get/get.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:eachat/app/data/models/ngoma_notification.dart';
import 'package:eachat/app/data/provider/notification_provider.dart';
import 'package:eachat/app/data/storage/temp_storage_service.dart';
import 'package:eachat/app/routes/app_pages.dart';

class NotificationController extends GetxController {
  final NotificationProvider _notificationProvider =
      Get.find<NotificationProvider>();
  final TempStorageService _tempStorage = Get.find<TempStorageService>();

  final RxList<NotificationModel> notifications = <NotificationModel>[].obs;
  final RxBool isLoading = true.obs;
  final RxInt unreadCount = 0.obs;
  final RxBool hasError = false.obs;
  final RxString errorMessage = ''.obs;

  @override
  void onInit() {
    super.onInit();
    fetchNotifications();
  }

  void onPageActivated() {
    if (kDebugMode) {
      print('📱 Page des notifications activée, actualisation des données');
    }
    refreshNotifications();
  }

  Future<void> fetchNotifications() async {
    try {
      isLoading.value = true;
      hasError.value = false;
      errorMessage.value = '';

      final result = await _notificationProvider.getNotifications();

      // Trier les notifications par date (les plus récentes en premier)
      result.sort((a, b) => b.createdAt.compareTo(a.createdAt));

      notifications.assignAll(result);

      // Mettre à jour le compteur de notifications non lues
      unreadCount.value = notifications.where((n) => n.unread).length;

      if (kDebugMode) {
        print('📬 ${notifications.length} notifications récupérées');
        print('📬 ${unreadCount.value} notifications non lues');
      }
    } catch (e) {
      hasError.value = true;
      errorMessage.value =
          'Impossible de charger les notifications. Veuillez réessayer.';
      if (kDebugMode) {
        print('❌ Erreur lors de la récupération des notifications: $e');
      }
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> refreshNotifications() async {
    await fetchNotifications();
  }

  Future<bool> markAsRead(NotificationModel notification) async {
    try {
      final success = await _notificationProvider.markAsRead(notification.id);

      if (success) {
        // Mettre à jour localement
        final index = notifications.indexWhere((n) => n.id == notification.id);
        if (index != -1) {
          // Créer une nouvelle notification avec les mêmes propriétés mais marquer comme lue
          final updatedNotification = NotificationModel(
            id: notification.id,
            content: notification.content,
            unread: false,
            read: true,
            userId: notification.userId,
            createdAt: notification.createdAt,
          );

          notifications[index] = updatedNotification;
          notifications.refresh();

          // Mettre à jour le compteur
          unreadCount.value = notifications.where((n) => n.unread).length;
        }
        return true;
      }
      return false;
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur lors du marquage comme lu: $e');
      }
      return false;
    }
  }

  // Restaurer cette méthode nécessaire au FCMService
  void incrementUnreadCount() {
    unreadCount.value++;
    update();

    if (kDebugMode) {
      print('🔔 Compteur notifications incrémenté: ${unreadCount.value}');
    }
  }

  Future<void> deleteNotification(int notificationId) async {
    try {
      final success =
          await _notificationProvider.deleteNotification(notificationId);

      if (success) {
        // Supprimer localement
        notifications.removeWhere((n) => n.id == notificationId);

        // Mettre à jour le compteur
        unreadCount.value = notifications.where((n) => n.unread).length;

        Get.snackbar(
          'Succès',
          'Notification supprimée',
          backgroundColor: Colors.green[800],
          colorText: Colors.white,
          snackPosition: SnackPosition.BOTTOM,
          duration: const Duration(seconds: 2),
        );
      } else {
        Get.snackbar(
          'Erreur',
          'Impossible de supprimer la notification',
          backgroundColor: Colors.red[800],
          colorText: Colors.white,
          snackPosition: SnackPosition.BOTTOM,
        );
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur lors de la suppression: $e');
      }
      Get.snackbar(
        'Erreur',
        'Une erreur est survenue lors de la suppression',
        backgroundColor: Colors.red[800],
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM,
      );
    }
  }

  Future<void> deleteAllNotifications() async {
    try {
      // Afficher un indicateur de progression
      Get.dialog(
        Dialog(
          backgroundColor: Colors.transparent,
          elevation: 0,
          child: Center(
            child: Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.grey[800],
                borderRadius: BorderRadius.circular(10),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const CircularProgressIndicator(),
                  const SizedBox(height: 16),
                  Text(
                    'Suppression des notifications...',
                    style: TextStyle(color: Colors.white),
                  ),
                ],
              ),
            ),
          ),
        ),
        barrierDismissible: false,
      );

      final success = await _notificationProvider.deleteAllNotifications();

      Get.back(); // Fermer le dialogue

      if (success) {
        // Vider la liste locale
        notifications.clear();
        unreadCount.value = 0;

        Get.snackbar(
          'Succès',
          'Toutes les notifications ont été supprimées',
          backgroundColor: Colors.green[800],
          colorText: Colors.white,
          snackPosition: SnackPosition.BOTTOM,
          duration: const Duration(seconds: 2),
        );
      } else {
        Get.snackbar(
          'Erreur',
          'Impossible de supprimer les notifications',
          backgroundColor: Colors.red[800],
          colorText: Colors.white,
          snackPosition: SnackPosition.BOTTOM,
        );
      }
    } catch (e) {
      Get.back(); // Fermer le dialogue en cas d'erreur
      if (kDebugMode) {
        print(
            '❌ Erreur lors de la suppression de toutes les notifications: $e');
      }
      Get.snackbar(
        'Erreur',
        'Une erreur est survenue lors de la suppression',
        backgroundColor: Colors.red[800],
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM,
      );
    }
  }

  void clearAll() {
    deleteAllNotifications();
  }

  String getTimeAgo(DateTime time) {
    final now = DateTime.now();
    final difference = now.difference(time);

    if (difference.inMinutes < 1) {
      return 'à l\'instant';
    } else if (difference.inHours < 1) {
      return 'il y a ${difference.inMinutes} min';
    } else if (difference.inDays < 1) {
      return 'il y a ${difference.inHours} h';
    } else if (difference.inDays < 7) {
      return 'il y a ${difference.inDays} j';
    } else {
      return '${time.day}/${time.month}/${time.year}';
    }
  }

  // Méthode unifiée pour gérer le tap sur les notifications
  Future<void> handleNotificationTap(NotificationModel notification) async {
    // D'abord marquer comme lu si nécessaire
    if (notification.unread) {
      await markAsRead(notification);
    }

    // Puis naviguer vers la destination appropriée
    switch (notification.type) {
      case 'comment':
        final currentUserId = _tempStorage.getUserId();
        if (currentUserId != null) {
          Get.toNamed('${Routes.PROFILE}/$currentUserId');
        } else {
          Get.snackbar('Erreur', 'Impossible d\'accéder au profil',
              backgroundColor: Colors.red,
              colorText: Colors.white,
              snackPosition: SnackPosition.BOTTOM);
        }
        break;

      case 'wishlist_add':
        // Extraire le nom du produit si disponible
        final regex = RegExp(r"produit '([^']+)'");
        final match = regex.firstMatch(notification.content);
        if (match != null && match.groupCount >= 1) {
          final productName = match.group(1);
          Get.toNamed(Routes.EXPLORER, arguments: {'search': productName});
        } else {
          Get.toNamed(Routes.EXPLORER);
        }
        break;

      case 'subscription':
        Get.toNamed(Routes.PRICELIST);
        break;

      case 'product_frozen':
        Get.toNamed(Routes.PROFILE);
        break;

      case 'storage':
        Get.toNamed(Routes.PROFILVENDOR);
        break;

      case 'cni':
        Get.toNamed(Routes.PROFILE);
        break;

      case 'message':
        // Extraire l'ID de l'utilisateur si possible
        final regex = RegExp(r'utilisateur (\d+)');
        final match = regex.firstMatch(notification.content);
        if (match != null && match.groupCount >= 1) {
          final userId = match.group(1);
          Get.toNamed(Routes.MESSAGES, arguments: {'userId': userId});
        } else {
          Get.toNamed(Routes.MESSAGES);
        }
        break;

      default:
        Get.toNamed(Routes.HOME);
        break;
    }
  }

  // Calculer si des notifications non lues existent
  bool get hasUnread => unreadCount.value > 0;
}
