// lib/app/modules/document_type_selection/views/document_type_selection_view.dart

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:eachat/app/utils/theme/app_theme_system.dart';
import 'package:eachat/app/routes/app_pages.dart';

class DocumentTypeSelectionView extends GetView {
  const DocumentTypeSelectionView({super.key});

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
        title: Text(
          'Sélection du document',
          style: AppThemeSystem.getTextStyle(
            context,
            FontSizeType.h6,
            color: AppThemeSystem.getPrimaryTextColor(context),
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(AppThemeSystem.getHorizontalPadding(context)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildHeader(context),
            SizedBox(height: AppThemeSystem.getSectionSpacing(context)),
            _buildDocumentOptions(context),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(AppThemeSystem.getVerticalPadding(context)),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppThemeSystem.primaryColor.withValues(alpha: 0.2),
            AppThemeSystem.primaryColor.withValues(alpha: 0.1),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(
            AppThemeSystem.getBorderRadius(context, BorderRadiusType.medium)),
        border: Border.all(
          color: AppThemeSystem.primaryColor.withValues(alpha: 0.3),
        ),
      ),
      child: Column(
        children: [
          Icon(
            Icons.verified_user,
            color: AppThemeSystem.primaryColor,
            size: AppThemeSystem.getDeviceType(context) == DeviceType.mobile
                ? 48
                : 56,
          ),
          SizedBox(height: AppThemeSystem.getElementSpacing(context)),
          Text(
            'Vérification d\'identité',
            style: AppThemeSystem.getTextStyle(
              context,
              FontSizeType.h4,
              fontWeight: FontWeight.bold,
              color: AppThemeSystem.getPrimaryTextColor(context),
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildDocumentOptions(BuildContext context) {
    return Column(
      children: [
        // Section titre
        Align(
          alignment: Alignment.centerLeft,
          child: Text(
            'Documents acceptés',
            style: AppThemeSystem.getTextStyle(
              context,
              FontSizeType.h5,
              color: AppThemeSystem.getPrimaryTextColor(context),
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        SizedBox(height: AppThemeSystem.getElementSpacing(context)),

        // Cards des documents
        _buildDocumentCard(
          context: context,
          icon: Icons.credit_card,
          title: 'Carte Nationale d\'Identité',
          subtitle: 'CNI recto et verso',
          description:
              'Document officiel avec photo, nom et numéro d\'identification',
          color: Colors.green,
          documentType: 'cni',
          requiresVerso: true,
        ),
        SizedBox(height: AppThemeSystem.getElementSpacing(context) / 1.5),
        _buildDocumentCard(
          context: context,
          icon: Icons.book,
          title: 'Passeport',
          subtitle: 'Page d\'identité uniquement',
          description:
              'Page principale avec photo et informations personnelles',
          color: Colors.blue,
          documentType: 'passport',
          requiresVerso: false,
        ),
        SizedBox(height: AppThemeSystem.getElementSpacing(context) / 1.5),
        _buildDocumentCard(
          context: context,
          icon: Icons.receipt_long,
          title: 'Récépissé',
          subtitle: 'Document recto uniquement',
          description:
              'Récépissé de demande de carte d\'identité ou autre document officiel',
          color: Colors.orange,
          documentType: 'receipt',
          requiresVerso: false,
        ),

        SizedBox(height: AppThemeSystem.getSectionSpacing(context)),

        // Section conseils
        _buildTipsSection(),
      ],
    );
  }

  Widget _buildTipsSection() {
    return Builder(
      builder: (context) => Container(
        padding: EdgeInsets.all(AppThemeSystem.getVerticalPadding(context)),
        decoration: BoxDecoration(
          color: AppThemeSystem.getSurfaceColor(context),
          borderRadius: BorderRadius.circular(
              AppThemeSystem.getBorderRadius(context, BorderRadiusType.small)),
          border: Border.all(
            color: AppThemeSystem.getBorderColor(context),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.tips_and_updates,
                  color: AppThemeSystem.primaryColor,
                  size:
                      AppThemeSystem.getDeviceType(context) == DeviceType.mobile
                          ? 18
                          : 20,
                ),
                SizedBox(width: AppThemeSystem.getElementSpacing(context) / 2),
                Text(
                  'Conseils',
                  style: AppThemeSystem.getTextStyle(
                    context,
                    FontSizeType.subtitle1,
                    color: AppThemeSystem.getPrimaryTextColor(context),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            SizedBox(height: AppThemeSystem.getElementSpacing(context) / 1.5),
            _buildTipItem('Évitez les reflets et les ombres'),
            _buildTipItem('Gardez votre appareil stable'),
            _buildTipItem('Le document doit être entièrement visible'),
          ],
        ),
      ),
    );
  }

  Widget _buildTipItem(String text) {
    return Builder(
      builder: (context) => Padding(
        padding: EdgeInsets.only(
            bottom: AppThemeSystem.getElementSpacing(context) / 3),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              Icons.circle,
              color: AppThemeSystem.primaryColor,
              size: 6,
            ),
            SizedBox(width: AppThemeSystem.getElementSpacing(context) / 2),
            Expanded(
              child: Text(
                text,
                style: AppThemeSystem.getTextStyle(
                  context,
                  FontSizeType.body2,
                  color: AppThemeSystem.getSecondaryTextColor(context),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDocumentCard({
    required BuildContext context,
    required IconData icon,
    required String title,
    required String subtitle,
    required String description,
    required Color color,
    required String documentType,
    required bool requiresVerso,
  }) {
    return InkWell(
      onTap: () async {
        print(
            '🔘 DocumentTypeSelection: User selected $documentType (requiresVerso: $requiresVerso)');
        // Navigation vers ImportcniView avec le type de document
        print('📍 DocumentTypeSelection: Navigating to ImportCNI...');

        try {
          final result = await Get.toNamed(
            Routes.IMPORTCNI,
            arguments: {
              'documentType': documentType,
              'requiresVerso': requiresVerso,
            },
          );
          // Si les documents ont été uploadés avec succès, aller à la photo
          print(
              '📄 DocumentTypeSelection received result from ImportCNI: $result');
          print('📄 DocumentTypeSelection result type: ${result.runtimeType}');

          if (result == true) {
            print(
                '✅ DocumentTypeSelection: Documents uploaded, going to photo step');
            await Get.toNamed(Routes.CERTIFICATION_PHOTO);
            print('📱 DocumentTypeSelection: Navigation to photo completed');
          } else {
            print(
                '❌ DocumentTypeSelection: Upload failed, result was: $result');
          }
        } catch (e) {
          print('💥 DocumentTypeSelection: Error during navigation: $e');
        }
      },
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: EdgeInsets.all(AppThemeSystem.getVerticalPadding(context)),
        decoration: BoxDecoration(
          color: AppThemeSystem.getSurfaceColor(context),
          borderRadius: BorderRadius.circular(
              AppThemeSystem.getBorderRadius(context, BorderRadiusType.small)),
          border: Border.all(
            color: AppThemeSystem.getBorderColor(context),
          ),
        ),
        child: Row(
          children: [
            // Icône du document
            Container(
              width: AppThemeSystem.getDeviceType(context) == DeviceType.mobile
                  ? 32
                  : 35,
              height: AppThemeSystem.getDeviceType(context) == DeviceType.mobile
                  ? 32
                  : 35,
              decoration: BoxDecoration(
                color: AppThemeSystem.getSurfaceColor(context)
                    .withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(
                    AppThemeSystem.getBorderRadius(
                        context, BorderRadiusType.small)),
              ),
              child: Icon(
                icon,
                color: AppThemeSystem.getPrimaryTextColor(context),
                size: AppThemeSystem.getDeviceType(context) == DeviceType.mobile
                    ? 28
                    : 32,
              ),
            ),
            SizedBox(width: AppThemeSystem.getElementSpacing(context)),
            // Informations du document
            Expanded(
              child: Text(
                title,
                style: AppThemeSystem.getTextStyle(
                  context,
                  FontSizeType.subtitle1,
                  color: AppThemeSystem.getPrimaryTextColor(context),
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            // Flèche
            Icon(
              Icons.arrow_forward_ios,
              color: AppThemeSystem.getSecondaryTextColor(context),
              size: AppThemeSystem.getDeviceType(context) == DeviceType.mobile
                  ? 14
                  : 15,
            ),
          ],
        ),
      ),
    );
  }
}
