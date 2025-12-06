import 'package:flutter/material.dart';
import 'package:get/get.dart' hide Trans;
import 'package:easy_localization/easy_localization.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../controllers/lite_map_controller.dart';
import 'package:eachat/app/utils/theme/app_theme_system.dart';

class LiteMapView extends GetView<LiteMapController> {
  const LiteMapView({super.key});

  @override
  Widget build(BuildContext context) {
    return GetBuilder<LiteMapController>(
      builder: (ctrl) => Scaffold(
        appBar: AppBar(
          title: Text(
            context.tr('lite_map_vendor_location'),
            style: context.h3.copyWith(
              color: Colors.black,
              fontWeight: FontWeight.w600,
            ),
          ),
          backgroundColor: context.backgroundColor,
          elevation: 0,
          leading: IconButton(
            icon: Icon(Icons.arrow_back, color: Colors.black),
            onPressed: () => Get.back(),
          ),
        ),
        body: Stack(
          children: [
            // Map view
            GoogleMap(
              initialCameraPosition: ctrl.initialCameraPosition.value,
              onMapCreated: ctrl.onMapCreated,
              mapType: MapType.normal,
              myLocationEnabled: true,
              myLocationButtonEnabled: false,
              compassEnabled: true,
              zoomControlsEnabled: false,
              markers: ctrl.markers.toSet(),
              polylines: ctrl.polylines.toSet(),
              onTap: (position) {
                // Close any open UI on tap of map
                FocusManager.instance.primaryFocus?.unfocus();
              },
            ),

            // Loading indicator
            if (ctrl.isLoading.value)
              Container(
                color: Colors.black.withValues(alpha: 0.3),
                child: Center(
                  child: CircularProgressIndicator(
                    color: AppThemeSystem.primaryColor,
                  ),
                ),
              ),

            // Route info & stop button if route active
            if (ctrl.showRoute.value)
              Positioned(
                top: context.elementSpacing,
                right: context.elementSpacing,
                child: _buildRouteInfo(context, ctrl),
              ),
          ],
        ),
        floatingActionButton: Column(
          mainAxisAlignment: MainAxisAlignment.end,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            // My location button
            FloatingActionButton(
              heroTag: "location_lite",
              backgroundColor: AppThemeSystem.primaryColor,
              onPressed: ctrl.centerOnCurrentLocation,
              child: const Icon(Icons.my_location, color: Colors.white),
            ),

            // Show vendor details button
            SizedBox(height: context.elementSpacing),
            FloatingActionButton(
              heroTag: "vendor_lite",
              backgroundColor: AppThemeSystem.primaryColor,
              onPressed: ctrl.showVendorDetails,
              child: const Icon(Icons.store, color: Colors.white),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRouteInfo(BuildContext context, LiteMapController ctrl) {
    return Card(
      color: Colors.black.withValues(alpha: 0.8),
      shape: RoundedRectangleBorder(
        borderRadius: context.borderRadius(BorderRadiusType.medium),
      ),
      child: Padding(
        padding: EdgeInsets.all(context.elementSpacing * 0.75),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.directions_car,
                    color: AppThemeSystem.primaryColor, size: 20),
                SizedBox(width: context.elementSpacing * 0.5),
                Text(
                  context.tr('lite_map_route'),
                  style: context.subtitle1.copyWith(
                    color: AppThemeSystem.primaryColor,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(width: context.elementSpacing * 0.75),
                GestureDetector(
                  onTap: ctrl.stopRoute,
                  child: Container(
                    padding: EdgeInsets.all(context.elementSpacing * 0.25),
                    decoration: BoxDecoration(
                      color: Colors.red.withValues(alpha: 0.8),
                      borderRadius:
                          context.borderRadius(BorderRadiusType.small),
                    ),
                    child: Icon(
                      Icons.close,
                      color: Colors.white,
                      size: 16,
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: context.elementSpacing * 0.5),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.access_time, color: Colors.white70, size: 16),
                SizedBox(width: context.elementSpacing * 0.25),
                Text(
                  ctrl.routeDuration.value,
                  style: context.body2.copyWith(
                    color: Colors.white,
                  ),
                ),
                SizedBox(width: context.elementSpacing * 0.75),
                Icon(Icons.straighten, color: Colors.white70, size: 16),
                SizedBox(width: context.elementSpacing * 0.25),
                Text(
                  ctrl.routeDistance.value,
                  style: context.body2.copyWith(
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
