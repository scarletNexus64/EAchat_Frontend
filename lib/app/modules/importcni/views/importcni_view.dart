// lib/app/modules/importcni/views/importcni_view.dart

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:get/get.dart' hide Trans;
import 'package:easy_localization/easy_localization.dart';
import '../controllers/importcni_controller.dart';
import 'package:eachat/app/utils/theme/app_theme_system.dart';

class ImportcniView extends GetView<ImportcniController> {
  const ImportcniView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppThemeSystem.getBackgroundColor(context),
      appBar: AppBar(
        backgroundColor: AppThemeSystem.getSurfaceColor(context),
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back,
              color: AppThemeSystem.getPrimaryTextColor(context)),
          onPressed: () => Get.back(),
        ),
        title: Obx(() => Text(
              '${'verification'.tr()} ${controller.documentTitle}',
              style: AppThemeSystem.getTextStyle(
                context,
                FontSizeType.h6,
                fontWeight: FontWeight.bold,
                color: AppThemeSystem.getPrimaryTextColor(context),
              ),
            )),
        centerTitle: true,
      ),
      body: Obx(() => Stack(
            children: [
              SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildHeader(context),
                    const SizedBox(height: 24),
                    _buildInstructions(context),
                    const SizedBox(height: 24),
                    _buildUploadSection(context),
                    const SizedBox(height: 80), // Espace pour le bouton fixe
                  ],
                ),
              ),
              _buildSubmitButton(context),
            ],
          )),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppThemeSystem.primaryColor.withValues(alpha: 0.2),
            AppThemeSystem.primaryColor.withValues(alpha: 0.1),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppThemeSystem.primaryColor.withValues(alpha: 0.3),
        ),
      ),
      child: Column(
        children: [
          Icon(
            _getDocumentIcon(),
            color: AppThemeSystem.primaryColor,
            size: 48,
          ),
          const SizedBox(height: 16),
          Text(
            'document_verification.identity_verification'.tr(),
            style: AppThemeSystem.getTextStyle(
              context,
              FontSizeType.h5,
              fontWeight: FontWeight.bold,
              color: AppThemeSystem.getPrimaryTextColor(context),
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            '${'document_verification.finalize_certification'.tr()} ${controller.documentTitle}',
            style: AppThemeSystem.getTextStyle(
              context,
              FontSizeType.body1,
              color: AppThemeSystem.getSecondaryTextColor(context),
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  IconData _getDocumentIcon() {
    switch (controller.documentType.value) {
      case 'cni':
        return Icons.credit_card;
      case 'passport':
        return Icons.book;
      case 'receipt':
        return Icons.receipt_long;
      default:
        return Icons.document_scanner;
    }
  }

  Widget _buildInstructions(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(AppThemeSystem.getElementSpacing(context)),
      decoration: BoxDecoration(
        color: AppThemeSystem.getSurfaceColor(context),
        borderRadius: BorderRadius.circular(
            AppThemeSystem.getBorderRadius(context, BorderRadiusType.medium)),
        border: Border.all(
          color: AppThemeSystem.getBorderColor(context),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.info_outline, color: AppThemeSystem.primaryColor),
              const SizedBox(width: 8),
              Text(
                'instructions'.tr(),
                style: AppThemeSystem.getTextStyle(
                  context,
                  FontSizeType.subtitle1,
                  fontWeight: FontWeight.bold,
                  color: AppThemeSystem.getPrimaryTextColor(context),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ...controller.instructions.map((instruction) =>
              _buildInstructionItem(instruction, Icons.check_circle_outline)),
        ],
      ),
    );
  }

  Widget _buildInstructionItem(String text, IconData icon) {
    return Builder(
      builder: (context) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: AppThemeSystem.successColor, size: 20),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                text,
                style: AppThemeSystem.getTextStyle(
                  context,
                  FontSizeType.body2,
                  color: AppThemeSystem.getSecondaryTextColor(context),
                  height: 1.4,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildUploadSection(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'document_verification.documents_required'.tr(),
          style: AppThemeSystem.getTextStyle(
            context,
            FontSizeType.h6,
            fontWeight: FontWeight.bold,
            color: AppThemeSystem.getPrimaryTextColor(context),
          ),
        ),
        const SizedBox(height: 16),

        // Section Recto (toujours affichée)
        _buildDocumentUploadCard(
          context: context,
          title: controller.rectoLabel,
          isRecto: true,
          isRequired: true,
        ),

        // Section Verso (conditionnelle)
        if (controller.requiresVerso.value) ...[
          const SizedBox(height: 16),
          _buildDocumentUploadCard(
            context: context,
            title: controller.versoLabel,
            isRecto: false,
            isRequired: true,
          ),
        ],
      ],
    );
  }

  Widget _buildDocumentUploadCard({
    required BuildContext context,
    required String title,
    required bool isRecto,
    required bool isRequired,
  }) {
    final image =
        isRecto ? controller.rectoImage.value : controller.versoImage.value;

    return Container(
      decoration: BoxDecoration(
        color: AppThemeSystem.getSurfaceColor(context),
        borderRadius: BorderRadius.circular(
            AppThemeSystem.getBorderRadius(context, BorderRadiusType.medium)),
        border: Border.all(
          color: image != null
              ? AppThemeSystem.successColor.withValues(alpha: 0.5)
              : AppThemeSystem.getBorderColor(context),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Text(
                  title,
                  style: AppThemeSystem.getTextStyle(
                    context,
                    FontSizeType.subtitle1,
                    fontWeight: FontWeight.w600,
                    color: AppThemeSystem.getPrimaryTextColor(context),
                  ),
                ),
                if (isRequired)
                  Text(
                    ' *',
                    style: TextStyle(color: AppThemeSystem.errorColor),
                  ),
                const Spacer(),
                if (image != null)
                  Icon(
                    Icons.check_circle,
                    color: AppThemeSystem.successColor,
                    size: 24,
                  ),
              ],
            ),
          ),
          if (image != null)
            _buildImagePreview(image, isRecto)
          else
            _buildUploadButton(isRecto),
        ],
      ),
    );
  }

  Widget _buildImagePreview(File image, bool isRecto) {
    return Stack(
      children: [
        Container(
          height: 200,
          width: double.infinity,
          margin: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            image: DecorationImage(
              image: FileImage(image),
              fit: BoxFit.cover,
            ),
          ),
        ),
        Positioned(
          top: 8,
          right: 8,
          child: Container(
            decoration: BoxDecoration(
              color: Colors.black54,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: Icon(Icons.edit,
                      color: AppThemeSystem.whiteColor, size: 20),
                  onPressed: () => controller.showImageSourceOptions(isRecto),
                  constraints: const BoxConstraints(),
                  padding: const EdgeInsets.all(8),
                ),
                IconButton(
                  icon: Icon(Icons.delete,
                      color: AppThemeSystem.errorColor, size: 20),
                  onPressed: () => controller.removeImage(isRecto),
                  constraints: const BoxConstraints(),
                  padding: const EdgeInsets.all(8),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildUploadButton(bool isRecto) {
    return Builder(
      builder: (context) => InkWell(
        onTap: () => controller.showImageSourceOptions(isRecto),
        child: Container(
          height: 150,
          margin: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            border: Border.all(
              color: AppThemeSystem.primaryColor.withValues(alpha: 0.3),
              style: BorderStyle.solid,
              width: 2,
            ),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.cloud_upload_outlined,
                  size: 48,
                  color: AppThemeSystem.primaryColor,
                ),
                const SizedBox(height: 12),
                Text(
                  'document_verification.click_to_add'.tr(),
                  style: AppThemeSystem.getTextStyle(
                    context,
                    FontSizeType.subtitle1,
                    fontWeight: FontWeight.w500,
                    color: AppThemeSystem.primaryColor,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'document_verification.drag_drop_here'.tr(),
                  style: AppThemeSystem.getTextStyle(
                    context,
                    FontSizeType.body2,
                    color: AppThemeSystem.getSecondaryTextColor(context),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSubmitButton(BuildContext context) {
    return Positioned(
      bottom: 0,
      left: 0,
      right: 0,
      child: Container(
        padding: EdgeInsets.all(AppThemeSystem.getElementSpacing(context)),
        decoration: BoxDecoration(
          color: AppThemeSystem.getBackgroundColor(context),
          boxShadow: [
            BoxShadow(
              color: Theme.of(context).brightness == Brightness.dark
                  ? Colors.black.withValues(alpha: 0.3)
                  : Colors.grey.withValues(alpha: 0.2),
              blurRadius: 10,
              offset: const Offset(0, -5),
            ),
          ],
        ),
        child: ElevatedButton(
          onPressed: controller.isFormValid
              ? () => controller.submitDocuments()
              : null,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppThemeSystem.primaryColor,
            disabledBackgroundColor: AppThemeSystem.grey700,
            padding: const EdgeInsets.symmetric(vertical: 16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          child: controller.isLoading.value
              ? const SizedBox(
                  height: 20,
                  width: 20,
                  child: CircularProgressIndicator(
                    color: AppThemeSystem.whiteColor,
                    strokeWidth: 2,
                  ),
                )
              : Text(
                  'document_verification.submit_documents'.tr(),
                  style: AppThemeSystem.getTextStyle(
                    context,
                    FontSizeType.button,
                    fontWeight: FontWeight.bold,
                    color: AppThemeSystem.whiteColor,
                  ),
                ),
        ),
      ),
    );
  }
}
