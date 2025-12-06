import 'package:flutter/material.dart';
import 'package:get/get.dart' hide Trans;
import 'package:easy_localization/easy_localization.dart';
import '../controllers/devicesconnected_controller.dart';
import 'package:eachat/app/utils/theme/ngoma_theme.dart';

class DevicesconnectedView extends GetView<DevicesconnectedController> {
  const DevicesconnectedView({super.key});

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
          'connected_devices'.tr(),
          style: TextStyle(
            color: ngoma.tertiaryColor,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
      ),
      body: Obx(() {
        if (controller.isLoading.value) {
          return Center(
            child: CircularProgressIndicator(color: ngoma.primaryColor),
          );
        }

        return RefreshIndicator(
          color: ngoma.primaryColor,
          onRefresh: controller.loadDevices,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _buildHeader(),
              const SizedBox(height: 24),
              ...controller.devices.map(_buildDeviceCard),
            ],
          ),
        );
      }),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            ngoma.primaryColor.withValues(alpha: 0.2),
            ngoma.primaryColor.withValues(alpha: 0.1),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: ngoma.primaryColor.withValues(alpha: 0.3)),
      ),
      child: Column(
        children: [
          Icon(Icons.devices, color: ngoma.primaryColor, size: 48),
          const SizedBox(height: 16),
          Text(
            'manage_devices'.tr(),
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: ngoma.tertiaryColor,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            'devices_manage_description'.tr(),
            style: TextStyle(
              fontSize: 16,
              color: ngoma.tertiaryColor.withValues(alpha: 0.7),
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildDeviceCard(Map<String, dynamic> device) {
    final bool isCurrentDevice = device['is_current'];

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      color: Colors.grey[850],
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: isCurrentDevice
              ? ngoma.primaryColor.withValues(alpha: 0.3)
              : Colors.transparent,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  controller.getPlatformIcon(device['platform']),
                  color: ngoma.primaryColor,
                  size: 32,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              '${device['device_brand']} ${device['device_model']}',
                              style: TextStyle(
                                color: ngoma.tertiaryColor,
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          if (isCurrentDevice)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color:
                                    ngoma.primaryColor.withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                'current_device'.tr(),
                                style: TextStyle(
                                  color: ngoma.primaryColor,
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${device['platform']} • ${device['os_version']}',
                        style: TextStyle(
                          color: ngoma.tertiaryColor.withValues(alpha: 0.7),
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _buildInfoRow(
              Icons.location_on,
              device['location'] != null
                  ? device['location']['name']
                  : 'devices_unknown_location'.tr(),
            ),
            const SizedBox(height: 8),
            _buildInfoRow(Icons.access_time,
                '${'last_activity'.tr()}: ${controller.getLastActiveText(device['last_login'])}'),
            if (!isCurrentDevice)
              Padding(
                padding: const EdgeInsets.only(top: 16),
                child: Obx(() => ElevatedButton.icon(
                      onPressed: controller.isRevoking.value
                          ? null
                          : () => controller.revokeAccess(device['id']),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red.withValues(alpha: 0.2),
                        foregroundColor: Colors.red,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      icon: const Icon(Icons.logout),
                      label: controller.isRevoking.value
                          ? const CircularProgressIndicator(color: Colors.red)
                          : Text(
                              'disconnect_device'.tr(),
                              style:
                                  const TextStyle(fontWeight: FontWeight.bold),
                            ),
                    )),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, size: 16, color: ngoma.tertiaryColor.withValues(alpha: 0.7)),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              color: ngoma.tertiaryColor.withValues(alpha: 0.7),
              fontSize: 14,
            ),
          ),
        ),
      ],
    );
  }
}
