import 'package:flutter/material.dart';
import 'package:get/get.dart' hide Trans;
import 'package:easy_localization/easy_localization.dart';
import 'package:eachat/app/utils/theme/ngoma_theme.dart';
import '../controllers/cachesettings_controller.dart';

class CachesettingsView extends GetView<CachesettingsController> {
  const CachesettingsView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ngoma.darkColor,
      appBar: AppBar(
        backgroundColor: ngoma.darkColor,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: ngoma.tertiaryColor),
          onPressed: () => Get.back(),
        ),
        title: Text(
          'cache_settings'.tr(),
          style: TextStyle(
            color: ngoma.tertiaryColor,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            _buildHeader(),
            const SizedBox(height: 20),
            _buildCacheInfo(),
            const SizedBox(height: 20),
            _buildCacheActions(),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            ngoma.primaryColor.withValues(alpha: 0.2),
            Colors.transparent,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: ngoma.primaryColor.withValues(alpha: 0.2),
        ),
      ),
      child: Column(
        children: [
          Icon(
            Icons.cleaning_services,
            color: ngoma.primaryColor,
            size: 48,
          ),
          const SizedBox(height: 16),
          Text(
            'cache_management'.tr(),
            style: TextStyle(
              color: ngoma.tertiaryColor,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'manage_optimize_storage'.tr(),
            textAlign: TextAlign.center,
            style: TextStyle(
              color: ngoma.tertiaryColor.withValues(alpha: 0.7),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCacheInfo() {
    return Obx(() => Container(
          margin: const EdgeInsets.symmetric(horizontal: 16),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.grey[850],
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'cache_size'.tr(),
                style: TextStyle(
                  color: ngoma.tertiaryColor,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              _buildCacheItem(
                'image_cache'.tr(),
                controller.imageCacheSize.value,
                Icons.image,
              ),
              const SizedBox(height: 12),
              _buildCacheItem(
                'api_cache'.tr(),
                controller.apiCacheSize.value,
                Icons.cloud_sync,
              ),
              const SizedBox(height: 12),
              _buildCacheItem(
                'user_data_cache'.tr(),
                controller.userDataCacheSize.value,
                Icons.person,
              ),
              const Divider(height: 32, color: Colors.grey),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'total'.tr(),
                    style: TextStyle(
                      color: ngoma.tertiaryColor,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    controller.totalCacheSize.value,
                    style: TextStyle(
                      color: ngoma.primaryColor,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ));
  }

  Widget _buildCacheItem(String label, String size, IconData icon) {
    return Row(
      children: [
        Icon(icon, color: ngoma.primaryColor, size: 20),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              color: ngoma.tertiaryColor,
              fontSize: 14,
            ),
          ),
        ),
        Text(
          size,
          style: TextStyle(
            color: ngoma.tertiaryColor.withValues(alpha: 0.7),
            fontSize: 14,
          ),
        ),
      ],
    );
  }

  Widget _buildCacheActions() {
    return Container(
      margin: const EdgeInsets.all(16),
      child: Column(
        children: [
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: controller.clearImageCache,
              icon: const Icon(Icons.image_not_supported, color: Colors.white),
              label: Text(
                'clear_image_cache'.tr(),
                style: const TextStyle(color: Colors.white),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.orange.shade600,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: controller.clearApiCache,
              icon: const Icon(Icons.cloud_off, color: Colors.white),
              label: Text(
                'clear_api_cache'.tr(),
                style: const TextStyle(color: Colors.white),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blue.shade600,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: Obx(() => ElevatedButton.icon(
                  onPressed: controller.isClearing.value
                      ? null
                      : controller.clearAllCache,
                  icon: controller.isClearing.value
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor:
                                AlwaysStoppedAnimation<Color>(Colors.white),
                          ),
                        )
                      : const Icon(Icons.delete_sweep, color: Colors.white),
                  label: Text(
                    'clear_all_cache'.tr(),
                    style: const TextStyle(color: Colors.white),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red.shade600,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                )),
          ),
        ],
      ),
    );
  }
}
