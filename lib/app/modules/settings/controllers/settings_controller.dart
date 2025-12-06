import 'package:flutter/material.dart';
import 'package:eachat/app/data/services/auth_service.dart';
import 'package:eachat/app/data/storage/temp_storage_service.dart';
import 'package:eachat/app/routes/app_pages.dart';
import 'package:get/get.dart' hide Trans;
import 'package:easy_localization/easy_localization.dart';
import 'package:eachat/app/utils/theme/ngoma_theme.dart';
import 'package:eachat/app/utils/theme/app_theme_system.dart';
import 'package:eachat/app/modules/profilvendor/views/delete_account_widget.dart';
import 'package:eachat/app/modules/profilvendor/views/delete_confirmation_widget.dart';
import 'package:eachat/app/data/core/api_constants.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class SettingsController extends GetxController {
  final RxString currentLanguage = 'Français'.obs;
  final RxBool notificationsEnabled = true.obs;
  final RxString imageQuality = 'Haute'.obs;

  final storageService = Get.put(TempStorageService(), permanent: true);

  // Variables pour la suppression de compte
  final isDeletingAccount = false.obs;
  String selectedDeleteReason = '';

  @override
  void onInit() {
    super.onInit();
    loadLanguagePreference();
  }

  void loadLanguagePreference() {
    final savedLanguage = storageService.getLanguagePreference();
    if (savedLanguage != null) {
      currentLanguage.value = savedLanguage;
    }
  }

  void toggleNotifications(bool value) {
    notificationsEnabled.value = value;
    // TODO: Implémenter la logique de persistance
  }

  void changeLanguage(String? newLanguage) async {
    if (newLanguage != null) {
      currentLanguage.value = newLanguage;

      // Changer la locale de l'application
      Locale newLocale;
      if (newLanguage == 'English') {
        newLocale = const Locale('en');
      } else {
        newLocale = const Locale('fr');
      }

      // Utiliser EasyLocalization pour changer la langue
      await Get.context!.setLocale(newLocale);

      // Sauvegarder le choix dans le stockage local
      storageService.saveLanguagePreference(newLanguage);

      // Forcer la mise à jour de l'interface
      Get.forceAppUpdate();

      Get.snackbar(
        'language'.tr(),
        newLanguage == 'Français'
            ? 'Langue changée vers Français'
            : 'Language changed to English',
        backgroundColor: ngoma.primaryColor,
        colorText: Colors.white,
        duration: const Duration(seconds: 2),
        snackPosition: SnackPosition.BOTTOM,
        margin: const EdgeInsets.all(16),
      );
    }
  }

  void logout() {
    Get.dialog(
      Builder(
        builder: (context) => AlertDialog(
          backgroundColor: AppThemeSystem.getSurfaceColor(context),
          shape: RoundedRectangleBorder(
            borderRadius: context.borderRadius(BorderRadiusType.medium),
          ),
          titlePadding: EdgeInsets.all(context.horizontalPadding),
          contentPadding: EdgeInsets.symmetric(
            horizontal: context.horizontalPadding,
            vertical: context.elementSpacing,
          ),
          actionsPadding: EdgeInsets.all(context.horizontalPadding),
          title: Text(
            'logout'.tr(),
            style: context.h5.copyWith(
              color: AppThemeSystem.getPrimaryTextColor(context),
            ),
          ),
          content: Text(
            'Êtes-vous sûr de vouloir vous déconnecter?',
            style: context.body1.copyWith(
              color: AppThemeSystem.getSecondaryTextColor(context),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Get.back(),
              style: TextButton.styleFrom(
                minimumSize: Size(0, context.buttonHeight * 0.8),
                padding: EdgeInsets.symmetric(
                  horizontal: context.horizontalPadding,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: context.borderRadius(BorderRadiusType.small),
                ),
              ),
              child: Text(
                'cancel'.tr(),
                style: context.button.copyWith(
                  color: AppThemeSystem.getPrimaryTextColor(context),
                ),
              ),
            ),
            SizedBox(width: context.elementSpacing),
            TextButton(
              onPressed: () async {
                Get.back();

                final success = await Get.find<AuthService>().logout();

                if (!success) {
                  Get.snackbar(
                    'error'.tr(),
                    'Un problème est survenu lors de la déconnexion',
                    backgroundColor: AppThemeSystem.errorColor,
                    colorText: AppThemeSystem.whiteColor,
                    snackPosition: SnackPosition.BOTTOM,
                  );
                }
              },
              style: TextButton.styleFrom(
                minimumSize: Size(0, context.buttonHeight * 0.8),
                padding: EdgeInsets.symmetric(
                  horizontal: context.horizontalPadding,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: context.borderRadius(BorderRadiusType.small),
                ),
                backgroundColor:
                    AppThemeSystem.errorColor.withValues(alpha: 0.1),
              ),
              child: Text(
                'logout'.tr(),
                style: context.button.copyWith(
                  color: AppThemeSystem.errorColor,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void navigateToSupport() {
    Get.toNamed('/support');
  }

  void navigateToProfile() {
    Get.toNamed(Routes.PROFILESETTING);
  }

  void navigateToLocalisationSettings() {
    Get.toNamed(Routes.LOCALISATIONSETTINGS);
  }

  void navigateToPrivacy() {
    Get.toNamed('/privacy');
  }

  void navigateToPaymentMethods() {
    Get.toNamed(Routes.PAYMENTMODESETTINGS);
  }

  void navigateToTransactionHistory() {
    Get.toNamed(Routes.HISTORYTRANSACTIONSETTINGS);
  }

  void navigateToPackages() {
    Get.toNamed(Routes.PRICELIST);
  }

  void navigateToChangePassword() {
    Get.toNamed(Routes.CHANGEPASSWORD);
  }

  void navigateDeviceConnected() {
    Get.toNamed(Routes.DEVICESCONNECTED);
  }

  void navigateToHelp() {
    Get.toNamed(Routes.HELPSUPPORT);
  }

  void navigateToTerms() {
    Get.toNamed('/terms');
  }

  // Méthodes pour la suppression de compte
  void showDeleteAccountDialog() {
    Get.dialog(
      DeleteAccountWidget(
        onReasonSelected: _showDeleteConfirmation,
      ),
      barrierDismissible: false,
    );
  }

  void _showDeleteConfirmation(String reason) {
    selectedDeleteReason = reason;
    Get.dialog(
      Obx(() => DeleteConfirmationWidget(
            reason: reason,
            onConfirmDelete: deleteAccount,
            isDeleting: isDeletingAccount.value,
          )),
      barrierDismissible: false,
    );
  }

  Future<void> deleteAccount() async {
    if (selectedDeleteReason.isEmpty) {
      Get.snackbar(
        'Erreur',
        'Une raison doit être sélectionnée',
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
      return;
    }

    isDeletingAccount.value = true;

    try {
      final token = storageService.getAuthToken();
      final currentUser = storageService.getCurrentUser();

      if (token == null || currentUser?.id == null) {
        throw Exception('Authentification invalide');
      }

      final url = Uri.parse(
          '${ApiConstants.baseUrl}/auth/delete-account/${currentUser!.id}/');

      final response = await http.delete(
        url,
        headers: {
          "Authorization": "Bearer $token",
          "Content-Type": "application/json",
        },
        body: jsonEncode({
          "reason": selectedDeleteReason,
          "timestamp": DateTime.now().toIso8601String(),
        }),
      );

      if (response.statusCode == 200 || response.statusCode == 204) {
        // Succès de la suppression
        Get.back(); // Fermer le dialogue

        Get.snackbar(
          'Compte supprimé',
          'Votre compte a été supprimé avec succès. Nous sommes désolés de vous voir partir.',
          backgroundColor: Colors.green,
          colorText: Colors.white,
          duration: const Duration(seconds: 3),
          snackPosition: SnackPosition.TOP,
        );

        // Déconnexion et redirection vers la page de connexion
        await Future.delayed(const Duration(seconds: 2));
        await Get.find<AuthService>().logout();
      } else {
        final error = jsonDecode(response.body);
        throw Exception(
            error['message'] ?? 'Erreur lors de la suppression du compte');
      }
    } catch (e) {
      Get.snackbar(
        'Erreur',
        'Impossible de supprimer le compte: ${e.toString()}',
        backgroundColor: Colors.red,
        colorText: Colors.white,
        snackPosition: SnackPosition.TOP,
        duration: const Duration(seconds: 4),
      );
    } finally {
      isDeletingAccount.value = false;
    }
  }
}
