// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:get/get.dart' hide Trans;
import 'package:easy_localization/easy_localization.dart';
import 'package:eachat/app/data/models/ngoma_location.dart';
import 'package:eachat/app/data/models/ngoma_subcategory.dart' as sub;
import 'package:eachat/app/data/models/ngoma_subscription.dart';
import 'package:eachat/app/routes/app_pages.dart';
import 'package:eachat/app/utils/string_utils.dart';
import 'package:eachat/app/utils/translation_helper.dart';
import '../controllers/post_controller.dart';
import 'package:eachat/app/utils/theme/app_theme_system.dart';
import 'package:eachat/app/data/models/ngoma_category.dart' as cat;

class PostView extends GetView<PostController> {
  const PostView({super.key});

  @override
  Widget build(BuildContext context) {
    return PopScope(
      // 🆕 Remplace WillPopScope dans Flutter 3.12+
      // Pour les versions plus anciennes, utilisez WillPopScope
      canPop: false, // 🆕 Empêche le retour automatique
      onPopInvoked: (didPop) async {
        // 🆕 Cette méthode est appelée quand l'utilisateur essaie de revenir
        if (!didPop) {
          await _handleBackPress();
        }
      },
      child: Scaffold(
        backgroundColor: context.backgroundColor,
        appBar: AppBar(
          backgroundColor: context.backgroundColor,
          elevation: 0,
          title: Row(
            children: [
              Text(
                'post_view.post_article_title'.tr(),
                style: context.h4.copyWith(
                  color: context.primaryTextColor,
                  fontWeight: FontWeight.bold,
                ),
              ),
              // Indicateur de brouillon
              Obx(() {
                if (controller.draftLoaded.value) {
                  return Container(
                    margin: const EdgeInsets.only(left: 8),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: Colors.amber.withValues(alpha: 0.3),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.file_present,
                            color: Colors.amber, size: 16),
                        const SizedBox(width: 4),
                        Text(
                          'post_view.draft'.tr(),
                          style: const TextStyle(
                              color: Colors.amber, fontSize: 12),
                        ),
                      ],
                    ),
                  );
                }
                return const SizedBox.shrink();
              }),
            ],
          ),
          leading: IconButton(
            icon: Icon(Icons.arrow_back, color: context.primaryTextColor),
            onPressed: _handleBackPress, // 🆕 Utilise la même fonction
          ),
        ),
        body: Obx(() {
          // Capture les valeurs réactives d'abord
          final isLoading = controller.isLoading.value;

          // Puis utilise ces valeurs capturées dans la construction
          return Stack(
            children: [
              Container(
                padding: const EdgeInsets.all(16.0),
                child: Form(
                  key: controller.formKey,
                  child: SingleChildScrollView(
                    controller: controller.scrollController,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildImagesSection(),
                        const SizedBox(height: 24),
                        _buildDetailsSection(),
                        const SizedBox(height: 24),
                        _buildSubmitButton(),
                      ],
                    ),
                  ),
                ),
              ),
              if (isLoading) // Utiliser la variable locale au lieu d'accéder directement
                Container(
                  color: Colors.black54,
                  child: const Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CircularProgressIndicator(color: Colors.white),
                      ],
                    ),
                  ),
                ),
            ],
          );
        }),
      ),
    );
  }

// 🆕 AJOUTER ces méthodes dans post_view.dart

// 🆕 DIALOGUE RESPONSIVE pour quitter la page
  void _showResponsiveExitDialog() {
    final context = Get.context!;
    final screenSize = MediaQuery.of(context).size;
    final isTablet = screenSize.width > 600;
    final isLandscape = screenSize.width > screenSize.height;

    Get.dialog(
      Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        backgroundColor: Colors.transparent,
        child: Container(
          constraints: BoxConstraints(
            maxWidth: isTablet ? 400 : screenSize.width * 0.85,
            maxHeight: screenSize.height * 0.6,
          ),
          margin: EdgeInsets.symmetric(
            horizontal: isTablet ? 40 : 20,
            vertical: isLandscape ? 20 : 40,
          ),
          padding: EdgeInsets.all(isTablet ? 24 : 20),
          decoration: BoxDecoration(
            color: context.surfaceColor,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.3),
                blurRadius: 10,
                spreadRadius: 2,
              ),
            ],
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.save_outlined,
                  color: Colors.amber,
                  size: isTablet ? 56 : 48,
                ),
                SizedBox(height: isTablet ? 20 : 16),
                Text(
                  'post_view.exit_page_question'.tr(),
                  style: context.h5.copyWith(
                    color: context.primaryTextColor,
                    fontWeight: FontWeight.bold,
                  ),
                  textAlign: TextAlign.center,
                ),
                SizedBox(height: isTablet ? 16 : 12),
                Text(
                  'draft_saved_message'.tr(),
                  textAlign: TextAlign.center,
                  style: context.body1.copyWith(
                    color: context.secondaryTextColor,
                    height: 1.4,
                  ),
                ),
                SizedBox(height: isTablet ? 28 : 24),

                // 🆕 Boutons responsives
                if (isLandscape && !isTablet)
                  // Layout horizontal pour landscape mobile
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _buildExitDialogButton(
                        'continue_editing'.tr(),
                        false,
                        () => Get.back(),
                        isTablet: false,
                      ),
                      _buildExitDialogButton(
                        'come_back_later'.tr(),
                        true,
                        () {
                          Get.back();
                          Get.back();
                        },
                        isTablet: false,
                      ),
                    ],
                  )
                else
                  // Layout vertical pour portrait et tablette
                  Column(
                    children: [
                      _buildExitDialogButton(
                        'come_back_later'.tr(),
                        true,
                        () {
                          Get.back();
                          Get.back();
                        },
                        isTablet: isTablet,
                      ),
                      SizedBox(height: isTablet ? 12 : 10),
                      _buildExitDialogButton(
                        'continue_editing'.tr(),
                        false,
                        () => Get.back(),
                        isTablet: isTablet,
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ),
      barrierDismissible: true,
    );
  }

// 🆕 HELPER pour les boutons du dialogue d'exit
  Widget _buildExitDialogButton(
    String text,
    bool isPrimary,
    VoidCallback onPressed, {
    required bool isTablet,
  }) {
    final context = Get.context!;
    final buttonHeight = isTablet ? 52.0 : 48.0;

    if (isPrimary) {
      return SizedBox(
        width: double.infinity,
        height: buttonHeight,
        child: ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppThemeSystem.primaryColor,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            elevation: 2,
          ),
          onPressed: onPressed,
          child: Text(
            text,
            style: context.button.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      );
    } else {
      return SizedBox(
        width: double.infinity,
        height: buttonHeight,
        child: TextButton(
          style: TextButton.styleFrom(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(color: context.borderColor),
            ),
          ),
          onPressed: onPressed,
          child: Text(
            text,
            style: context.button.copyWith(
              color: context.secondaryTextColor,
            ),
          ),
        ),
      );
    }
  }

  Future<void> _handleBackPress() async {
    // Vérifier s'il y a des données saisies
    if (controller.hasChanges.value ||
        controller.itemName.isNotEmpty ||
        controller.description.isNotEmpty ||
        controller.images.isNotEmpty) {
      // Sauvegarder avant de quitter
      controller.saveDraft();

      // Afficher le dialogue responsive
      _showResponsiveExitDialog();
    } else {
      // Si aucune donnée n'a été saisie, retourner directement
      Get.back();
    }
  }

  Widget _buildImagesSection() {
    final context = Get.context!;
    return Container(
      decoration: BoxDecoration(
        color: context.surfaceColor,
        borderRadius: context.borderRadius(BorderRadiusType.medium),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'post_view.article_photos'.tr(),
            style: context.h5.copyWith(
              fontWeight: FontWeight.bold,
              color: context.primaryTextColor,
            ),
          ),
          const SizedBox(height: 8),
          Obx(() {
            // Message dynamique selon le type d'abonnement avec compteur d'images
            final isFreeTrial =
                controller.selectedSubscription.value?.isFreeTrial ?? true;
            final currentImagesCount = controller.images.length;
            final maxImagesAllowed = isFreeTrial
                ? 2
                : 10; // 10 est arbitraire pour les abonnements payants
            final remainingImages = maxImagesAllowed - currentImagesCount;

            String maxImagesText;
            if (isFreeTrial) {
              if (currentImagesCount > 0) {
                maxImagesText = 'images_limit.free_trial_current'.tr(
                    namedArgs: {'currentCount': currentImagesCount.toString()});
              } else {
                maxImagesText = 'images_limit.free_trial_limit'.tr();
              }
            } else {
              if (currentImagesCount > 0) {
                maxImagesText = 'images_limit.storage_subscription_current'.tr(
                    namedArgs: {'currentCount': currentImagesCount.toString()});
              } else {
                maxImagesText =
                    'images_limit.storage_subscription_unlimited'.tr();
              }
            }
            return Text(
              maxImagesText,
              style: context.body2.copyWith(
                color: context.secondaryTextColor,
                fontWeight: remainingImages <= 0 ? FontWeight.bold : null,
              ),
            );
          }),
          const SizedBox(height: 16),
          Center(
            child: ElevatedButton.icon(
              onPressed: controller.pickImages,
              icon: const Icon(
                Icons.add_photo_alternate,
                color: Colors.white,
              ),
              label: Text(
                'post_view.add_images'.tr(),
                style: context.button.copyWith(color: Colors.white),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppThemeSystem.primaryColor,
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
          ),
          if (controller.images.isNotEmpty) ...[
            const SizedBox(height: 16),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 8.0,
                mainAxisSpacing: 8.0,
              ),
              itemCount: controller.images.length,
              itemBuilder: (context, index) => _buildImageTile(index),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildImageTile(int index) {
    return Stack(
      children: [
        Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8.0),
            border: Border.all(
                color: AppThemeSystem.primaryColor.withValues(alpha: 0.3)),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8.0),
            child: Image.file(
              controller.images[index],
              fit: BoxFit.cover,
              width: double.infinity,
              height: double.infinity,
            ),
          ),
        ),
        Positioned(
          top: 5,
          right: 5,
          child: GestureDetector(
            onTap: () => controller.deleteImage(index),
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: Colors.red,
                shape: BoxShape.circle,
                border: Border.all(color: AppThemeSystem.grey300, width: 1),
              ),
              child: Icon(
                Icons.close,
                color: Colors.white,
                size: 20,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDetailsSection() {
    final context = Get.context!;
    return Container(
      decoration: BoxDecoration(
        color: context.surfaceColor,
        borderRadius: context.borderRadius(BorderRadiusType.medium),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildTextField(
            label: 'post_view.article_name'.tr(),
            icon: Icons.shopping_bag,
            onSaved: (value) => controller.itemName = value ?? '',
            validator: (value) =>
                value?.isEmpty ?? true ? 'post_view.name_required'.tr() : null,
          ),
          const SizedBox(height: 16),
          _buildDropdownField<cat.Category>(
            label: 'post_view.category'.tr(),
            icon: Icons.category,
            value: controller.category.value,
            items: controller.categories,
            onChanged: controller.setCategory,
            itemToString: (cat.Category cat) => StringUtils.decodeString(
                TranslationHelper.getCategoryDisplayName(cat)),
          ),
          const SizedBox(height: 16),
          _buildDropdownField<sub.Subcategory>(
            label: 'post_view.subcategory'.tr(),
            icon: Icons.subdirectory_arrow_right,
            value: controller.subCategory.value,
            items: controller.subcategories,
            onChanged: controller.setSubCategory,
            itemToString: (sub.Subcategory sub) => StringUtils.decodeString(
                TranslationHelper.getSubcategoryDisplayName(sub)),
          ),
          const SizedBox(height: 16),
          _buildLocationField(),
          const SizedBox(height: 16),
          //_buildPublishToOtherStoresCheckbox(),
          _buildPriceSection(),
          const SizedBox(height: 16),
          // ASSUREZ-VOUS QUE CETTE SECTION POUR LA DESCRIPTION RESTE PRÉSENTE
          _buildTextField(
            label: 'post_view.description'.tr(),
            icon: Icons.description,
            maxLines: 3,
            onSaved: (value) => controller.description = value ?? '',
            validator: (value) => value?.isEmpty ?? true
                ? 'post_view.description_required'.tr()
                : null,
          ),
          const SizedBox(height: 24),
          _buildSubscriptionSection(),
        ],
      ),
    );
  }

// REMPLACER la méthode _buildTextField dans post_view.dart

  Widget _buildTextField({
    required String label,
    required IconData icon,
    int maxLines = 1,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
    void Function(String?)? onSaved,
  }) {
    final context = Get.context!;
    // 🆕 Utiliser les controllers persistants du controller
    TextEditingController? textController;

    if (label == 'post_view.article_name'.tr()) {
      textController = controller.nameController; // 🆕 Controller persistant
    } else if (label == 'post_view.description'.tr()) {
      textController =
          controller.descriptionController; // 🆕 Controller persistant
    } else if (label == 'post_view.price_cfa'.tr() &&
        !controller.hidePrice.value) {
      textController = controller.priceController; // 🆕 Controller persistant
    }

    return TextFormField(
      controller: textController,
      style: context.body1.copyWith(color: context.primaryTextColor),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: context.body2.copyWith(color: context.secondaryTextColor),
        prefixIcon: Icon(icon, color: AppThemeSystem.primaryColor),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: AppThemeSystem.primaryColor),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(
              color: AppThemeSystem.primaryColor.withValues(alpha: 0.3)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: AppThemeSystem.primaryColor),
        ),
        filled: true,
        fillColor: Theme.of(context).brightness == Brightness.dark
            ? AppThemeSystem.grey900
            : AppThemeSystem.grey100,
      ),
      maxLines: maxLines,
      keyboardType: keyboardType,
      validator: validator,
      onSaved: onSaved,
      // 🆕 Plus besoin de onChanged car les listeners sont dans le controller
    );
  }

  Widget _buildDropdownField<T>({
    required String label,
    required IconData icon,
    required T? value,
    required List<T> items,
    required void Function(T?) onChanged,
    required String Function(T) itemToString,
  }) {
    final context = Get.context!;
    return DropdownButtonFormField<T>(
      style: context.body1.copyWith(color: context.primaryTextColor),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: context.body2.copyWith(color: context.secondaryTextColor),
        prefixIcon: Icon(icon, color: AppThemeSystem.primaryColor),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: AppThemeSystem.primaryColor),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(
              color: AppThemeSystem.primaryColor.withValues(alpha: 0.3)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: AppThemeSystem.primaryColor),
        ),
        filled: true,
        fillColor: Theme.of(context).brightness == Brightness.dark
            ? AppThemeSystem.grey900
            : AppThemeSystem.grey100,
      ),
      value: value,
      isExpanded: true,
      items: items
          .map((item) => DropdownMenuItem(
                value: item,
                child: Text(
                  itemToString(item),
                  style:
                      context.body1.copyWith(color: context.primaryTextColor),
                  overflow: TextOverflow.ellipsis,
                  maxLines: 1,
                ),
              ))
          .toList(),
      onChanged: onChanged,
      dropdownColor: context.surfaceColor,
    );
  }

  Widget _buildLocationField() {
    final context = Get.context!;
    return GestureDetector(
      onTap: () => _showLocationPicker(),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Theme.of(context).brightness == Brightness.dark
              ? AppThemeSystem.grey900
              : AppThemeSystem.grey100,
          borderRadius: context.borderRadius(BorderRadiusType.small),
          border: Border.all(
              color: AppThemeSystem.primaryColor.withValues(alpha: 0.3)),
        ),
        child: Row(
          children: [
            Icon(Icons.location_on, color: AppThemeSystem.primaryColor),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'post_view.location'.tr(),
                    style: context.caption.copyWith(
                      color: context.secondaryTextColor,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Obx(() => Text(
                        controller.location.value,
                        style: context.body1.copyWith(
                          color: context.primaryTextColor,
                        ),
                      )),
                ],
              ),
            ),
            IconButton(
              icon: Icon(Icons.add_circle_outline,
                  color: AppThemeSystem.primaryColor),
              onPressed: () => _showLocationPicker(),
              tooltip: 'post_view.change_location'.tr(),
            ),
          ],
        ),
      ),
    );
  }

  void _showLocationPicker() {
    final context = Get.context!;
    Get.bottomSheet(
      Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: context.backgroundColor,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(16),
            topRight: Radius.circular(16),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // En-tête avec titre et bouton de fermeture
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'post_view.select_location'.tr(),
                    style: context.h5.copyWith(
                      color: context.primaryTextColor,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  IconButton(
                    icon: Icon(Icons.close, color: context.primaryTextColor),
                    onPressed: () => Get.back(),
                  ),
                ],
              ),
            ),
            Divider(color: context.borderColor),

            // Conteneur principal avec défilement
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Section des localisations disponibles
                    Padding(
                      padding:
                          const EdgeInsets.only(left: 20, top: 16, bottom: 8),
                      child: Text(
                        'post_view.your_locations'.tr(),
                        style: context.body2.copyWith(
                          color: context.secondaryTextColor,
                        ),
                      ),
                    ),

                    // Liste des localisations disponibles
                    Obx(() {
                      if (controller.locations.isEmpty) {
                        return Padding(
                          padding: const EdgeInsets.all(16.0),
                          child: Center(
                            child: Text(
                              'post_view.no_location_available'.tr(),
                              style: TextStyle(
                                color: AppThemeSystem.grey300
                                    .withValues(alpha: 0.7),
                              ),
                            ),
                          ),
                        );
                      }

                      return ListView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: controller.locations.length,
                        itemBuilder: (context, index) {
                          final location = controller.locations[index];
                          final isSelected =
                              controller.selectedLocation.value?.id ==
                                  location.id;
                          final isDefault = location.isDefault;

                          return _buildLocationTile(
                            location,
                            isSelected: isSelected,
                            isDefault: isDefault,
                            canEdit: false, // Ne pas permettre l'édition ici
                          );
                        },
                      );
                    }),

                    // Afficher les options premium (verrouillées) pour les utilisateurs non certifiés
                    Obx(() {
                      if (!controller.isAccountCertified.value &&
                          controller.locations.length <
                              controller.maxLocations) {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SizedBox(height: 16),
                            Padding(
                              padding:
                                  const EdgeInsets.only(left: 20, bottom: 8),
                              child: Text(
                                'post_view.additional_addresses_premium'.tr(),
                                style: TextStyle(
                                  color: AppThemeSystem.grey300
                                      .withValues(alpha: 0.7),
                                  fontSize: 14,
                                ),
                              ),
                            ),
                            _buildPremiumLocationTile(
                              title: 'post_view.add_other_addresses'.tr(),
                              subtitle: 'premium_pack_feature'.tr(),
                              icon: Icons.lock,
                            ),
                          ],
                        );
                      }
                      return const SizedBox.shrink();
                    }),

                    // Bouton pour accéder aux paramètres de localisation
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: ElevatedButton.icon(
                        icon: const Icon(Icons.settings, color: Colors.white),
                        label: Text(
                          'post_view.manage_my_locations'.tr(),
                          style: const TextStyle(color: Colors.white),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppThemeSystem.primaryColor,
                          minimumSize: const Size(double.infinity, 48),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: () {
                          Get.back(); // Fermer le bottom sheet
                          navigateToLocalisationSettings();
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
    );
  }

  // Widget pour afficher une localisation dans la liste
  Widget _buildLocationTile(Location location,
      {bool isSelected = false, bool isDefault = false, bool canEdit = false}) {
    return ListTile(
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: isSelected ? AppThemeSystem.primaryColor : Colors.grey[800],
          shape: BoxShape.circle,
        ),
        child: Icon(
          isDefault ? Icons.home : Icons.location_on,
          color: isSelected ? Colors.white : AppThemeSystem.grey300,
          size: 20,
        ),
      ),
      title: Text(
        location.name,
        style: TextStyle(
          color: AppThemeSystem.grey300,
          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
        ),
      ),
      subtitle: Text(
        isDefault
            ? 'post_view.default_address'.tr()
            : 'post_view.touch_to_select'.tr(),
        style: TextStyle(
          color: AppThemeSystem.grey300.withValues(alpha: 0.7),
          fontSize: 12,
        ),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (canEdit)
            IconButton(
              icon: Icon(
                Icons.edit_location_alt,
                color: AppThemeSystem.primaryColor,
                size: 22,
              ),
              onPressed: () {
                Get.back(); // Fermer la bottomsheet
                navigateToLocalisationSettings();
              },
            ),
          if (isSelected)
            Icon(Icons.check_circle, color: AppThemeSystem.primaryColor)
        ],
      ),
      onTap: () {
        controller.setLocation(location);
        Get.back();
      },
      tileColor: isSelected ? Colors.grey[800] : Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
      ),
    );
  }

  // Widget pour afficher une option de localisation premium verrouillée
  Widget _buildPremiumLocationTile(
      {required String title,
      required String subtitle,
      required IconData icon}) {
    return ListTile(
      enabled: true, // Activé pour permettre l'interaction
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: Colors.grey[800],
          shape: BoxShape.circle,
        ),
        child: Icon(
          icon,
          color: Colors.grey,
          size: 20,
        ),
      ),
      title: Text(
        title,
        style: const TextStyle(
          color: Colors.grey,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: TextStyle(
          color: Colors.grey.withValues(alpha: 0.7),
          fontSize: 12,
        ),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            icon: Icon(Icons.edit_location_alt,
                color: Colors.grey.withValues(alpha: 0.5), size: 22),
            onPressed: () {
              Get.back(); // Fermer la bottomsheet
              _showCertificationRequired();
            },
          ),
          const SizedBox(width: 4),
          const Icon(Icons.star, color: Colors.amber, size: 18),
        ],
      ),
      onTap: () =>
          _showCertificationRequired(), // Afficher boîte de dialogue certification
      tileColor: Colors.grey[850],
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
      ),
    );
  }

  void _showCertificationRequired() {
    Get.dialog(
      Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.grey[850],
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.verified_outlined,
                color: Colors.amber,
                size: 48,
              ),
              const SizedBox(height: 16),
              Text(
                'post_view.account_not_certified'.tr(),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'post_view.certified_accounts_only_feature'.tr(),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white70,
                ),
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: () {
                  Get.back();
                  Get.toNamed(Routes.PRICELIST);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.amber,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Text(
                  'post_view.certify_my_account'.tr(),
                  style: const TextStyle(
                    color: Colors.black,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              TextButton(
                onPressed: () => Get.back(),
                child: Text(
                  'post_view.later'.tr(),
                  style: const TextStyle(color: Colors.white70),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void navigateToLocalisationSettings() {
    Get.toNamed(Routes.LOCALISATIONSETTINGS);
  }

  Widget _buildPriceSection() {
    final context = Get.context!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CheckboxListTile(
          title: Text(
            'post_view.dont_specify_price'.tr(),
            style: context.body1.copyWith(color: context.primaryTextColor),
          ),
          value: controller.hidePrice.value,
          onChanged: controller.setHidePrice,
          checkColor: AppThemeSystem.darkBackgroundColor,
          activeColor: AppThemeSystem.primaryColor,
          side: BorderSide(color: AppThemeSystem.primaryColor),
        ),
        if (controller.hidePrice.value) ...[
          const SizedBox(height: 16),
          Text(
            'post_view.choose_option'.tr(),
            style: context.body1.copyWith(
                color: context.primaryTextColor, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          _buildPriceTypeSelector(),
        ] else ...[
          const SizedBox(height: 16),
          _buildTextField(
            label: 'post_view.price_cfa'.tr(),
            icon: Icons.money,
            keyboardType: TextInputType.number,
            onSaved: (value) =>
                controller.price = double.tryParse(value ?? '') ?? 0.0,
            validator: (value) {
              if (value == null || value.isEmpty) {
                return 'post_view.price_required'.tr();
              }
              if (double.tryParse(value) == null) {
                return 'post_view.enter_valid_number'.tr();
              }
              return null;
            },
          ),
        ],
      ],
    );
  }

  Widget _buildPriceTypeSelector() {
    final context = Get.context!;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Theme.of(context).brightness == Brightness.dark
            ? AppThemeSystem.grey900
            : AppThemeSystem.grey100,
        borderRadius: context.borderRadius(BorderRadiusType.medium),
        border: Border.all(
            color: AppThemeSystem.primaryColor.withValues(alpha: 0.3)),
      ),
      child: Column(
        children: controller.priceTypeOptions
            .map((option) => Obx(() => RadioListTile<String>(
                  title: Text(
                    option['label']!,
                    style:
                        context.body1.copyWith(color: context.primaryTextColor),
                  ),
                  value: option['value']!,
                  groupValue: controller.selectedPriceType.value,
                  onChanged: (value) => controller.setPriceType(value!),
                  activeColor: AppThemeSystem.primaryColor,
                  dense: true,
                )))
            .toList(),
      ),
    );
  }

  Widget _buildSubmitButton() {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: controller.submitProduct,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppThemeSystem.primaryColor,
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
        ),
        child: Text(
          'post_view.post_article_button'.tr(),
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
      ),
    );
  }

  Widget _buildSubscriptionSection() {
    final context = Get.context!;
    return Obx(() {
      if (controller.isLoadingSubscriptions.value) {
        return const Center(
          child: Padding(
            padding: EdgeInsets.all(16.0),
            child: CircularProgressIndicator(),
          ),
        );
      }

      // Section qui peut être mise en évidence si l'utilisateur tente d'ajouter
      // trop d'images avec un abonnement gratuit
      return Container(
        decoration: BoxDecoration(
          color: context.surfaceColor,
          borderRadius: context.borderRadius(BorderRadiusType.medium),
          border: controller.highlightPackages.value
              ? Border.all(color: Colors.amber, width: 2)
              : null,
          boxShadow: controller.highlightPackages.value
              ? [
                  BoxShadow(
                    color: Colors.amber.withValues(alpha: 0.5),
                    blurRadius: 10,
                    spreadRadius: 2,
                  )
                ]
              : null,
        ),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  'post_view.publish_in'.tr(),
                  style: context.h5.copyWith(
                    fontWeight: FontWeight.bold,
                    color: context.primaryTextColor,
                  ),
                ),
                if (controller.highlightPackages.value) ...[
                  const SizedBox(width: 8),
                  const Icon(
                    Icons.arrow_downward_rounded,
                    color: Colors.amber,
                    size: 24,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'post_view.select_storage_subscription'.tr(),
                      style: const TextStyle(
                        color: Colors.amber,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                      overflow: TextOverflow.ellipsis,
                      maxLines: 2,
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 16),

            // Toujours afficher la liste des espaces de publication, même avec une seule option
            _buildSubscriptionSelector(),
          ],
        ),
      );
    });
  }

  Widget _buildSubscriptionSelector() {
    final context = Get.context!;
    // Get the number of subscriptions for pagination indicator
    // (+1 for "Add" card)
    final int itemCount = controller.userSubscriptions.length + 1;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Title row with slide indicator
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'post_view.choose_where_publish'.tr(),
              style: context.body2.copyWith(
                color: context.secondaryTextColor,
              ),
            ),
            // Horizontal scroll indicator
            if (controller.userSubscriptions.length > 1)
              Row(
                children: [
                  Icon(
                    Icons.swipe,
                    color: context.secondaryTextColor,
                    size: 16,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'post_view.swipe'.tr(),
                    style: context.caption.copyWith(
                      color: context.secondaryTextColor,
                    ),
                  ),
                ],
              ),
          ],
        ),
        const SizedBox(height: 12),

        // Subscription cards
        SizedBox(
          height: 200, // Increased height to fix overflow
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: itemCount,
            itemBuilder: (context, index) {
              // Last card: "Add subscription"
              if (index == controller.userSubscriptions.length) {
                return _buildAddSubscriptionCard();
              }

              // Subscription cards
              final subscription = controller.userSubscriptions[index];
              final isSelected =
                  controller.selectedSubscription.value?.id == subscription.id;

              return _buildSubscriptionCard(subscription, isSelected);
            },
          ),
        ),

        // Pagination indicator
        if (itemCount > 2) // Only show indicators if we have multiple options
          Column(
            children: [
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  itemCount,
                  (index) => Container(
                    width: 8,
                    height: 8,
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: controller.selectedSubscription.value != null &&
                              index ==
                                  controller.userSubscriptions.indexWhere(
                                      (sub) =>
                                          sub.id ==
                                          controller
                                              .selectedSubscription.value!.id)
                          ? AppThemeSystem.primaryColor
                          : AppThemeSystem.grey300.withValues(alpha: 0.3),
                    ),
                  ),
                ),
              ),
            ],
          ),
      ],
    );
  }

  Widget _buildSubscriptionCard(Subscription subscription, bool isSelected) {
    final context = Get.context!;
    final isFreeTrial = subscription.isFreeTrial;

    // Calculate storage usage percentage
    // Pour les abonnements FREE, on calcule le pourcentage basé sur le nombre d'articles (max 6)
    final double storagePercentage = isFreeTrial
        ? (subscription.productsCount / 6) * 100 // 6 articles = 100%
        : subscription.storagePercentage;

    final String storageText = isFreeTrial
        ? 'Articles: ${subscription.productsCount}/6'
        : '${subscription.storageUsed.toStringAsFixed(1)}/${subscription.storageAvailable.toStringAsFixed(1)} MB';

    // Progress bar color based on usage
    Color progressColor = Colors.green;
    if (storagePercentage > 75) {
      progressColor = Colors.red;
    } else if (storagePercentage > 50) {
      progressColor = Colors.orange;
    }

    // Special styling for FREE space
    final bool isFreeSpace = isFreeTrial &&
        (subscription.package == null || subscription.package?.name == null);
    final String subscriptionName = isFreeSpace
        ? 'post_view.free_space'.tr()
        : (subscription.package?.name ?? 'post_view.free_space'.tr());

    return GestureDetector(
      onTap: () => controller.setSelectedSubscription(subscription),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeInOut,
        width: 130,
        margin: const EdgeInsets.only(right: 12),
        decoration: BoxDecoration(
          color: isSelected
              ? AppThemeSystem.primaryColor.withValues(alpha: 0.3)
              : (Theme.of(context).brightness == Brightness.dark
                  ? AppThemeSystem.grey800
                  : AppThemeSystem.grey200),
          borderRadius: context.borderRadius(BorderRadiusType.medium),
          border: Border.all(
            color:
                isSelected ? AppThemeSystem.primaryColor : Colors.transparent,
            width: 2,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: AppThemeSystem.primaryColor.withValues(alpha: 0.3),
                    blurRadius: 8,
                    spreadRadius: 1,
                  )
                ]
              : [],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          mainAxisSize: MainAxisSize.min,
          children: [
            // Subscription icon
            Container(
              width: 35,
              height: 35,
              decoration: BoxDecoration(
                color: isFreeSpace
                    ? Colors.green
                        .withValues(alpha: 0.7) // Vert pour l'espace FREE
                    : (isFreeTrial
                        ? Colors.blue.withValues(alpha: 0.7)
                        : Colors.amber.withValues(alpha: 0.7)),
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: isSelected
                        ? AppThemeSystem.primaryColor.withValues(alpha: 0.5)
                        : Colors.black.withValues(alpha: 0.2),
                    blurRadius: 4,
                    spreadRadius: 0,
                  )
                ],
              ),
              child: Icon(
                isFreeSpace
                    ? Icons.public
                    : (isFreeTrial ? Icons.star_border : Icons.star),
                color: Colors.white,
                size: 20,
              ),
            ),
            const SizedBox(height: 4),

            // Subscription name
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6.0),
              child: Text(
                subscriptionName,
                textAlign: TextAlign.center,
                style: context.caption.copyWith(
                  color: context.primaryTextColor,
                  fontWeight: FontWeight.bold,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(height: 4),

            // Storage usage text
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6.0),
              child: Text(
                storageText,
                textAlign: TextAlign.center,
                style: context.overline.copyWith(
                  color: context.secondaryTextColor,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(height: 4),

            // Storage usage progress bar
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: storagePercentage / 100,
                      backgroundColor:
                          Theme.of(context).brightness == Brightness.dark
                              ? AppThemeSystem.grey700
                              : AppThemeSystem.grey400,
                      valueColor: AlwaysStoppedAnimation<Color>(progressColor),
                      minHeight: 6,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'storage_usage.percentage_used'.tr(namedArgs: {
                      'percentage': storagePercentage.toStringAsFixed(0)
                    }),
                    style: TextStyle(
                      fontSize:
                          context.deviceType == DeviceType.mobile ? 8 : 10,
                      color: context.secondaryTextColor,
                    ),
                  ),
                ],
              ),
            ),

            // Selected indicator
            if (isSelected)
              Padding(
                padding: const EdgeInsets.only(top: 4.0),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                  decoration: BoxDecoration(
                    color: AppThemeSystem.primaryColor,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    'post_view.selected'.tr(),
                    style: TextStyle(
                      fontSize:
                          context.deviceType == DeviceType.mobile ? 8 : 10,
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

//   Widget _buildPublishToOtherStoresCheckbox() {
//   return Obx(() {
//     // N'afficher que si l'utilisateur est certifié ET a plusieurs locations ET les locations sont chargées
//     if (controller.isAccountCertified.value &&
//         controller.locationsLoaded.value &&
//         controller.locations.length > 1) {
//       return Container(
//         child: CheckboxListTile(
//           title: Text(
//             'Publier dans toutes mes localisations',
//             style: TextStyle(color: AppThemeSystem.grey300),
//           ),
//           subtitle: Text(
//             'Le produit sera dupliqué dans vos ${controller.locations.length} localisations',
//             style: TextStyle(
//               color: AppThemeSystem.grey300.withOpacity(0.7),
//               fontSize: 12,
//             ),
//           ),
//           value: controller.publishToOtherStores.value,
//           onChanged: (value) {
//             controller.publishToOtherStores.value = value ?? false;
//           },
//           checkColor: AppThemeSystem.darkBackgroundColor,
//           activeColor: AppThemeSystem.primaryColor,
//           side: BorderSide(color: AppThemeSystem.primaryColor),
//         ),
//       );
//     }
//     return const SizedBox.shrink();
//   });
// }

  Widget _buildAddSubscriptionCard() {
    final context = Get.context!;
    return GestureDetector(
      onTap: controller.navigateToSubscriptions,
      child: Container(
        width: 130,
        margin: const EdgeInsets.only(right: 12),
        decoration: BoxDecoration(
          color: Theme.of(context).brightness == Brightness.dark
              ? AppThemeSystem.grey800
              : AppThemeSystem.grey200,
          borderRadius: context.borderRadius(BorderRadiusType.medium),
          border: Border.all(
            color: context.borderColor,
            width: 1,
            style: BorderStyle.solid,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 35,
              height: 35,
              decoration: BoxDecoration(
                color: Theme.of(context).brightness == Brightness.dark
                    ? AppThemeSystem.grey700
                    : AppThemeSystem.grey400,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.add,
                color: Colors.white,
                size: 20,
              ),
            ),
            const SizedBox(height: 4),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6.0),
              child: Text(
                'post_view.new_space'.tr(),
                textAlign: TextAlign.center,
                style: context.caption.copyWith(
                  color: context.primaryTextColor,
                  fontWeight: FontWeight.bold,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(height: 4),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6.0),
              child: Text(
                'post_view.add_package'.tr(),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: context.deviceType == DeviceType.mobile ? 8 : 10,
                  color: context.secondaryTextColor,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(height: 8),
            Icon(
              Icons.arrow_forward,
              color: AppThemeSystem.primaryColor,
              size: 16,
            ),
          ],
        ),
      ),
    );
  }
}
