// ignore_for_file: unused_import, deprecated_member_use

import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart' hide Trans;
import 'package:easy_localization/easy_localization.dart';
import 'package:eachat/app/data/models/ngoma_location.dart';
import 'package:eachat/app/modules/editproduct/controllers/edit_product_controller.dart';
import 'package:eachat/app/routes/app_pages.dart';
import 'package:eachat/app/utils/string_utils.dart';
import 'package:eachat/app/utils/translation_helper.dart';
import 'package:eachat/app/utils/theme/ngoma_theme.dart';
import 'package:eachat/app/data/models/ngoma_category.dart' as cat;
import 'package:eachat/app/data/models/ngoma_subcategory.dart' as sub;

class EditProductView extends GetView<EditProductController> {
  const EditProductView({super.key});

  @override
  Widget build(BuildContext context) {
    if (kDebugMode) {
      print('🎨 EditProductView.build() - Début');
      print('🎨 Controller: ${controller.runtimeType}');
      print('🎨 Product: ${controller.product?.name ?? 'null'}');
      print('🎨 IsLoading: ${controller.isLoading.value}');
    }
    return Scaffold(
      backgroundColor: ngoma.darkColor,
      appBar: AppBar(
        backgroundColor: ngoma.darkColor,
        elevation: 0,
        title: Text(
          context.tr('edit_product_title'),
          style: TextStyle(
            color: ngoma.tertiaryColor,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: ngoma.tertiaryColor),
          onPressed: () => Get.back(),
        ),
      ),
      body: Obx(() {
        if (kDebugMode) {
          print('🎨 EditProductView.body - Obx rebuild');
          print('🎨 Product null?: ${controller.product == null}');
          print('🎨 IsLoading: ${controller.isLoading.value}');
        }

        return Stack(
          children: [
            // Vérifier si le produit est chargé et les contrôleurs initialisés avant d'afficher le formulaire
            if (controller.product != null && controller.nameController != null)
              Container(
                padding: const EdgeInsets.all(16.0),
                child: Form(
                  key: controller.formKey,
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildImagesSection(context),
                        const SizedBox(height: 24),
                        _buildDetailsSection(context),
                        const SizedBox(height: 24),
                        _buildSubmitButton(context),
                      ],
                    ),
                  ),
                ),
              )
            else if (!controller.isLoading.value)
              // Afficher un message d'erreur si le produit n'est pas chargé
              Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.error_outline,
                      size: 64,
                      color: Colors.red,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'edit_product.product_load_error'.tr(),
                      style: TextStyle(
                        color: ngoma.tertiaryColor,
                        fontSize: 18,
                      ),
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: () => Get.back(),
                      child: Text('back'.tr()),
                    ),
                  ],
                ),
              ),

            // Indicateur de chargement
            if (controller.isLoading.value)
              Container(
                color: Colors.black54,
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const CircularProgressIndicator(color: Colors.white),
                      const SizedBox(height: 16),
                      Text(
                        'edit_product.loading_product'.tr(),
                        style: TextStyle(
                          color: ngoma.tertiaryColor,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        );
      }),
    );
  }

  Widget _buildImagesSection(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.grey[850],
        borderRadius: BorderRadius.circular(12),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'post_view.article_photos'.tr(),
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: ngoma.tertiaryColor,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'add_up_to_images'.tr(),
            style: TextStyle(
              color: ngoma.tertiaryColor.withValues(alpha: 0.7),
            ),
          ),
          const SizedBox(height: 16),
          Center(
            child: ElevatedButton.icon(
              onPressed: () => controller.pickImages(),
              icon: const Icon(
                Icons.add_photo_alternate,
                color: Colors.white,
              ),
              label: Text(
                'post_view.add_images'.tr(),
                style: TextStyle(color: Colors.white),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: ngoma.primaryColor,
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
    final image = controller.images[index];
    return Stack(
      children: [
        Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8.0),
            border:
                Border.all(color: ngoma.primaryColor.withValues(alpha: 0.3)),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8.0),
            child: image.startsWith('http')
                ? Image.network(
                    image,
                    fit: BoxFit.cover,
                    width: double.infinity,
                    height: double.infinity,
                    cacheWidth: 200,
                    cacheHeight: 200,
                    errorBuilder: (context, error, stackTrace) {
                      return Container(
                        color: Colors.grey[800],
                        child: Icon(
                          Icons.image_not_supported,
                          color: Colors.grey[600],
                          size: 40,
                        ),
                      );
                    },
                  )
                : Image.file(
                    File(image),
                    fit: BoxFit.cover,
                    width: double.infinity,
                    height: double.infinity,
                    cacheWidth: 200,
                    cacheHeight: 200,
                    errorBuilder: (context, error, stackTrace) {
                      return Container(
                        color: Colors.grey[800],
                        child: Icon(
                          Icons.image_not_supported,
                          color: Colors.grey[600],
                          size: 40,
                        ),
                      );
                    },
                  ),
          ),
        ),
        Positioned(
          top: 5,
          right: 5,
          child: GestureDetector(
            onTap: () => controller.removeImage(image),
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: Colors.red,
                shape: BoxShape.circle,
                border: Border.all(color: ngoma.tertiaryColor, width: 1),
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

  Widget _buildDetailsSection(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.grey[850],
        borderRadius: BorderRadius.circular(12),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildTextField(
            context: context,
            controller: controller.nameController!,
            label: 'post_view.article_name'.tr(),
            icon: Icons.shopping_bag,
            validator: (value) =>
                value?.isEmpty ?? true ? context.tr('name_required') : null,
          ),
          const SizedBox(height: 16),
          _buildCategoryDropdown(context),
          const SizedBox(height: 16),
          _buildSubcategoryDropdown(context),
          const SizedBox(height: 16),
          _buildLocationField(context),
          const SizedBox(height: 16),
          _buildPublishToOtherStoresCheckbox(context),
          _buildPriceSection(context),
          const SizedBox(height: 16),
          _buildTextField(
            context: context,
            controller: controller.descriptionController!,
            label: 'post_view.description'.tr(),
            icon: Icons.description,
            maxLines: 3,
            validator: (value) => value?.isEmpty ?? true
                ? 'post_view.description_required'.tr()
                : null,
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryDropdown(BuildContext context) {
    return Obx(() {
      if (controller.categories.isEmpty) {
        return Center(
          child: Text(
            'loading_categories'.tr(),
            style: TextStyle(color: ngoma.tertiaryColor),
          ),
        );
      }

      cat.Category? selectedCategory;
      try {
        selectedCategory = controller.categories.firstWhere(
          (cat) => cat.id.toString() == controller.selectedCategory.value,
          orElse: () => controller.categories.first,
        );
      } catch (e) {
        if (controller.categories.isNotEmpty) {
          selectedCategory = controller.categories.first;
        }
      }

      return DropdownButtonFormField<cat.Category>(
        style: TextStyle(color: ngoma.tertiaryColor),
        decoration: InputDecoration(
          labelText: 'post_view.category'.tr(),
          labelStyle:
              TextStyle(color: ngoma.tertiaryColor.withValues(alpha: 0.7)),
          prefixIcon: Icon(Icons.category, color: ngoma.primaryColor),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: BorderSide(color: ngoma.primaryColor),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide:
                BorderSide(color: ngoma.primaryColor.withValues(alpha: 0.3)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: BorderSide(color: ngoma.primaryColor),
          ),
          filled: true,
          fillColor: Colors.grey[900],
        ),
        value: selectedCategory,
        items: controller.categories.map((category) {
          return DropdownMenuItem(
            value: category,
            child: Text(
              StringUtils.decodeString(
                  TranslationHelper.getCategoryDisplayName(category)),
              style: TextStyle(color: ngoma.tertiaryColor),
            ),
          );
        }).toList(),
        onChanged: (value) {
          if (value != null) {
            controller.setCategory(value);
          }
        },
        dropdownColor: Colors.grey[900],
      );
    });
  }

  Widget _buildSubcategoryDropdown(BuildContext context) {
    return Obx(() {
      if (controller.subcategories.isEmpty) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'post_view.subcategory'.tr(),
              style: TextStyle(
                color: ngoma.tertiaryColor.withValues(alpha: 0.7),
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.grey[900],
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                    color: ngoma.primaryColor.withValues(alpha: 0.3)),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.subdirectory_arrow_right,
                    color: ngoma.primaryColor,
                  ),
                  const SizedBox(width: 12),
                  Text(
                    'no_subcategory_available'.tr(),
                    style: TextStyle(
                      color: ngoma.tertiaryColor.withValues(alpha: 0.7),
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      }

      return DropdownButtonFormField<sub.Subcategory>(
        style: TextStyle(color: ngoma.tertiaryColor),
        decoration: InputDecoration(
          labelText: 'post_view.subcategory'.tr(),
          labelStyle:
              TextStyle(color: ngoma.tertiaryColor.withValues(alpha: 0.7)),
          prefixIcon:
              Icon(Icons.subdirectory_arrow_right, color: ngoma.primaryColor),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: BorderSide(color: ngoma.primaryColor),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide:
                BorderSide(color: ngoma.primaryColor.withValues(alpha: 0.3)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: BorderSide(color: ngoma.primaryColor),
          ),
          filled: true,
          fillColor: Colors.grey[900],
        ),
        value: controller.selectedSubCategory.value,
        items: controller.subcategories.map((subcategory) {
          return DropdownMenuItem(
            value: subcategory,
            child: Text(
              StringUtils.decodeString(
                  TranslationHelper.getSubcategoryDisplayName(subcategory)),
              style: TextStyle(color: ngoma.tertiaryColor),
            ),
          );
        }).toList(),
        onChanged: (value) {
          if (value != null) {
            controller.setSubCategory(value);
          }
        },
        dropdownColor: Colors.grey[900],
        validator: (value) => value == null ? 'select_subcategory'.tr() : null,
      );
    });
  }

  Widget _buildLocationField(BuildContext context) {
    return GestureDetector(
      onTap: () => _showLocationPicker(context),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.grey[900],
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: ngoma.primaryColor.withValues(alpha: 0.3)),
        ),
        child: Row(
          children: [
            Icon(Icons.location_on, color: ngoma.primaryColor),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'post_view.location'.tr(),
                    style: TextStyle(
                      color: ngoma.tertiaryColor.withValues(alpha: 0.7),
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Obx(() => Text(
                        controller.location.value,
                        style: TextStyle(
                          color: ngoma.tertiaryColor,
                          fontSize: 16,
                        ),
                      )),
                ],
              ),
            ),
            IconButton(
              icon: Icon(Icons.edit_location_alt, color: ngoma.primaryColor),
              onPressed: () => _showLocationPicker(context),
              tooltip: 'post_view.change_location'.tr(),
            ),
          ],
        ),
      ),
    );
  }

  void _showLocationPicker(BuildContext context) {
    Get.bottomSheet(
      Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: ngoma.darkColor,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(16),
            topRight: Radius.circular(16),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'post_view.select_location'.tr(),
                    style: TextStyle(
                      color: ngoma.tertiaryColor,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  IconButton(
                    icon: Icon(Icons.close, color: ngoma.tertiaryColor),
                    onPressed: () => Get.back(),
                  ),
                ],
              ),
            ),
            const Divider(color: Colors.grey),
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Padding(
                      padding:
                          const EdgeInsets.only(left: 20, top: 16, bottom: 8),
                      child: Text(
                        'post_view.your_locations'.tr(),
                        style: TextStyle(
                          color: ngoma.tertiaryColor.withValues(alpha: 0.7),
                          fontSize: 14,
                        ),
                      ),
                    ),
                    Obx(() {
                      if (controller.locations.isEmpty) {
                        return Padding(
                          padding: const EdgeInsets.all(16.0),
                          child: Center(
                            child: Text(
                              'post_view.no_location_available'.tr(),
                              style: TextStyle(
                                color:
                                    ngoma.tertiaryColor.withValues(alpha: 0.7),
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
                            context,
                            location,
                            isSelected: isSelected,
                            isDefault: isDefault,
                          );
                        },
                      );
                    }),
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: ElevatedButton.icon(
                        icon: const Icon(Icons.settings, color: Colors.white),
                        label: Text(
                          'post_view.manage_my_locations'.tr(),
                          style: const TextStyle(color: Colors.white),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: ngoma.primaryColor,
                          minimumSize: const Size(double.infinity, 48),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: () {
                          Get.back();
                          Get.toNamed(Routes.LOCALISATIONSETTINGS);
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

  Widget _buildLocationTile(BuildContext context, Location location,
      {bool isSelected = false, bool isDefault = false}) {
    return ListTile(
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: isSelected ? ngoma.primaryColor : Colors.grey[800],
          shape: BoxShape.circle,
        ),
        child: Icon(
          isDefault ? Icons.home : Icons.location_on,
          color: isSelected ? Colors.white : ngoma.tertiaryColor,
          size: 20,
        ),
      ),
      title: Text(
        location.name,
        style: TextStyle(
          color: ngoma.tertiaryColor,
          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
        ),
      ),
      subtitle: Text(
        isDefault
            ? 'post_view.default_address'.tr()
            : 'post_view.touch_to_select'.tr(),
        style: TextStyle(
          color: ngoma.tertiaryColor.withValues(alpha: 0.7),
          fontSize: 12,
        ),
      ),
      trailing: isSelected
          ? Icon(Icons.check_circle, color: ngoma.primaryColor)
          : null,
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

  Widget _buildPublishToOtherStoresCheckbox(BuildContext context) {
    return Obx(() {
      // 🛡️ PROTECTION: Ne pas évaluer si les données ne sont pas encore chargées
      if (!controller.isDataLoaded.value) {
        if (kDebugMode) {
          print(
              '⏳ EditProductView: Données en cours de chargement, checkbox masqué temporairement');
        }
        return const SizedBox.shrink();
      }

      if (kDebugMode) {
        print(
            '🔍 EditProductView: Évaluation conditions checkbox publish to other stores:');
        print('- isDataLoaded: ${controller.isDataLoaded.value}');
        print('- Certifié: ${controller.isAccountCertified.value}');
        print('- Locations chargées: ${controller.locationsLoaded.value}');
        print(
            '- Certification chargée: ${controller.certificationLoaded.value}');
        print('- Nombre de locations: ${controller.locations.length}');
        print('- Locations > 1: ${controller.locations.length > 1}');

        // Vérification détaillée de chaque condition
        final condition1 = controller.isAccountCertified.value;
        final condition2 = controller.locationsLoaded.value;
        final condition3 = controller.locations.length > 1;
        final allConditions = condition1 && condition2 && condition3;

        print('- Condition 1 (Certifié): $condition1');
        print('- Condition 2 (Locations chargées): $condition2');
        print('- Condition 3 (Locations > 1): $condition3');
        print('- TOUTES conditions remplies: $allConditions');
      }

      // ✅ CONDITIONS FINALES: Toutes les données chargées ET conditions métier remplies
      // if (controller.isAccountCertified.value &&
      //     controller.locationsLoaded.value &&
      //     controller.locations.length > 1) {

      //   if (kDebugMode) {
      //     print('✅ EditProductView: 🎉 AFFICHAGE du checkbox publish to other stores!');
      //   }

      //   return Container(
      //     margin: const EdgeInsets.only(bottom: 16),
      //     child: CheckboxListTile(
      //       title: Text(
      //         'Publier dans toutes mes localisations',
      //         style: TextStyle(color: ngoma.tertiaryColor),
      //       ),
      //       subtitle: Text(
      //         'Les modifications seront appliquées dans vos ${controller.locations.length} localisations',
      //         style: TextStyle(
      //           color: ngoma.tertiaryColor.withOpacity(0.7),
      //           fontSize: 12,
      //         ),
      //       ),
      //       value: controller.publishToOtherStores.value,
      //       onChanged: (value) {
      //         if (kDebugMode) {
      //           print('🔄 EditProductView: Changement publishToOtherStores: $value');
      //         }
      //         controller.publishToOtherStores.value = value ?? false;
      //       },
      //       activeColor: ngoma.primaryColor,
      //       checkColor: Colors.white,
      //     ),
      //   );
      // }

      if (kDebugMode) {
        print(
            '❌ EditProductView: Checkbox publish to other stores NON AFFICHÉ - conditions non remplies');
      }

      // Retourner un container vide si les conditions ne sont pas remplies
      return const SizedBox.shrink();
    });
  }

  Widget _buildPriceSection(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CheckboxListTile(
          title: Text(
            'post_view.dont_specify_price'.tr(),
            style: TextStyle(color: ngoma.tertiaryColor),
          ),
          value: controller.hidePrice.value,
          onChanged: controller.hidePrice.call,
          checkColor: ngoma.darkColor,
          activeColor: ngoma.primaryColor,
          side: BorderSide(color: ngoma.primaryColor),
        ),
        if (controller.hidePrice.value) ...[
          const SizedBox(height: 16),
          Text(
            'post_view.choose_option'.tr(),
            style: TextStyle(
                color: ngoma.tertiaryColor, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          _buildPriceTypeSelector(context),
        ] else ...[
          const SizedBox(height: 16),
          _buildTextField(
            context: context,
            controller: controller.priceController!,
            label: 'post_view.price_cfa'.tr(),
            icon: Icons.money,
            keyboardType: TextInputType.number,
            validator: (value) {
              if (!controller.hidePrice.value) {
                if (value == null || value.isEmpty) {
                  return 'post_view.price_required'.tr();
                }
                if (double.tryParse(value) == null) {
                  return 'post_view.enter_valid_number'.tr();
                }
              }
              return null;
            },
          ),
        ],
      ],
    );
  }

  Widget _buildPriceTypeSelector(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey[900],
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: ngoma.primaryColor.withValues(alpha: 0.3)),
      ),
      child: Column(
        children: controller.priceTypeOptions
            .map((option) => Obx(() => RadioListTile<String>(
                  title: Text(
                    option['label']!,
                    style: TextStyle(color: ngoma.tertiaryColor),
                  ),
                  value: option['value']!,
                  groupValue: controller.selectedPriceType.value,
                  onChanged: (value) => controller.setPriceType(value!),
                  activeColor: ngoma.primaryColor,
                  dense: true,
                )))
            .toList(),
      ),
    );
  }

  Widget _buildTextField({
    required BuildContext context,
    required TextEditingController controller,
    required String label,
    required IconData icon,
    int maxLines = 1,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      style: TextStyle(color: ngoma.tertiaryColor),
      decoration: InputDecoration(
        labelText: label,
        labelStyle:
            TextStyle(color: ngoma.tertiaryColor.withValues(alpha: 0.7)),
        prefixIcon: Icon(icon, color: ngoma.primaryColor),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: ngoma.primaryColor),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide:
              BorderSide(color: ngoma.primaryColor.withValues(alpha: 0.3)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: ngoma.primaryColor),
        ),
        filled: true,
        fillColor: Colors.grey[900],
      ),
      maxLines: maxLines,
      keyboardType: keyboardType,
      validator: validator,
    );
  }

  Widget _buildSubmitButton(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: () => controller.updateProduct(),
        style: ElevatedButton.styleFrom(
          backgroundColor: ngoma.primaryColor,
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
        ),
        child: Text(
          'update_button'.tr(),
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
      ),
    );
  }
}
