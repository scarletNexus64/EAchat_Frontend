import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart' hide Trans;
import 'package:easy_localization/easy_localization.dart';
import 'package:eachat/app/modules/index/controllers/home_controller.dart';
import 'package:eachat/app/modules/tag/controllers/tag_controller.dart';
import 'package:eachat/app/utils/theme/app_theme_system.dart';
import 'package:eachat/app/utils/translation_helper.dart';

class TagView extends GetView<TagController> {
  const TagView({super.key});

  @override
  Widget build(BuildContext context) {
    // Ajouter ce log pour déboguer
    if (kDebugMode) {
      print(
          '🏷️ TagView build - Nombre de catégories: ${controller.parentCategories.length}');
    }
    return Scaffold(
      backgroundColor: context.backgroundColor,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: context.backgroundColor,
        title: Row(
          children: [
            Text(
              controller.preferencesTitle,
              style: context.textStyle(
                FontSizeType.h5,
                color: context.primaryTextColor,
                fontWeight: FontWeight.bold,
                shadows: [],
              ),
            ),
          ],
        ),
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back,
            color: context.primaryTextColor,
          ),
          onPressed: () {
            Navigator.of(context).pop();
          },
        ),
      ),
      body: Obx(() {
        if (controller.isLoading.value) {
          return const _LoadingIndicator();
        } else if (controller.hasError.value) {
          return _buildErrorState(context);
        } else {
          return _buildBody(context);
        }
      }),
      floatingActionButton: Obx(() => AnimatedOpacity(
            opacity: controller.isLoading.value ? 0 : 1,
            duration: const Duration(milliseconds: 300),
            child: FloatingActionButton.extended(
              onPressed: controller.onContinue,
              backgroundColor: AppThemeSystem.primaryColor,
              elevation: context.elevation(ElevationType.medium),
              label: Row(
                children: [
                  Text(
                    controller.continueText,
                    style: context.textStyle(
                      FontSizeType.button,
                      color: AppThemeSystem.whiteColor,
                      fontWeight: FontWeight.bold,
                      shadows: [],
                    ),
                  ),
                  SizedBox(width: context.elementSpacing * 0.5),
                  Icon(
                    Icons.arrow_forward,
                    color: AppThemeSystem.whiteColor,
                    size: context.deviceType == DeviceType.largeTablet
                        ? 24
                        : null,
                  ),
                ],
              ),
            ),
          )),
    );
  }

  Widget _buildBody(BuildContext context) {
    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.all(
              context.deviceType == DeviceType.largeTablet
                  ? 24.0
                  : (context.isTabletOrLarger ? 20.0 : 16.0),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  controller.selectInterests,
                  style: context.textStyle(
                    FontSizeType.h4,
                    color: context.primaryTextColor,
                    fontWeight: FontWeight.w600,
                    shadows: [],
                  ),
                ),
                SizedBox(height: context.elementSpacing * 0.5),
                Text(
                  controller.selectDescription,
                  style: context.textStyle(
                    FontSizeType.body1,
                    color: context.secondaryTextColor,
                    shadows: [],
                  ),
                ),
                SizedBox(height: context.sectionSpacing),
              ],
            ),
          ),
        ),
        SliverPadding(
          padding: EdgeInsets.symmetric(
            horizontal: context.deviceType == DeviceType.largeTablet
                ? 24.0
                : (context.isTabletOrLarger ? 20.0 : 16.0),
          ),
          sliver: Obx(() => SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, index) => _buildCategoryCard(
                    context,
                    controller.parentCategories[index],
                    index,
                  ),
                  childCount: controller.parentCategories.length,
                ),
              )),
        ),
        const SliverPadding(padding: EdgeInsets.only(bottom: 80)),
      ],
    );
  }

  Widget _buildCategoryCard(BuildContext context, dynamic category, int index) {
    return Obx(() {
      final isExpanded = controller.expandedCategoryId.value == category.id;

      return AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: EdgeInsets.only(
          bottom: context.deviceType == DeviceType.largeTablet ? 20 : 16,
        ),
        child: Card(
          color: context.surfaceColor,
          elevation: isExpanded
              ? context.elevation(ElevationType.high)
              : context.elevation(ElevationType.low),
          shadowColor: AppThemeSystem.primaryColor.withValues(alpha: 0.3),
          shape: RoundedRectangleBorder(
            borderRadius: context.borderRadius(BorderRadiusType.large),
            side: BorderSide(
              color:
                  isExpanded ? AppThemeSystem.primaryColor : Colors.transparent,
              width: isExpanded ? 2 : 0,
            ),
          ),
          child: Column(
            children: [
              _buildCategoryHeader(context, category, isExpanded),
              _buildSubcategoriesList(
                context,
                category,
                controller.getSubcategoriesForCategory(category.id),
                isExpanded,
              ),
            ],
          ),
        ),
      );
    });
  }

  Widget _buildCategoryHeader(
      BuildContext context, dynamic category, bool isExpanded) {
    return InkWell(
      onTap: () => controller.toggleExpansion(category.id),
      borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: context.deviceType == DeviceType.largeTablet ? 24 : 20,
          vertical: context.deviceType == DeviceType.largeTablet ? 20 : 18,
        ),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppThemeSystem.getBorderRadius(
                context, BorderRadiusType.large)),
            bottom: isExpanded
                ? Radius.zero
                : Radius.circular(AppThemeSystem.getBorderRadius(
                    context, BorderRadiusType.large)),
          ),
          color: context.surfaceColor,
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                TranslationHelper.getCategoryDisplayName(category),
                style: context.textStyle(
                  FontSizeType.h5,
                  fontWeight: FontWeight.bold,
                  color: context.primaryTextColor,
                  shadows: [],
                ),
              ),
            ),
            Obx(() {
              final selectedCount =
                  controller.selectedSubcategoriesMap[category.id]?.length ?? 0;
              return selectedCount > 0
                  ? Container(
                      margin: EdgeInsets.only(
                        right: context.deviceType == DeviceType.largeTablet
                            ? 14
                            : 12,
                      ),
                      padding: EdgeInsets.symmetric(
                        horizontal: context.deviceType == DeviceType.largeTablet
                            ? 14
                            : 12,
                        vertical: context.deviceType == DeviceType.largeTablet
                            ? 7
                            : 6,
                      ),
                      decoration: BoxDecoration(
                        color:
                            AppThemeSystem.primaryColor.withValues(alpha: 0.2),
                        borderRadius:
                            context.borderRadius(BorderRadiusType.circular),
                        border: Border.all(
                          color: AppThemeSystem.primaryColor,
                          width: 1,
                        ),
                      ),
                      child: Text(
                        '$selectedCount',
                        style: context.textStyle(
                          FontSizeType.caption,
                          color: AppThemeSystem.primaryColor,
                          fontWeight: FontWeight.w700,
                          shadows: [],
                        ),
                      ),
                    )
                  : const SizedBox();
            }),
            Container(
              padding: EdgeInsets.all(
                context.deviceType == DeviceType.largeTablet ? 5 : 4,
              ),
              decoration: BoxDecoration(
                color: isExpanded
                    ? AppThemeSystem.primaryColor.withValues(alpha: 0.2)
                    : Colors.transparent,
                shape: BoxShape.circle,
              ),
              child: Icon(
                isExpanded
                    ? Icons.keyboard_arrow_up
                    : Icons.keyboard_arrow_down,
                color: isExpanded
                    ? AppThemeSystem.primaryColor
                    : context.secondaryTextColor,
                size: context.deviceType == DeviceType.largeTablet ? 26 : 22,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSubcategoriesList(BuildContext context, dynamic category,
      List<dynamic> subcategories, bool isExpanded) {
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(16)),
      child: AnimatedCrossFade(
        firstChild: Container(),
        secondChild: Container(
          padding: EdgeInsets.symmetric(
            horizontal: context.deviceType == DeviceType.largeTablet ? 20 : 16,
            vertical: context.deviceType == DeviceType.largeTablet ? 14 : 12,
          ),
          decoration: BoxDecoration(
            color: context.surfaceColor,
            border: Border(
              top: BorderSide(
                color: context.borderColor,
                width: 1,
              ),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                height: context.deviceType == DeviceType.largeTablet ? 6 : 4,
              ),
              Wrap(
                spacing: context.deviceType == DeviceType.largeTablet ? 12 : 10,
                runSpacing:
                    context.deviceType == DeviceType.largeTablet ? 12 : 10,
                children: subcategories.map((subcategory) {
                  // CORRECTION: Utiliser parentId au lieu de category?.id
                  final parentCategoryId = subcategory.parentId;

                  return Obx(() {
                    final isSelected = controller
                            .selectedSubcategoriesMap[parentCategoryId]
                            ?.contains(subcategory.id) ??
                        false;

                    return _buildFilterChip(
                      context: context,
                      subcategory: subcategory,
                      isSelected: isSelected,
                      onSelected: (selected) =>
                          controller.toggleSubcategorySelection(
                              parentCategoryId, subcategory.id),
                    );
                  });
                }).toList(),
              ),
              SizedBox(
                height: context.deviceType == DeviceType.largeTablet ? 6 : 4,
              ),
            ],
          ),
        ),
        crossFadeState:
            isExpanded ? CrossFadeState.showSecond : CrossFadeState.showFirst,
        duration: const Duration(milliseconds: 300),
      ),
    );
  }

  Widget _buildFilterChip({
    required BuildContext context,
    required dynamic subcategory,
    required bool isSelected,
    required Function(bool) onSelected,
  }) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      child: FilterChip(
        label: Text(TranslationHelper.getSubcategoryDisplayName(subcategory)),
        selected: isSelected,
        onSelected: (selected) {
          // Call the original onSelected function first
          onSelected(selected);

          // Optimized synchronization - only update when necessary
          if (selected) {
            try {
              // Only update HomeController if subcategory is selected and controller exists
              if (Get.isRegistered<HomeController>()) {
                final homeController = Get.find<HomeController>();

                // Log to debug
                if (kDebugMode) {
                  print(
                      '🔄 TagView: Subcategory ${subcategory.id} selected, notifying HomeController');
                }

                // Immediate synchronization without delay
                if (homeController.isControllerDisposed == false) {
                  homeController.selectSubcategory(subcategory.id);
                }
              }
            } catch (e) {
              if (kDebugMode) {
                print('❌ TagView: Error notifying HomeController: $e');
              }
            }
          }
        },
        selectedColor: AppThemeSystem.primaryColor.withValues(alpha: 0.15),
        backgroundColor: context.surfaceColor,
        checkmarkColor: AppThemeSystem.primaryColor,
        labelStyle: context.textStyle(
          context.deviceType == DeviceType.largeTablet
              ? FontSizeType.body2
              : FontSizeType.caption,
          color: isSelected
              ? AppThemeSystem.primaryColor
              : context.primaryTextColor,
          fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
          shadows: [],
        ),
        padding: EdgeInsets.symmetric(
          horizontal: context.deviceType == DeviceType.largeTablet ? 14 : 12,
          vertical: context.deviceType == DeviceType.largeTablet ? 8 : 7,
        ),
        elevation: isSelected ? 2 : 0,
        shadowColor: isSelected
            ? AppThemeSystem.primaryColor.withValues(alpha: 0.3)
            : Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: context.borderRadius(BorderRadiusType.circular),
          side: BorderSide(
            color:
                isSelected ? AppThemeSystem.primaryColor : context.borderColor,
            width: isSelected ? 1.5 : 1,
          ),
        ),
      ),
    );
  }
}

class _LoadingIndicator extends GetView<TagController> {
  const _LoadingIndicator();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: context.surfaceColor.withValues(alpha: 0.1),
              borderRadius: context.borderRadius(BorderRadiusType.large),
            ),
            child: CircularProgressIndicator(
              valueColor:
                  AlwaysStoppedAnimation<Color>(AppThemeSystem.primaryColor),
              strokeWidth: 3,
            ),
          ),
          const SizedBox(height: 20),
          Text(
            controller.loadingPreferences,
            style: context.textStyle(
              FontSizeType.body1,
              color: context.primaryTextColor,
              fontWeight: FontWeight.w500,
              shadows: [],
            ),
          ),
        ],
      ),
    );
  }
}

Widget _buildErrorState(BuildContext context) {
  final controller = Get.find<TagController>();
  return Center(
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(
          Icons.error_outline,
          size: context.deviceType == DeviceType.largeTablet ? 72 : 64,
          color: context.secondaryTextColor,
        ),
        SizedBox(height: context.sectionSpacing * 0.5),
        Text(
          'connection_error'.tr(),
          style: context.textStyle(
            FontSizeType.h5,
            color: context.primaryTextColor,
            fontWeight: FontWeight.w500,
            shadows: [],
          ),
        ),
        SizedBox(height: context.elementSpacing * 0.5),
        Text(
          'connection_error_message'.tr(),
          style: context.textStyle(
            FontSizeType.body2,
            color: context.secondaryTextColor,
            shadows: [],
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 24),
        Obx(() => ElevatedButton.icon(
              onPressed: controller.isLoading.value
                  ? null
                  : () => controller.reloadData(),
              icon: controller.isLoading.value
                  ? SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    )
                  : Icon(Icons.refresh),
              label: Text('reload'.tr()),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppThemeSystem.primaryColor,
                foregroundColor: AppThemeSystem.whiteColor,
                padding: EdgeInsets.symmetric(
                  horizontal: context.horizontalPadding,
                  vertical: context.verticalPadding * 0.75,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: context.borderRadius(BorderRadiusType.medium),
                ),
              ),
            )),
      ],
    ),
  );
}
