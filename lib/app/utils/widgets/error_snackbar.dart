import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:eachat/app/data/core/ngoma_exception.dart';
import 'package:eachat/app/utils/theme/ngoma_theme.dart';

/// Widget pour afficher des messages d'erreur cohérents
class ErrorSnackbar {
  /// Affiche un message d'erreur standard
  static void show({
    required dynamic error,
    String? title,
    Duration duration = const Duration(seconds: 5),
    VoidCallback? onRetry,
    bool showAction = true,
  }) {
    final message = ErrorHandler.getErrorMessage(error);
    final errorCode = error is NgomaException ? error.code : null;

    Get.snackbar(
      title ?? 'Erreur',
      message,
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: Colors.red.shade600,
      colorText: Colors.white,
      duration: duration,
      margin: const EdgeInsets.all(16),
      borderRadius: 12,
      icon: const Icon(
        Icons.error_outline,
        color: Colors.white,
        size: 28,
      ),
      shouldIconPulse: true,
      barBlur: 20,
      isDismissible: true,
      dismissDirection: DismissDirection.horizontal,
      forwardAnimationCurve: Curves.easeOutBack,
      mainButton: showAction && onRetry != null
          ? TextButton(
              onPressed: () {
                Get.closeCurrentSnackbar();
                onRetry();
              },
              child: const Text(
                'Réessayer',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            )
          : null,
      snackStyle: SnackStyle.FLOATING,
      overlayBlur: 0.5,
      overlayColor: Colors.black.withValues(alpha: 0.1),
    );

    // Si c'est une erreur réseau, ajouter une action suggérée
    if (errorCode == ErrorCodes.networkError ||
        errorCode == ErrorCodes.timeout) {
      Future.delayed(duration - const Duration(seconds: 1), () {
        if (Get.isSnackbarOpen) {
          Get.closeCurrentSnackbar();
        }
      });
    }
  }

  /// Affiche un message de succès
  static void showSuccess({
    required String message,
    String? title,
    Duration duration = const Duration(seconds: 3),
  }) {
    Get.snackbar(
      title ?? 'Succès',
      message,
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: Colors.green.shade600,
      colorText: Colors.white,
      duration: duration,
      margin: const EdgeInsets.all(16),
      borderRadius: 12,
      icon: const Icon(
        Icons.check_circle_outline,
        color: Colors.white,
        size: 28,
      ),
      shouldIconPulse: false,
      barBlur: 20,
      isDismissible: true,
      dismissDirection: DismissDirection.horizontal,
      forwardAnimationCurve: Curves.easeOutBack,
      snackStyle: SnackStyle.FLOATING,
    );
  }

  /// Affiche un message d'avertissement
  static void showWarning({
    required String message,
    String? title,
    Duration duration = const Duration(seconds: 4),
    VoidCallback? onAction,
    String? actionLabel,
  }) {
    Get.snackbar(
      title ?? 'Attention',
      message,
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: Colors.orange.shade700,
      colorText: Colors.white,
      duration: duration,
      margin: const EdgeInsets.all(16),
      borderRadius: 12,
      icon: const Icon(
        Icons.warning_amber_outlined,
        color: Colors.white,
        size: 28,
      ),
      shouldIconPulse: true,
      barBlur: 20,
      isDismissible: true,
      dismissDirection: DismissDirection.horizontal,
      forwardAnimationCurve: Curves.easeOutBack,
      mainButton: onAction != null
          ? TextButton(
              onPressed: () {
                Get.closeCurrentSnackbar();
                onAction();
              },
              child: Text(
                actionLabel ?? 'Action',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            )
          : null,
      snackStyle: SnackStyle.FLOATING,
    );
  }

  /// Affiche un message d'information
  static void showInfo({
    required String message,
    String? title,
    Duration duration = const Duration(seconds: 3),
  }) {
    Get.snackbar(
      title ?? 'Information',
      message,
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: ngoma.primaryColor,
      colorText: Colors.white,
      duration: duration,
      margin: const EdgeInsets.all(16),
      borderRadius: 12,
      icon: const Icon(
        Icons.info_outline,
        color: Colors.white,
        size: 28,
      ),
      shouldIconPulse: false,
      barBlur: 20,
      isDismissible: true,
      dismissDirection: DismissDirection.horizontal,
      forwardAnimationCurve: Curves.easeOutBack,
      snackStyle: SnackStyle.FLOATING,
    );
  }

  /// Affiche un message de connexion réseau
  static void showNetworkError({
    VoidCallback? onRetry,
  }) {
    show(
      error: NgomaException(
        message:
            "Problème de connexion. Vérifiez votre connexion internet et réessayez.",
        code: ErrorCodes.networkError,
      ),
      title: 'Connexion perdue',
      onRetry: onRetry,
      duration: const Duration(seconds: 6),
    );
  }

  /// Affiche un message pour les erreurs de validation de formulaire
  static void showValidationError({
    required String message,
  }) {
    Get.snackbar(
      'Validation',
      message,
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: Colors.red.shade600,
      colorText: Colors.white,
      duration: const Duration(seconds: 4),
      margin: const EdgeInsets.all(16),
      borderRadius: 12,
      icon: const Icon(
        Icons.rule,
        color: Colors.white,
        size: 28,
      ),
      shouldIconPulse: false,
      barBlur: 20,
      isDismissible: true,
      dismissDirection: DismissDirection.horizontal,
      forwardAnimationCurve: Curves.easeOutBack,
      snackStyle: SnackStyle.FLOATING,
    );
  }

  /// Affiche un message de session expirée
  static void showSessionExpired({
    required VoidCallback onLogin,
  }) {
    Get.snackbar(
      'Session expirée',
      'Votre session a expiré. Veuillez vous reconnecter.',
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: Colors.red.shade600,
      colorText: Colors.white,
      duration: const Duration(seconds: 6),
      margin: const EdgeInsets.all(16),
      borderRadius: 12,
      icon: const Icon(
        Icons.timer_off,
        color: Colors.white,
        size: 28,
      ),
      shouldIconPulse: true,
      barBlur: 20,
      isDismissible: false,
      mainButton: TextButton(
        onPressed: () {
          Get.closeCurrentSnackbar();
          onLogin();
        },
        child: const Text(
          'Se reconnecter',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      snackStyle: SnackStyle.FLOATING,
      overlayBlur: 0.8,
      overlayColor: Colors.black.withValues(alpha: 0.4),
    );
  }
}
