// lib/app/views/payment/payment_detail_view.dart
// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:eachat/app/data/models/ngoma_payment_model.dart';
import 'package:eachat/app/data/services/pdf_service.dart';
import 'package:eachat/app/modules/historytransactionsettings/controllers/historytransactionsettings_controller.dart';
import 'package:eachat/app/utils/theme/app_theme_system.dart';

class PaymentDetailView extends GetView<HistorytransactionsettingsController> {
  // ignore: use_super_parameters
  const PaymentDetailView({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    // Récupérer le paiement depuis les arguments
    final PaymentModel payment = Get.arguments;
    final PdfService pdfService = Get.find<PdfService>();

    return Scaffold(
      backgroundColor: context.backgroundColor,
      appBar: AppBar(
        backgroundColor: context.backgroundColor,
        elevation: 0,
        title: Text(
          'Détail du paiement'.tr,
          style: context.h5.copyWith(
            color: context.primaryTextColor,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: context.primaryTextColor),
          onPressed: () => Get.back(),
        ),
        actions: [
          // Bouton pour rafraîchir le statut
          IconButton(
            icon: Icon(
              Icons.refresh,
              color: context.primaryTextColor,
              size: context.deviceType == DeviceType.mobile ? 24 : 28,
            ),
            onPressed: () => _refreshPaymentStatus(payment.reference),
          ),
          // Bouton pour exporter en PDF
          IconButton(
            icon: Icon(
              Icons.picture_as_pdf,
              color: context.primaryTextColor,
              size: context.deviceType == DeviceType.mobile ? 24 : 28,
            ),
            onPressed: () => _showPdfOptions(context, payment, pdfService),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(context.horizontalPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Carte principale avec informations essentielles
            _buildMainCard(payment, context),

            SizedBox(height: context.sectionSpacing),

            // Détails du paiement
            _buildPaymentDetails(payment, context),

            SizedBox(height: context.sectionSpacing),

            // Détails de l'utilisateur
            _buildUserDetails(payment, context),

            SizedBox(height: context.sectionSpacing),

            // Détails de la localisation si disponible
            if (payment.longitude != 0.0 && payment.latitude != 0.0)
              _buildLocationDetails(payment, context),
            SizedBox(height: context.elementSpacing),
          ],
        ),
      ),
    );
  }

  void _showPdfOptions(
      BuildContext context, PaymentModel payment, PdfService pdfService) {
    showModalBottomSheet(
      context: context,
      backgroundColor: context.surfaceColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(
              context.borderRadius(BorderRadiusType.large).topLeft.x),
        ),
      ),
      builder: (context) => Container(
        padding: EdgeInsets.all(context.horizontalPadding),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Options d\'export'.tr,
              style: context.h5.copyWith(
                color: context.primaryTextColor,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: context.elementSpacing),
            _buildPdfOption(
              context,
              icon: Icons.visibility,
              title: 'Ouvrir avec'.tr,
              subtitle: 'Ouvrir le reçu avec une application externe'.tr,
              onTap: () {
                Navigator.pop(context);
                pdfService.openPdfWithDefaultApp(payment);
              },
            ),
            Divider(color: context.borderColor),
            _buildPdfOption(
              context,
              icon: Icons.share,
              title: 'Partager'.tr,
              subtitle: 'Envoyer le reçu via d\'autres applications'.tr,
              onTap: () {
                Navigator.pop(context);
                pdfService.sharePaymentReceipt(payment);
              },
            ),
            Divider(color: context.borderColor),
            _buildPdfOption(
              context,
              icon: Icons.save_alt,
              title: 'Enregistrer'.tr,
              subtitle:
                  'Sauvegarder le reçu dans le dossier Téléchargements'.tr,
              onTap: () async {
                Navigator.pop(context);
                pdfService.saveToDownloads(payment);
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPdfOption(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return ListTile(
      leading: Icon(
        icon,
        color: AppThemeSystem.primaryColor,
        size: context.deviceType == DeviceType.mobile ? 24 : 28,
      ),
      title: Text(
        title,
        style: context.body1.copyWith(
          color: context.primaryTextColor,
          fontWeight: FontWeight.bold,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: context.body2.copyWith(
          color: context.secondaryTextColor,
        ),
      ),
      onTap: onTap,
    );
  }

  Widget _buildMainCard(PaymentModel payment, BuildContext context) {
    Color statusColor;
    IconData statusIcon;

    switch (payment.status) {
      case 'success':
        statusColor = AppThemeSystem.successColor;
        statusIcon = Icons.check_circle;
        break;
      case 'pending':
        statusColor = AppThemeSystem.warningColor;
        statusIcon = Icons.access_time;
        break;
      case 'error':
        statusColor = AppThemeSystem.errorColor;
        statusIcon = Icons.error;
        break;
      case 'cancelled':
        statusColor = AppThemeSystem.grey500;
        statusIcon = Icons.cancel;
        break;
      default:
        statusColor = AppThemeSystem.infoColor;
        statusIcon = Icons.info;
    }

    return Card(
      color: context.surfaceColor,
      shape: RoundedRectangleBorder(
        borderRadius: context.borderRadius(BorderRadiusType.large),
      ),
      elevation: context.elevation(ElevationType.low),
      child: Padding(
        padding: EdgeInsets.all(context.horizontalPadding),
        child: Column(
          children: [
            // Montant et statut
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Montant'.tr,
                      style: context.caption.copyWith(
                        color: context.secondaryTextColor,
                      ),
                    ),
                    SizedBox(height: context.elementSpacing / 3),
                    Text(
                      payment.formattedAmount,
                      style: context.h3.copyWith(
                        color: context.primaryTextColor,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: statusColor),
                  ),
                  child: Row(
                    children: [
                      Icon(statusIcon, size: 18, color: statusColor),
                      SizedBox(width: 6),
                      Text(
                        payment.statusTranslated,
                        style: context.body2.copyWith(
                          color: statusColor,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            Divider(
              color: context.borderColor,
              height: context.sectionSpacing,
            ),

            // Forfait et date
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Forfait'.tr,
                        style: context.caption.copyWith(
                          color: context.secondaryTextColor,
                        ),
                      ),
                      SizedBox(height: context.elementSpacing / 3),
                      Text(
                        payment.packageName,
                        style: context.body1.copyWith(
                          color: context.primaryTextColor,
                          fontWeight: FontWeight.bold,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Date'.tr,
                        style: context.caption.copyWith(
                          color: context.secondaryTextColor,
                        ),
                      ),
                      SizedBox(height: context.elementSpacing / 3),
                      Text(
                        payment.formattedDate,
                        style: context.body1.copyWith(
                          color: context.primaryTextColor,
                          fontWeight: FontWeight.bold,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPaymentDetails(PaymentModel payment, BuildContext context) {
    return Card(
      color: context.surfaceColor,
      shape: RoundedRectangleBorder(
        borderRadius: context.borderRadius(BorderRadiusType.large),
      ),
      elevation: context.elevation(ElevationType.low),
      child: Padding(
        padding: EdgeInsets.all(context.horizontalPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Détails du paiement'.tr,
              style: context.h5.copyWith(
                color: context.primaryTextColor,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: context.elementSpacing),

            // Référence
            _buildDetailRow(
              context,
              'Référence'.tr,
              payment.reference,
              copyable: true,
            ),

            SizedBox(height: context.elementSpacing),

            // ID externe
            _buildDetailRow(
              context,
              'ID externe'.tr,
              payment.externalId,
              copyable: true,
            ),

            SizedBox(height: context.elementSpacing),

            // Numéro mobile
            _buildDetailRow(
              context,
              'Numéro mobile'.tr,
              payment.mobileNumber,
            ),

            SizedBox(height: context.elementSpacing),

            // Description
            _buildDetailRow(
              context,
              'Description'.tr,
              payment.description,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildUserDetails(PaymentModel payment, BuildContext context) {
    return Card(
      color: context.surfaceColor,
      shape: RoundedRectangleBorder(
        borderRadius: context.borderRadius(BorderRadiusType.large),
      ),
      elevation: context.elevation(ElevationType.low),
      child: Padding(
        padding: EdgeInsets.all(context.horizontalPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Détails utilisateur'.tr,
              style: context.h5.copyWith(
                color: context.primaryTextColor,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: context.elementSpacing),

            SizedBox(height: context.elementSpacing),

            // Nom de l'utilisateur
            _buildDetailRow(
              context,
              'Nom'.tr,
              payment.userName,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLocationDetails(PaymentModel payment, BuildContext context) {
    return Card(
      color: context.surfaceColor,
      shape: RoundedRectangleBorder(
        borderRadius: context.borderRadius(BorderRadiusType.large),
      ),
      elevation: context.elevation(ElevationType.low),
      child: Padding(
        padding: EdgeInsets.all(context.horizontalPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Localisation'.tr,
              style: context.h5.copyWith(
                color: context.primaryTextColor,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: context.elementSpacing),

            // Ville
            _buildDetailRow(
              context,
              'Ville'.tr,
              payment.city.isNotEmpty ? payment.city : 'Non spécifiée'.tr,
            ),

            SizedBox(height: context.elementSpacing),

            // Coordonnées
            _buildDetailRow(
              context,
              'Coordonnées'.tr,
              '${payment.latitude.toStringAsFixed(6)}, ${payment.longitude.toStringAsFixed(6)}',
              copyable: true,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(BuildContext context, String label, String value,
      {bool copyable = false}) {
    return Padding(
      padding: EdgeInsets.only(bottom: context.elementSpacing / 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: context.caption.copyWith(
              color: context.secondaryTextColor,
            ),
          ),
          SizedBox(height: context.elementSpacing / 3),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  value,
                  style: context.body1.copyWith(
                    color: context.primaryTextColor,
                  ),
                  overflow: TextOverflow.ellipsis,
                  maxLines: 2,
                ),
              ),
              if (copyable && value.isNotEmpty)
                IconButton(
                  padding: EdgeInsets.zero,
                  constraints: BoxConstraints(),
                  icon: Icon(
                    Icons.copy,
                    size: context.deviceType == DeviceType.mobile ? 16 : 18,
                    color: AppThemeSystem.primaryColor,
                  ),
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: value));
                    Get.snackbar(
                      'Copié'.tr,
                      'Valeur copiée dans le presse-papier'.tr,
                      snackPosition: SnackPosition.BOTTOM,
                      backgroundColor:
                          AppThemeSystem.successColor.withValues(alpha: 0.7),
                      colorText: AppThemeSystem.whiteColor,
                    );
                  },
                ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _refreshPaymentStatus(String reference) async {
    try {
      Get.dialog(
        Center(
          child: CircularProgressIndicator(
            valueColor:
                AlwaysStoppedAnimation<Color>(AppThemeSystem.primaryColor),
          ),
        ),
        barrierDismissible: false,
      );

      final result = await controller.checkPaymentStatus(reference);

      Get.back(); // Fermer le dialogue de chargement

      if (result.containsKey('error')) {
        Get.snackbar(
          'Erreur'.tr,
          result['error'],
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: AppThemeSystem.errorColor.withValues(alpha: 0.7),
          colorText: AppThemeSystem.whiteColor,
        );
        return;
      }

      final paymentStatus = result['payment_transaction']['status'];

      // Mise à jour de l'interface avec les nouvelles informations
      final payment = Get.arguments as PaymentModel;
      if (paymentStatus != payment.status) {
        // Cette technique n'est pas idéale pour un vrai modèle immuable
        // Dans un cas réel, il vaudrait mieux recréer une nouvelle instance et recharger la vue
        // Mais pour la simplicité, on va directement mettre à jour la valeur
        payment.status = paymentStatus;
        Get.forceAppUpdate();

        Get.snackbar(
          'Mise à jour'.tr,
          'Le statut du paiement a changé: ${payment.statusTranslated}'.tr,
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: AppThemeSystem.successColor.withValues(alpha: 0.7),
          colorText: AppThemeSystem.whiteColor,
        );
      } else {
        Get.snackbar(
          'Information'.tr,
          'Le statut du paiement est à jour'.tr,
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: AppThemeSystem.infoColor.withValues(alpha: 0.7),
          colorText: AppThemeSystem.whiteColor,
        );
      }
    } catch (e) {
      Get.back(); // Fermer le dialogue de chargement

      Get.snackbar(
        'Erreur'.tr,
        e.toString(),
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: AppThemeSystem.errorColor.withValues(alpha: 0.7),
        colorText: AppThemeSystem.whiteColor,
      );
    }
  }
}
