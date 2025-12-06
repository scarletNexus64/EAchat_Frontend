// lib/app/modules/notification/views/notification_view.dart
import 'package:flutter/material.dart';
import 'package:get/get.dart' hide Trans;
import 'package:easy_localization/easy_localization.dart';
import 'package:eachat/app/data/models/ngoma_notification.dart';
import '../controllers/notification_controller.dart';
import 'package:eachat/app/utils/theme/app_theme_system.dart';

class NotificationView extends GetView<NotificationController> {
  const NotificationView({super.key});

  @override
  Widget build(BuildContext context) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      controller.onPageActivated();
    });
    return Scaffold(
      backgroundColor: context.backgroundColor,
      appBar: AppBar(
        backgroundColor: context.backgroundColor,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: context.primaryTextColor),
          onPressed: () => Get.back(),
        ),
        title: Text(
          'notifications'.tr(),
          style: TextStyle(
            color: context.primaryTextColor,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          // Uniquement l'action pour tout effacer
          IconButton(
            icon: Icon(Icons.delete_sweep, color: context.primaryTextColor),
            onPressed: () => _showClearConfirmationDialog(context),
            tooltip: 'clear_all'.tr(),
          ),
          const SizedBox(width: 8),
        ],
        centerTitle: true,
      ),
      body: _buildBody(context),
    );
  }

  Widget _buildBody(BuildContext context) {
    return RefreshIndicator(
      onRefresh: controller.refreshNotifications,
      color: AppThemeSystem.primaryColor,
      backgroundColor: context.surfaceColor,
      child: Obx(() {
        if (controller.isLoading.value) {
          return _buildLoadingState(context);
        } else if (controller.hasError.value) {
          return _buildErrorState(context);
        } else if (controller.notifications.isEmpty) {
          return _buildEmptyState(context);
        } else {
          return _buildNotificationsList(context);
        }
      }),
    );
  }

  Widget _buildLoadingState(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(
            color: AppThemeSystem.primaryColor,
          ),
          const SizedBox(height: 16),
          Text(
            'loading_notifications'.tr(),
            style: TextStyle(
              color: context.primaryTextColor,
              fontSize: 16,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.error_outline,
            size: 80,
            color: Colors.redAccent,
          ),
          const SizedBox(height: 16),
          Text(
            'an_error_occurred'.tr(),
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: context.primaryTextColor,
            ),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 40),
            child: Text(
              controller.errorMessage.value,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16,
                color: context.primaryTextColor.withValues(alpha: 0.7),
              ),
            ),
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: controller.refreshNotifications,
            style: ElevatedButton.styleFrom(
              backgroundColor: context.surfaceColor,
              foregroundColor: context.primaryTextColor,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            ),
            icon: const Icon(Icons.refresh, size: 20),
            label: Text('retry'.tr()),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.notifications_none,
            size: 80,
            color: context.primaryTextColor.withValues(alpha: 0.3),
          ),
          const SizedBox(height: 16),
          Text(
            'no_notification'.tr(),
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: context.primaryTextColor,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'will_be_notified'.tr(),
            style: TextStyle(
              fontSize: 16,
              color: context.primaryTextColor.withValues(alpha: 0.7),
            ),
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: controller.refreshNotifications,
            style: ElevatedButton.styleFrom(
              backgroundColor: context.surfaceColor,
              foregroundColor: context.primaryTextColor,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            ),
            icon: const Icon(Icons.refresh, size: 20),
            label: Text('refresh'.tr()),
          ),
        ],
      ),
    );
  }

  Widget _buildNotificationsList(BuildContext context) {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: controller.notifications.length,
      itemBuilder: (context, index) {
        final notification = controller.notifications[index];
        return _buildNotificationCard(context, notification);
      },
    );
  }

  Widget _buildNotificationCard(
      BuildContext context, NotificationModel notification) {
    return Dismissible(
      key: Key('notification_${notification.id}'),
      background: _buildDismissBackground(alignment: Alignment.centerLeft),
      secondaryBackground:
          _buildDismissBackground(alignment: Alignment.centerRight),
      onDismissed: (direction) {
        controller.deleteNotification(notification.id);
      },
      confirmDismiss: (direction) async {
        return await _showDeleteConfirmation(context);
      },
      child: Card(
        margin: const EdgeInsets.only(bottom: 12),
        color: notification.read
            ? context.surfaceColor
            : AppThemeSystem.primaryColor.withValues(alpha: 0.1),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: notification.read
                ? Colors.transparent
                : AppThemeSystem.primaryColor.withValues(alpha: 0.3),
            width: 1,
          ),
        ),
        elevation: notification.read ? 2 : 3,
        child: InkWell(
          // Un simple tap pour naviguer et marquer comme lue
          onTap: () => controller.handleNotificationTap(notification),
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Icône de la notification
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: notification.iconColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    notification.icon,
                    color: notification.iconColor,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                // Contenu texte de la notification
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              notification.content.split('. ').first,
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: notification.read
                                    ? FontWeight.normal
                                    : FontWeight.bold,
                                color: context.primaryTextColor,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Text(
                            controller.getTimeAgo(notification.createdAt),
                            style: TextStyle(
                              fontSize: 12,
                              color: context.primaryTextColor
                                  .withValues(alpha: 0.6),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      // Texte du contenu
                      Text(
                        notification.content,
                        style: TextStyle(
                          fontSize: 14,
                          color:
                              context.primaryTextColor.withValues(alpha: 0.8),
                          fontWeight: notification.read
                              ? FontWeight.normal
                              : FontWeight.w500,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),

                      // Badge "Non lu" si applicable
                      if (!notification.read)
                        Container(
                          margin: const EdgeInsets.only(top: 8),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppThemeSystem.primaryColor
                                .withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            'unread'.tr(),
                            style: TextStyle(
                              fontSize: 12,
                              color: AppThemeSystem.primaryColor,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDismissBackground({required Alignment alignment}) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.red.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(16),
      ),
      alignment: alignment,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Icon(
        Icons.delete_outline,
        color: Colors.red,
        size: 28,
      ),
    );
  }

  Future<bool> _showDeleteConfirmation(BuildContext context) async {
    return await showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          backgroundColor: context.surfaceColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: Text(
            'delete_notification'.tr(),
            style: TextStyle(color: context.primaryTextColor),
          ),
          content: Text(
            'confirm_delete_notification'.tr(),
            style: TextStyle(
                color: context.primaryTextColor.withValues(alpha: 0.8)),
          ),
          actions: [
            TextButton(
              child: Text(
                'cancel'.tr(),
                style: TextStyle(color: context.primaryTextColor),
              ),
              onPressed: () => Navigator.of(context).pop(false),
            ),
            TextButton(
              child: Text(
                'delete'.tr(),
                style: TextStyle(color: Colors.redAccent),
              ),
              onPressed: () => Navigator.of(context).pop(true),
            ),
          ],
        );
      },
    );
  }

  void _showClearConfirmationDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          backgroundColor: context.surfaceColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: Text(
            'delete_all_notifications'.tr(),
            style: TextStyle(color: context.primaryTextColor),
          ),
          content: Text(
            'confirm_delete_all'.tr(),
            style: TextStyle(
                color: context.primaryTextColor.withValues(alpha: 0.8)),
          ),
          actions: [
            TextButton(
              child: Text(
                'cancel'.tr(),
                style: TextStyle(color: context.primaryTextColor),
              ),
              onPressed: () => Navigator.of(context).pop(),
            ),
            TextButton(
              child: Text(
                'delete_all'.tr(),
                style: TextStyle(color: Colors.redAccent),
              ),
              onPressed: () {
                controller.clearAll();
                Navigator.of(context).pop();
              },
            ),
          ],
        );
      },
    );
  }
}
