import 'package:flutter/material.dart';
import 'package:get/get.dart' hide Trans;
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../controllers/package_controller.dart';
import 'package:eachat/app/utils/theme/app_theme_system.dart';

class PackageView extends GetView<PackageController> {
  const PackageView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppThemeSystem.darkBackgroundColor,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        backgroundColor: AppThemeSystem.darkBackgroundColor,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: AppThemeSystem.whiteColor),
          onPressed: () => Get.back(),
        ),
        title: Text(
          context.tr('package_title'),
          style: context.h5.copyWith(color: AppThemeSystem.whiteColor),
        ),
        centerTitle: true,
      ),
      body: Obx(() {
        if (controller.isLoading.value) {
          return Center(
            child:
                CircularProgressIndicator(color: AppThemeSystem.primaryColor),
          );
        }

        return Column(
          children: [
            _buildCategoryFilter(context),
            Expanded(
              child: ListView.builder(
                padding: EdgeInsets.all(context.horizontalPadding),
                itemCount: controller.filteredPackages.length,
                itemBuilder: (context, index) {
                  final package = controller.filteredPackages[index];
                  return _buildPackageCard(context, package);
                },
              ),
            ),
          ],
        );
      }),
    );
  }

  Widget _buildCategoryFilter(BuildContext context) {
    return SizedBox(
      height: context.buttonHeight,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(horizontal: context.horizontalPadding),
        children: [
          _buildCategoryChip(context, 'all', context.tr('package_filter_all')),
          _buildCategoryChip(
              context, 'storage', context.tr('package_filter_storage')),
          _buildCategoryChip(
              context, 'premium', context.tr('package_filter_premium')),
          _buildCategoryChip(context, 'certification',
              context.tr('package_filter_certification')),
        ],
      ),
    );
  }

  Widget _buildCategoryChip(BuildContext context, String value, String label) {
    return Obx(() => Padding(
          padding: EdgeInsets.only(right: context.elementSpacing),
          child: ChoiceChip(
            label: Text(label),
            selected: controller.selectedCategory.value == value,
            onSelected: (_) => controller.selectCategory(value),
            backgroundColor: AppThemeSystem.darkCardColor,
            selectedColor: AppThemeSystem.primaryColor,
            labelStyle: TextStyle(
              color: controller.selectedCategory.value == value
                  ? Colors.white
                  : AppThemeSystem.whiteColor.withValues(alpha: 0.7),
            ),
          ),
        ));
  }

  Widget _buildPackageCard(BuildContext context, dynamic package) {
    final iconPath = 'assets/icons/${controller.getCategoryIcon(package)}.svg';
    final categoryColor = Color(
      int.parse(controller.getCategoryColor(package).replaceFirst('#', '0xff')),
    );

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8),
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      color: AppThemeSystem.darkCardColor,
      child: InkWell(
        onTap: () => controller.onPackageSelected(package),
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: categoryColor.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: SvgPicture.asset(
                                iconPath,
                                width: 24,
                                height: 24,
                                colorFilter: ColorFilter.mode(
                                  categoryColor,
                                  BlendMode.srcIn,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    package.name,
                                    style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                      color: AppThemeSystem.whiteColor,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${package.nbrDay} ${context.tr('package_days')}',
                                    style: TextStyle(
                                      fontSize: 14,
                                      color: AppThemeSystem.whiteColor
                                          .withValues(alpha: 0.7),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: AppThemeSystem.primaryColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: AppThemeSystem.primaryColor),
                    ),
                    child: Text(
                      '${package.price} FCFA',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppThemeSystem.primaryColor,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                package.summary,
                style: TextStyle(
                  fontSize: 14,
                  color: AppThemeSystem.whiteColor.withValues(alpha: 0.8),
                ),
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
              if (package.isStorage && package.storage > 0) ...[
                const SizedBox(height: 12),
                LinearProgressIndicator(
                  value: package.storage / 1000,
                  backgroundColor: Colors.grey[700],
                  valueColor: AlwaysStoppedAnimation<Color>(categoryColor),
                ),
                const SizedBox(height: 4),
                Text(
                  '${package.storage} ${context.tr('package_storage_mb')}',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppThemeSystem.whiteColor.withValues(alpha: 0.7),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
