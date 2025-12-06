// lib/app/modules/image_search/views/image_search_view.dart

import 'package:flutter/material.dart';
import 'package:get/get.dart' hide Trans;
import 'package:easy_localization/easy_localization.dart';
import 'package:eachat/app/modules/image_search/controllers/image_search_controller.dart';
import 'package:eachat/app/utils/theme/app_theme_system.dart';
import 'package:eachat/app/utils/widgets/product_card.dart';

class ImageSearchView extends GetView<ImageSearchController> {
  const ImageSearchView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.backgroundColor,
      appBar: AppBar(
        title: Text(
          context.tr('image_search_title'),
          style: context.h4.copyWith(color: context.primaryTextColor),
        ),
        backgroundColor: context.surfaceColor,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: context.primaryTextColor),
          onPressed: () => Get.back(),
        ),
        actions: [
          Obx(() => controller.selectedImage.value != null
              ? IconButton(
                  icon: Icon(Icons.refresh, color: context.primaryTextColor),
                  onPressed: controller.resetSearch,
                )
              : const SizedBox()),
        ],
      ),
      body: Obx(() {
        if (controller.isProcessingImage.value) {
          return _buildProcessingUI(context);
        }

        if (controller.selectedImage.value == null) {
          return _buildInitialUI(context);
        }

        if (controller.isLoading.value) {
          return _buildLoadingUI(context);
        }

        if (controller.errorMessage.value.isNotEmpty) {
          return _buildErrorUI(context);
        }

        if (controller.relatedProducts.isEmpty) {
          return _buildNoResultsUI(context);
        }

        return _buildResultsUI(context);
      }),
    );
  }

  // Interface initiale - avant la sélection d'une image
  Widget _buildInitialUI(BuildContext context) {
    return Center(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: context.horizontalPadding),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.search,
              size: context.deviceType == DeviceType.mobile ? 80 : 100,
              color: AppThemeSystem.primaryColor.withValues(alpha: 0.7),
            ),
            SizedBox(height: context.elementSpacing),
            Text(
              context.tr('search_similar_products'),
              style: context.h4.copyWith(
                color: context.primaryTextColor,
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: context.elementSpacing / 2),
            Text(
              context.tr('take_photo_description'),
              style: context.body1.copyWith(
                color: context.secondaryTextColor,
              ),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: context.sectionSpacing),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _buildActionButton(
                  context,
                  icon: Icons.photo_library,
                  label: context.tr('gallery'),
                  onTap: controller.pickImageFromGallery,
                ),
                SizedBox(width: context.elementSpacing * 1.5),
                _buildActionButton(
                  context,
                  icon: Icons.camera_alt,
                  label: context.tr('camera'),
                  onTap: controller.takePhoto,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // Bouton d'action pour la sélection d'image ou prise de photo
  Widget _buildActionButton(
    BuildContext context, {
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    final buttonSize = context.deviceType == DeviceType.mobile ? 64.0 : 80.0;
    final iconSize = context.deviceType == DeviceType.mobile ? 32.0 : 40.0;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(buttonSize / 2),
      child: Column(
        children: [
          Container(
            width: buttonSize,
            height: buttonSize,
            decoration: BoxDecoration(
              color: AppThemeSystem.primaryColor.withValues(alpha: 0.15),
              shape: BoxShape.circle,
              border: Border.all(
                color: AppThemeSystem.primaryColor.withValues(alpha: 0.3),
                width: 1,
              ),
            ),
            child: Icon(
              icon,
              color: AppThemeSystem.primaryColor,
              size: iconSize,
            ),
          ),
          SizedBox(height: context.elementSpacing / 2),
          Text(
            label,
            style: context.subtitle2.copyWith(
              color: context.primaryTextColor,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  // Interface de traitement de l'image
  Widget _buildProcessingUI(BuildContext context) {
    final imageSize = context.deviceType == DeviceType.mobile ? 200.0 : 250.0;

    return Center(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: context.horizontalPadding),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (controller.selectedImage.value != null)
              ClipRRect(
                borderRadius: context.borderRadius(BorderRadiusType.medium),
                child: Image.file(
                  controller.selectedImage.value!,
                  width: imageSize,
                  height: imageSize,
                  fit: BoxFit.cover,
                ),
              ),
            SizedBox(height: context.sectionSpacing),
            CircularProgressIndicator(color: AppThemeSystem.primaryColor),
            SizedBox(height: context.elementSpacing),
            Text(
              context.tr('analyzing_image'),
              style: context.body1.copyWith(color: context.primaryTextColor),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  // Interface de chargement
  Widget _buildLoadingUI(BuildContext context) {
    return Center(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: context.horizontalPadding),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(color: AppThemeSystem.primaryColor),
            SizedBox(height: context.elementSpacing),
            Text(
              context.tr('searching_similar_products'),
              style: context.body1.copyWith(color: context.primaryTextColor),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  // Interface d'erreur
  Widget _buildErrorUI(BuildContext context) {
    return Center(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: context.horizontalPadding),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.error_outline,
              size: context.deviceType == DeviceType.mobile ? 80 : 100,
              color: AppThemeSystem.errorColor,
            ),
            SizedBox(height: context.elementSpacing),
            Text(
              controller.errorMessage.value,
              style: context.body1.copyWith(color: context.primaryTextColor),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: context.sectionSpacing),
            SizedBox(
              height: context.buttonHeight,
              child: ElevatedButton(
                onPressed: controller.resetSearch,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppThemeSystem.primaryColor,
                  shape: RoundedRectangleBorder(
                    borderRadius: context.borderRadius(BorderRadiusType.medium),
                  ),
                ),
                child: Text(
                  context.tr('retry'),
                  style: context.button.copyWith(color: Colors.white),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Interface sans résultats
  Widget _buildNoResultsUI(BuildContext context) {
    return Center(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: context.horizontalPadding),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.search_off,
              size: context.deviceType == DeviceType.mobile ? 80 : 100,
              color: AppThemeSystem.warningColor,
            ),
            SizedBox(height: context.elementSpacing),
            Text(
              context.tr('no_similar_products_found'),
              style: context.h4.copyWith(
                color: context.primaryTextColor,
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: context.elementSpacing / 2),
            Text(
              context.tr('try_another_image'),
              style: context.body1.copyWith(
                color: context.secondaryTextColor,
              ),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: context.sectionSpacing),
            SizedBox(
              height: context.buttonHeight,
              child: ElevatedButton(
                onPressed: controller.resetSearch,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppThemeSystem.primaryColor,
                  shape: RoundedRectangleBorder(
                    borderRadius: context.borderRadius(BorderRadiusType.medium),
                  ),
                ),
                child: Text(
                  context.tr('new_search'),
                  style: context.button.copyWith(color: Colors.white),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Interface des résultats
  Widget _buildResultsUI(BuildContext context) {
    final crossAxisCount = context.deviceType == DeviceType.mobile
        ? 2
        : context.deviceType == DeviceType.tablet
            ? 3
            : 4;
    final imageSize = context.deviceType == DeviceType.mobile ? 80.0 : 100.0;

    return Column(
      children: [
        Container(
          padding: EdgeInsets.all(context.horizontalPadding),
          color: context.surfaceColor,
          child: Row(
            children: [
              ClipRRect(
                borderRadius: context.borderRadius(BorderRadiusType.medium),
                child: Image.file(
                  controller.selectedImage.value!,
                  width: imageSize,
                  height: imageSize,
                  fit: BoxFit.cover,
                ),
              ),
              SizedBox(width: context.elementSpacing),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.tr('similar_products'),
                      style: context.h5.copyWith(
                        color: context.primaryTextColor,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: context.elementSpacing / 4),
                    Text(
                      context.tr('results_found').replaceAll(
                          '@count', '${controller.relatedProducts.length}'),
                      style: context.caption.copyWith(
                        color: context.secondaryTextColor,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: GridView.builder(
            padding: EdgeInsets.all(context.horizontalPadding),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: crossAxisCount,
              childAspectRatio: 0.7,
              mainAxisSpacing: context.elementSpacing,
              crossAxisSpacing: context.elementSpacing,
            ),
            itemCount: controller.relatedProducts.length,
            itemBuilder: (context, index) => ProductCard(
              product: controller.relatedProducts[index],
              onTap: () => controller
                  .navigateToProductDetail(controller.relatedProducts[index]),
              showDistance: false,
              showCertification: true,
              showFavorite: false,
              size: context.deviceType == DeviceType.mobile
                  ? ProductCardSize.small
                  : ProductCardSize.medium,
            ),
          ),
        ),
      ],
    );
  }
}
