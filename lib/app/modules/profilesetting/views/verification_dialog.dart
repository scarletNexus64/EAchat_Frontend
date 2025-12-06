// lib/app/modules/profilesetting/views/verification_dialog.dart

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart' hide Trans;
import 'package:easy_localization/easy_localization.dart';
import 'package:eachat/app/modules/profilesetting/controllers/profilesetting_controller.dart';
import 'package:eachat/app/utils/theme/app_theme_system.dart';

class VerificationDialog extends StatelessWidget {
  final String title;
  final String message;
  final String hintText;
  final int maxLength;
  final ProfilesettingController controller;
  final Function(String) verifyCallback;
  final VoidCallback resendCallback;

  const VerificationDialog({
    super.key,
    required this.title,
    required this.message,
    required this.hintText,
    required this.maxLength,
    required this.controller,
    required this.verifyCallback,
    required this.resendCallback,
  });

  @override
  Widget build(BuildContext context) {
    final TextEditingController textController = TextEditingController();

    // Fonction pour vérifier le code après saisie complète
    void verifyCode(String value) {
      if (value.length == maxLength) {
        // Fermer le clavier
        FocusScope.of(context).unfocus();

        // Appeler le callback de vérification
        verifyCallback(value);

        // Il n'est pas nécessaire de fermer la boîte de dialogue ici,
        // car le controller se chargera de la fermer si la vérification réussit
      }
    }

    return Dialog(
      backgroundColor: context.surfaceColor,
      shape: RoundedRectangleBorder(
        borderRadius: context.borderRadius(BorderRadiusType.large),
      ),
      child: Padding(
        padding: EdgeInsets.all(context.horizontalPadding),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              title,
              style: context.h5.copyWith(
                fontWeight: FontWeight.bold,
                color: AppThemeSystem.primaryColor,
              ),
            ),
            SizedBox(height: context.elementSpacing),
            Text(
              message,
              style: context.body2.copyWith(
                color: context.secondaryTextColor,
              ),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: context.sectionSpacing),
            // Champ pour entrer le code
            Obx(() => TextField(
                  controller: textController,
                  style: context.h6.copyWith(
                      color: context.primaryTextColor, letterSpacing: 10),
                  keyboardType: TextInputType.number,
                  textAlign: TextAlign.center,
                  maxLength: maxLength,
                  autofocus: true,
                  enabled: !controller.isLoading.value,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                  ],
                  decoration: InputDecoration(
                    hintText: hintText,
                    hintStyle: context.body2.copyWith(
                        color: context.secondaryTextColor, letterSpacing: 0),
                    filled: true,
                    fillColor: context.surfaceColor,
                    border: OutlineInputBorder(
                      borderRadius:
                          context.borderRadius(BorderRadiusType.medium),
                      borderSide: BorderSide(color: context.borderColor),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius:
                          context.borderRadius(BorderRadiusType.medium),
                      borderSide: BorderSide(color: context.borderColor),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius:
                          context.borderRadius(BorderRadiusType.medium),
                      borderSide:
                          BorderSide(color: AppThemeSystem.primaryColor),
                    ),
                    counterStyle: TextStyle(color: AppThemeSystem.primaryColor),
                  ),
                  onChanged: verifyCode,
                )),
            SizedBox(height: context.elementSpacing),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                TextButton.icon(
                  onPressed: controller.isLoading.value ? null : resendCallback,
                  icon: Icon(
                    Icons.refresh,
                    color: controller.isLoading.value
                        ? context.secondaryTextColor
                        : AppThemeSystem.primaryColor,
                    size: 16,
                  ),
                  label: Text(
                    'profile_settings.resend'.tr(),
                    style: context.button.copyWith(
                      color: controller.isLoading.value
                          ? context.secondaryTextColor
                          : AppThemeSystem.primaryColor,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            // Loading indicator
            Obx(() => controller.isLoading.value
                ? Padding(
                    padding: EdgeInsets.only(top: context.elementSpacing),
                    child: Center(
                      child: SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(
                          color: AppThemeSystem.primaryColor,
                          strokeWidth: 2,
                        ),
                      ),
                    ),
                  )
                : const SizedBox.shrink()),
          ],
        ),
      ),
    );
  }
}
