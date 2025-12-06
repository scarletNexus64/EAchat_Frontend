import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart' hide Trans;
import 'package:eachat/app/data/models/ngoma_package.dart';
import 'package:eachat/app/data/services/payment_polling_service.dart';
import 'package:eachat/app/modules/souscribtion/controllers/souscribtion_controller.dart';
import 'package:eachat/app/modules/souscribtion/views/payment_loading_ultra_modern.dart';
import 'package:eachat/app/routes/app_pages.dart';
import 'package:eachat/app/utils/theme/app_theme_system.dart';

class SouscribtionView extends GetView<SouscribtionController> {
  const SouscribtionView({super.key});

  @override
  Widget build(BuildContext context) {
    // Extract the selected package from the arguments
    final Package package = Get.arguments as Package;

    // Initialize the controller with the selected package
    controller.selectPackage(package);

    return WillPopScope(
      // Intercepter le bouton retour
      onWillPop: () async {
        return await _handleBackButton();
      },
      child: Scaffold(
        backgroundColor: context.backgroundColor,
        appBar: AppBar(
          backgroundColor: context.backgroundColor,
          elevation: 0,
          leading: Obx(() {
            final pollingStatus =
                controller.paymentPollingService.paymentStatus.value;
            final isPaymentInProgress = controller.isLoading.value ||
                pollingStatus == PaymentStatus.pending;

            // Désactiver le bouton retour si le paiement est en cours
            if (isPaymentInProgress) {
              return IconButton(
                icon: Icon(Icons.lock_outline,
                    color: context.primaryTextColor.withValues(alpha: 0.5)),
                onPressed: () {
                  // Afficher un message d'avertissement
                  _showPaymentInProgressDialog(context);
                },
              );
            } else {
              return IconButton(
                icon: Icon(Icons.arrow_back, color: context.primaryTextColor),
                onPressed: () => Get.back(),
              );
            }
          }),
          title: Text(
            "subscription_page.title".tr(),
            style: context.h5.copyWith(
              color: context.primaryTextColor,
              fontWeight: FontWeight.bold,
            ),
          ),
          centerTitle: true,
        ),
        body: Obx(() {
          // Si upload CNI en cours
          if (controller.isUploadingCNI.value) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(color: AppThemeSystem.primaryColor),
                  SizedBox(height: context.elementSpacing),
                  Text(
                    "subscription_page.uploading_identity_docs".tr(),
                    style: context.body1.copyWith(
                      color: context.primaryTextColor,
                    ),
                  ),
                ],
              ),
            );
          }

          // Vérifier le statut du polling service
          final pollingStatus =
              controller.paymentPollingService.paymentStatus.value;

          // Si le paiement est en cours (loading ou pending)
          if (controller.isLoading.value) {
            return _buildBlockedPaymentLoadingView(context);
          }

          // Si le paiement a réussi
          if (pollingStatus == PaymentStatus.success) {
            return _buildPaymentSuccessView(context);
          }

          // Si le paiement a échoué, été annulé ou timeout
          if (pollingStatus == PaymentStatus.error ||
              pollingStatus == PaymentStatus.cancelled ||
              pollingStatus == PaymentStatus.timeout ||
              pollingStatus == PaymentStatus.networkError) {
            return _buildPaymentFailureView(context);
          }

          // État initial : afficher le formulaire approprié
          if (controller.isCertificationPackage.value) {
            // Pour les packages de certification
            return controller.currentStep.value == 0
                ? _buildCNIUploadView(context)
                : _buildPaymentFormView(context);
          } else {
            // Pour les packages de stockage
            return _buildPaymentFormView(context);
          }
        }),
      ),
    );
  }

  Widget _buildBlockedPaymentLoadingView(BuildContext context) {
    return Stack(
      children: [
        // Contenu principal
        PaymentLoadingView(),
      ],
    );
  }

  Future<bool> _handleBackButton() async {
    final pollingStatus = controller.paymentPollingService.paymentStatus.value;
    final isPaymentInProgress =
        controller.isLoading.value || pollingStatus == PaymentStatus.pending;

    if (isPaymentInProgress) {
      _showPaymentInProgressDialog(Get.context!);
      return false; // Empêcher la navigation
    }

    return true; // Autoriser la navigation
  }

  void _showPaymentInProgressDialog(BuildContext context) {
    HapticFeedback.mediumImpact();

    Get.dialog(
      AlertDialog(
        backgroundColor: context.backgroundColor,
        shape: RoundedRectangleBorder(
          borderRadius: context.borderRadius(BorderRadiusType.large),
          side: BorderSide(
            color: AppThemeSystem.primaryColor.withValues(alpha: 0.3),
            width: 1,
          ),
        ),
        title: Row(
          children: [
            Icon(
              Icons.warning_amber_rounded,
              color: Colors.amber,
              size: 28,
            ),
            SizedBox(width: context.elementSpacing),
            Text(
              "subscription_page.payment_in_progress".tr(),
              style: context.h4.copyWith(
                color: context.primaryTextColor,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "subscription_page.payment_being_processed".tr(),
              style: TextStyle(
                color: context.primaryTextColor,
                fontSize: 14,
                height: 1.5,
              ),
            ),
            SizedBox(height: 12),
            Container(
              padding: EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppThemeSystem.primaryColor.withValues(alpha: 0.1),
                borderRadius: context.borderRadius(BorderRadiusType.medium),
                border: Border.all(
                  color: AppThemeSystem.primaryColor.withValues(alpha: 0.3),
                  width: 1,
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.phone_android,
                    color: AppThemeSystem.primaryColor,
                    size: 20,
                  ),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      "subscription_page.validate_payment_on_phone".tr(),
                      style: TextStyle(
                        color: context.primaryTextColor.withValues(alpha: 0.8),
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: 16),
            Text(
              "subscription_page.what_to_do".tr(),
              style: TextStyle(
                color: context.primaryTextColor,
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
        actions: [
          // Bouton Continuer
          TextButton(
            onPressed: () => Get.back(),
            child: Text(
              "subscription_page.continue_waiting".tr(),
              style: TextStyle(
                color: context.primaryTextColor,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          // Bouton Annuler (avec confirmation)
          TextButton(
            onPressed: () {
              Get.back();
              _showCancelConfirmationDialog(context);
            },
            child: Text(
              "subscription_page.cancel_payment".tr(),
              style: TextStyle(
                color: Colors.red.withValues(alpha: 0.8),
              ),
            ),
          ),
        ],
      ),
      barrierDismissible: false, // Empêcher de fermer en cliquant à l'extérieur
    );
  }

  void _showCancelConfirmationDialog(BuildContext context) {
    Get.dialog(
      AlertDialog(
        backgroundColor: context.backgroundColor,
        shape: RoundedRectangleBorder(
          borderRadius: context.borderRadius(BorderRadiusType.large),
          side: BorderSide(
            color: Colors.red.withValues(alpha: 0.3),
            width: 1,
          ),
        ),
        title: Text(
          "subscription_page.confirm_cancellation".tr(),
          style: TextStyle(
            color: context.primaryTextColor,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: Text(
          "subscription_page.confirm_cancel_payment_message".tr(),
          style: TextStyle(
            color: context.primaryTextColor,
            fontSize: 14,
            height: 1.5,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: Text(
              "subscription_page.no_continue".tr(),
              style: TextStyle(
                color: context.secondaryTextColor,
              ),
            ),
          ),
          TextButton(
            onPressed: () {
              Get.back(); // Fermer le dialogue
              controller.cancelPayment(); // Annuler le paiement

              // Attendre un peu puis permettre de quitter
              Future.delayed(Duration(milliseconds: 500), () {
                if (Get.isDialogOpen != true) {
                  Get.back(); // Retour à la page précédente
                }
              });
            },
            child: Text(
              "subscription_page.yes_cancel".tr(),
              style: TextStyle(
                color: Colors.red,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentFailureView(BuildContext context) {
    final pollingService = controller.paymentPollingService;
    final status = pollingService.paymentStatus.value;

    // Déterminer l'icône et la couleur selon le type d'échec
    IconData icon;
    Color color;
    String title;

    switch (status) {
      case PaymentStatus.cancelled:
        icon = Icons.cancel_outlined;
        color = Colors.orange;
        title = "subscription_page.payment_cancelled".tr();
        break;
      case PaymentStatus.timeout:
        icon = Icons.timer_off;
        color = Colors.amber;
        title = "subscription_page.timeout".tr();
        break;
      case PaymentStatus.networkError:
        icon = Icons.wifi_off;
        color = Colors.red;
        title = "subscription_page.network_error".tr();
        break;
      default:
        icon = Icons.error_outline;
        color = Colors.red;
        title = "subscription_page.payment_failed".tr();
    }

    return Center(
      child: Padding(
        padding: EdgeInsets.all(context.horizontalPadding),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Icône d'échec
            Container(
              padding: EdgeInsets.all(context.horizontalPadding),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                color: color,
                size: 80,
              ),
            ),

            SizedBox(height: 24),

            // Titre
            Text(
              title,
              style: TextStyle(
                color: context.primaryTextColor,
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),

            SizedBox(height: 16),

            // Message détaillé
            Container(
              padding: EdgeInsets.all(16),
              margin: EdgeInsets.symmetric(horizontal: 20),
              decoration: BoxDecoration(
                color: context.backgroundColor.withValues(alpha: 0.5),
                borderRadius: context.borderRadius(BorderRadiusType.medium),
                border: Border.all(
                  color: color.withValues(alpha: 0.3),
                  width: 1,
                ),
              ),
              child: Text(
                pollingService.statusMessage.value,
                style: TextStyle(
                  color: context.primaryTextColor.withValues(alpha: 0.8),
                  fontSize: 14,
                  height: 1.5,
                ),
                textAlign: TextAlign.center,
              ),
            ),

            SizedBox(height: 32),

            // Informations sur le package tenté
            Obx(() {
              final package = controller.selectedPackage.value;
              if (package != null) {
                return Container(
                  padding: EdgeInsets.symmetric(horizontal: 40),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.shopping_bag_outlined,
                        color: context.secondaryTextColor,
                        size: 20,
                      ),
                      SizedBox(width: 8),
                      Text(
                        package.name,
                        style: TextStyle(
                          color: context.secondaryTextColor,
                          fontSize: 14,
                        ),
                      ),
                      SizedBox(width: 16),
                      Text(
                        '${package.price ?? 0} FCFA',
                        style: TextStyle(
                          color: AppThemeSystem.primaryColor.withValues(alpha: 0.7),
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                );
              }
              return SizedBox.shrink();
            }),

            SizedBox(height: 40),

            // Boutons d'action
            Column(
              children: [
                // Bouton réessayer
                ElevatedButton.icon(
                  onPressed: () {
                    // Réinitialiser et réessayer
                    controller.resetPaymentFlow();
                    controller.selectPackage(Get.arguments as Package);
                  },
                  icon: Icon(Icons.refresh, color: Colors.white),
                  label: Text(
                    "subscription_page.retry".tr(),
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppThemeSystem.primaryColor,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 32,
                      vertical: 16,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius:
                          context.borderRadius(BorderRadiusType.medium),
                    ),
                  ),
                ),

                SizedBox(height: 12),

                // Bouton retour
                TextButton(
                  onPressed: () => Get.back(),
                  child: Text(
                    "subscription_page.choose_another_plan".tr(),
                    style: TextStyle(
                      fontSize: 14,
                      color: context.secondaryTextColor,
                    ),
                  ),
                ),

                // Si timeout, proposer de vérifier manuellement
                if (status == PaymentStatus.timeout) ...[
                  SizedBox(height: 8),
                  TextButton.icon(
                    onPressed: () => controller.checkPaymentStatusManually(),
                    icon: Icon(
                      Icons.search,
                      size: 16,
                      color: AppThemeSystem.primaryColor.withValues(alpha: 0.7),
                    ),
                    label: Text(
                      "subscription_page.check_status".tr(),
                      style: TextStyle(
                        fontSize: 14,
                        color: AppThemeSystem.primaryColor.withValues(alpha: 0.7),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  // View for uploading CNI documents (for certification packages)
  Widget _buildCNIUploadView(BuildContext context) {
    return SingleChildScrollView(
      padding: EdgeInsets.all(context.horizontalPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Package information card
          _buildPackageInfoCard(context),

          SizedBox(height: 24),

          // CNI upload section
          Container(
            padding: EdgeInsets.all(context.horizontalPadding),
            decoration: BoxDecoration(
              color: context.surfaceColor,
              borderRadius: context.borderRadius(BorderRadiusType.medium),
              border: Border.all(
                color: AppThemeSystem.primaryColor.withValues(alpha: 0.3),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "subscription_page.identity_certification".tr(),
                  style: TextStyle(
                    color: context.primaryTextColor,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  "subscription_page.identity_certification_description".tr(),
                  style: TextStyle(
                    color: context.secondaryTextColor,
                    fontSize: 14,
                  ),
                ),
                SizedBox(height: 24),

                // CNI Recto upload
                Text(
                  "subscription_page.cni_front".tr(),
                  style: TextStyle(
                    color: context.primaryTextColor,
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                SizedBox(height: 8),
                InkWell(
                  onTap: () => controller.pickCNIImage(true),
                  child: Container(
                    height: 150,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: context.surfaceColor,
                      borderRadius:
                          context.borderRadius(BorderRadiusType.medium),
                      border: Border.all(
                        color:
                            AppThemeSystem.primaryColor.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Obx(() {
                      if (controller.cniRectoFile.value != null) {
                        return ClipRRect(
                          borderRadius:
                              context.borderRadius(BorderRadiusType.medium),
                          child: Image.file(
                            controller.cniRectoFile.value!,
                            fit: BoxFit.cover,
                          ),
                        );
                      }

                      return Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.add_photo_alternate,
                            color: AppThemeSystem.primaryColor,
                            size: 40,
                          ),
                          SizedBox(height: 8),
                          Text(
                            "subscription_page.click_to_add".tr(),
                            style: TextStyle(
                              color: context.secondaryTextColor,
                              fontSize: 14,
                            ),
                          ),
                        ],
                      );
                    }),
                  ),
                ),
                SizedBox(height: 16),

                // CNI Verso upload
                Text(
                  "subscription_page.cni_back".tr(),
                  style: TextStyle(
                    color: context.primaryTextColor,
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                SizedBox(height: 8),
                InkWell(
                  onTap: () => controller.pickCNIImage(false),
                  child: Container(
                    height: 150,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: context.surfaceColor,
                      borderRadius:
                          context.borderRadius(BorderRadiusType.medium),
                      border: Border.all(
                        color:
                            AppThemeSystem.primaryColor.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Obx(() {
                      if (controller.cniVersoFile.value != null) {
                        return ClipRRect(
                          borderRadius:
                              context.borderRadius(BorderRadiusType.medium),
                          child: Image.file(
                            controller.cniVersoFile.value!,
                            fit: BoxFit.cover,
                          ),
                        );
                      }

                      return Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.add_photo_alternate,
                            color: AppThemeSystem.primaryColor,
                            size: 40,
                          ),
                          SizedBox(height: 8),
                          Text(
                            "subscription_page.click_to_add".tr(),
                            style: TextStyle(
                              color: context.secondaryTextColor,
                              fontSize: 14,
                            ),
                          ),
                        ],
                      );
                    }),
                  ),
                ),
              ],
            ),
          ),

          SizedBox(height: 24),

          // Continue button
          ElevatedButton(
            onPressed: () => controller.proceedToPayment(),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppThemeSystem.primaryColor,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: context.borderRadius(BorderRadiusType.medium),
              ),
            ),
            child: Text(
              "subscription_page.continue".tr(),
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ),

          SizedBox(height: 12),

          TextButton(
            onPressed: () => Get.back(),
            child: Text(
              "subscription_page.cancel".tr(),
              style: TextStyle(
                color: context.secondaryTextColor,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // View for payment form (for both package types)
  Widget _buildPaymentFormView(BuildContext context) {
    return SingleChildScrollView(
      padding: EdgeInsets.all(context.horizontalPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Package information card
          _buildPackageInfoCard(context),

          SizedBox(height: 24),

          // Payment form
          Container(
            padding: EdgeInsets.all(context.horizontalPadding),
            decoration: BoxDecoration(
              color: context.surfaceColor,
              borderRadius: context.borderRadius(BorderRadiusType.medium),
              border: Border.all(
                color: AppThemeSystem.primaryColor.withValues(alpha: 0.3),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "subscription_page.payment_information".tr(),
                  style: TextStyle(
                    color: context.primaryTextColor,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  "subscription_page.payment_information_description".tr(),
                  style: TextStyle(
                    color: context.secondaryTextColor,
                    fontSize: 14,
                  ),
                ),
                SizedBox(height: 24),

                // External ID (User name) - read only
                Text(
                  "subscription_page.name".tr(),
                  style: TextStyle(
                    color: context.primaryTextColor,
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                SizedBox(height: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    color: context.surfaceColor,
                    borderRadius: context.borderRadius(BorderRadiusType.medium),
                    border: Border.all(
                      color: AppThemeSystem.primaryColor.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Obx(() {
                    final user = controller.currentUser.value;
                    final externalId = user != null
                        ? '${user.firstname} ${user.lastname}'
                        : "subscription_page.loading".tr();

                    return Text(
                      externalId,
                      style: TextStyle(
                        color: context.primaryTextColor,
                        fontSize: 16,
                      ),
                    );
                  }),
                ),
                SizedBox(height: 16),

                // Amount - read only
                Text(
                  "subscription_page.amount_to_pay".tr(),
                  style: TextStyle(
                    color: context.primaryTextColor,
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                SizedBox(height: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    color: context.surfaceColor,
                    borderRadius: context.borderRadius(BorderRadiusType.medium),
                    border: Border.all(
                      color: AppThemeSystem.primaryColor.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Obx(() {
                    final package = controller.selectedPackage.value;
                    final amount = package != null
                        ? '${package.price} FCFA'
                        : "subscription_page.loading".tr();

                    return Text(
                      amount,
                      style: TextStyle(
                        color: AppThemeSystem.primaryColor,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    );
                  }),
                ),
                SizedBox(height: 16),

                // Mobile number input
                Text(
                  "subscription_page.mobile_phone_number".tr(),
                  style: TextStyle(
                    color: context.primaryTextColor,
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                SizedBox(height: 8),
                TextFormField(
                  controller: controller.phoneNumberController,
                  keyboardType: TextInputType.phone,
                  style: TextStyle(color: context.primaryTextColor),
                  decoration: InputDecoration(
                    hintText: '65889...',
                    hintStyle: TextStyle(
                        color: context.secondaryTextColor),
                    prefixIcon:
                        Icon(Icons.phone, color: AppThemeSystem.primaryColor),
                    border: OutlineInputBorder(
                      borderRadius:
                          context.borderRadius(BorderRadiusType.medium),
                      borderSide: BorderSide(
                        color:
                            AppThemeSystem.primaryColor.withValues(alpha: 0.3),
                      ),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius:
                          context.borderRadius(BorderRadiusType.medium),
                      borderSide: BorderSide(
                        color:
                            AppThemeSystem.primaryColor.withValues(alpha: 0.3),
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius:
                          context.borderRadius(BorderRadiusType.medium),
                      borderSide: BorderSide(
                        color: AppThemeSystem.primaryColor,
                      ),
                    ),
                    filled: true,
                    fillColor: context.surfaceColor,
                  ),
                ),
                SizedBox(height: 16),

                // Affichage du produit sélectionné pour le boost (optionnel)
                if (controller.isBoost.value &&
                    controller.productName.value.isNotEmpty) ...[
                  Container(
                    padding: EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: context.surfaceColor.withValues(alpha: 0.5),
                      borderRadius:
                          context.borderRadius(BorderRadiusType.medium),
                      border: Border.all(
                        color: Colors.purple.withValues(alpha: 0.3),
                        width: 1,
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.rocket_launch,
                          color: Colors.purple,
                          size: 20,
                        ),
                        SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                "subscription_page.product_to_boost".tr(),
                                style: TextStyle(
                                  color: context.secondaryTextColor,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              SizedBox(height: 4),
                              Text(
                                controller.productName.value,
                                style: TextStyle(
                                  color: context.primaryTextColor,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: 16),
                ],

                // Label input
                // Label input - Masqué pour les certifications et le boost
                if (!controller.isCertificationPackage.value &&
                    !controller.isBoost.value) ...[
                  Text(
                    "subscription_page.name_your_storage".tr(),
                    style: TextStyle(
                      color: context.primaryTextColor,
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  SizedBox(height: 8),
                  TextFormField(
                    controller: controller.labelController,
                    style: TextStyle(color: context.primaryTextColor),
                    decoration: InputDecoration(
                      hintText: "subscription_page.storage_name_example".tr(),
                      hintStyle: TextStyle(
                          color: context.secondaryTextColor),
                      prefixIcon:
                          Icon(Icons.label, color: AppThemeSystem.primaryColor),
                      border: OutlineInputBorder(
                        borderRadius:
                            context.borderRadius(BorderRadiusType.medium),
                        borderSide: BorderSide(
                          color: AppThemeSystem.primaryColor.withValues(alpha: 0.3),
                        ),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius:
                            context.borderRadius(BorderRadiusType.medium),
                        borderSide: BorderSide(
                          color: AppThemeSystem.primaryColor.withValues(alpha: 0.3),
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius:
                            context.borderRadius(BorderRadiusType.medium),
                        borderSide: BorderSide(
                          color: AppThemeSystem.primaryColor,
                        ),
                      ),
                      filled: true,
                      fillColor: context.surfaceColor,
                    ),
                  ),
                ],
              ],
            ),
          ),

          SizedBox(height: 24),

          // Payment notice
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.amber.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: Colors.amber,
                width: 1,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.info_outline,
                  color: Colors.amber,
                ),
                SizedBox(width: 12),
                Expanded(
                  child: Text(
                    "subscription_page.payment_gateway_notice".tr(),
                    style: TextStyle(
                      color: context.primaryTextColor,
                      fontSize: 14,
                    ),
                  ),
                ),
              ],
            ),
          ),

          SizedBox(height: 24),

          // Pay button
          ElevatedButton(
            onPressed: () => controller.proceedToPayment(),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppThemeSystem.primaryColor,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: context.borderRadius(BorderRadiusType.medium),
              ),
            ),
            child: Text(
              "subscription_page.pay_now".tr(),
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ),
          SizedBox(height: 12),
          // Cancel button
          TextButton(
            onPressed: () => Get.back(),
            child: Text(
              "subscription_page.cancel".tr(),
              style: TextStyle(
                color: context.secondaryTextColor,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // View for successful payment
  Widget _buildPaymentSuccessView(BuildContext context) {
    return Center(
      child: Padding(
        padding: EdgeInsets.all(context.horizontalPadding),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: EdgeInsets.all(context.horizontalPadding),
              decoration: BoxDecoration(
                color: Colors.green.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.check_circle,
                color: Colors.green,
                size: 80,
              ),
            ),
            SizedBox(height: 24),
            Text(
              "subscription_page.payment_successful".tr(),
              style: TextStyle(
                color: context.primaryTextColor,
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: 12),
            Text(
              "subscription_page.payment_processed_successfully".tr(),
              textAlign: TextAlign.center,
              style: TextStyle(
                color: context.secondaryTextColor,
                fontSize: 16,
              ),
            ),
            SizedBox(height: 24),
            Obx(() {
              return Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: context.surfaceColor,
                  borderRadius: context.borderRadius(BorderRadiusType.medium),
                  border: Border.all(
                    color: AppThemeSystem.primaryColor.withValues(alpha: 0.3),
                  ),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          "subscription_page.amount_to_pay".tr(),
                          style: TextStyle(
                            color: context.secondaryTextColor,
                            fontSize: 14,
                          ),
                        ),
                        Text(
                          '${controller.selectedPackage.value?.price ?? 0} FCFA',
                          style: TextStyle(
                            color: AppThemeSystem.primaryColor,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            }),
            SizedBox(height: 32),
            ElevatedButton(
              // onPressed: () => Get.offAllNamed('/main'),
              onPressed: () => Get.toNamed(Routes.MAIN),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppThemeSystem.primaryColor,
                padding: const EdgeInsets.symmetric(
                  horizontal: 32,
                  vertical: 16,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: context.borderRadius(BorderRadiusType.medium),
                ),
              ),
              child: Text(
                "subscription_page.back_to_home".tr(),
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Common widget to show package information
  Widget _buildPackageInfoCard(BuildContext context) {
    return Obx(() {
      final package = controller.selectedPackage.value;
      if (package == null) {
        return SizedBox.shrink();
      }

      // Determine package type
      String packageType = 'Storage';
      if (package.isCertifEco) packageType = 'Certification ECO';
      if (package.isCertifVip) packageType = 'Certification VIP';
      if (package.isCertifClassic) packageType = 'Certification CLASSIQUE';

      return Container(
        padding: EdgeInsets.all(context.horizontalPadding),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              AppThemeSystem.primaryColor.withValues(alpha: 0.2),
              AppThemeSystem.primaryColor.withValues(alpha: 0.1),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: context.borderRadius(BorderRadiusType.large),
          border: Border.all(
            color: AppThemeSystem.primaryColor.withValues(alpha: 0.3),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Layout responsive pour éviter que le nom se colle au montant
            LayoutBuilder(
              builder: (context, constraints) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          package.isStorage
                              ? Icons.storage
                              : Icons.verified_user,
                          color: AppThemeSystem.primaryColor,
                          size: 24,
                        ),
                        SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            package.name,
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: context.primaryTextColor,
                            ),
                            overflow: TextOverflow.ellipsis,
                            maxLines: 2,
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: AppThemeSystem.primaryColor,
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: [
                              BoxShadow(
                                color: AppThemeSystem.primaryColor
                                    .withValues(alpha: 0.3),
                                blurRadius: 8,
                                offset: Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Text(
                            '${package.price} FCFA',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                );
              },
            ),
            SizedBox(height: 16),
            Text(
              "subscription_page.type".tr() + packageType,
              style: TextStyle(
                color: context.secondaryTextColor,
                fontSize: 14,
              ),
            ),
            SizedBox(height: 4),
            Text(
              '${"subscription_page.duration".tr()}${package.nbrDay}${"subscription_page.days".tr()}',
              style: TextStyle(
                color: context.secondaryTextColor,
                fontSize: 14,
              ),
            ),
            if (package.isStorage) ...[
              SizedBox(height: 4),
              Text(
                '${"subscription_page.space".tr()}${package.storage}${"subscription_page.mb".tr()}',
                style: TextStyle(
                  color: AppThemeSystem.whiteColor.withValues(alpha: 0.7),
                  fontSize: 14,
                ),
              ),
            ],
          ],
        ),
      );
    });
  }
}
