import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart' hide Trans;
import 'package:easy_localization/easy_localization.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';
import 'package:eachat/app/data/storage/temp_storage_service.dart';
import 'package:eachat/app/routes/app_pages.dart';
import 'dart:math' as math;
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:eachat/app/utils/theme/app_theme_system.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:eachat/app/data/services/profile_service.dart';
import 'package:eachat/app/data/services/app_lifecycle_service.dart';

class VendorData {
  final String id;
  final String name;
  final String category;
  final LatLng location;
  final String? imageUrl;

  VendorData({
    required this.id,
    required this.name,
    required this.category,
    required this.location,
    this.imageUrl,
  });
}

class LiteMapController extends GetxController {
  // Map controller
  Rx<GoogleMapController?> mapController = Rx<GoogleMapController?>(null);

  // State
  final isLoading = true.obs;
  final showRoute = false.obs;
  final isLoadingRoute = false.obs;
  final routeDistance = ''.obs;
  final routeDuration = ''.obs;

  // Vendor data
  String vendorId = '0';
  String vendorName = 'Vendeur';
  String vendorCategory = 'Produit';
  String? vendorImageUrl;
  LatLng? vendorLocation;

  // Current location
  LatLng currentLocation = LatLng(3.848, 11.502); // Yaoundé default

  // Markers & Polylines
  final markers = <Marker>{}.obs;
  final polylines = <Polyline>{}.obs;

  // Camera position
  final initialCameraPosition = CameraPosition(
    target: LatLng(3.848, 11.502),
    zoom: 14.0,
  ).obs;

  // Services
  final _tempStorage = Get.find<TempStorageService>();
  late final AppLifecycleService _lifecycleService;

  @override
  void onInit() {
    super.onInit();

    if (kDebugMode) {
      print('📍 LiteMapController.onInit() démarré');
    }

    // Initialize lifecycle service
    _lifecycleService = Get.find<AppLifecycleService>();

    // Parse arguments
    if (Get.arguments != null && Get.arguments is Map<String, dynamic>) {
      final args = Get.arguments as Map<String, dynamic>;

      if (kDebugMode) {
        print('📍 Arguments reçus: $args');
      }

      // Extract vendor location
      try {
        final double lat = args['latitude'] is double
            ? args['latitude']
            : double.parse(args['latitude'].toString());

        final double lng = args['longitude'] is double
            ? args['longitude']
            : double.parse(args['longitude'].toString());

        // Set vendor data
        vendorId = args['userId']?.toString() ?? '0';
        vendorName = args['vendorName']?.toString() ?? 'Vendeur';
        vendorCategory = args['productName']?.toString() ?? 'Produit';
        vendorImageUrl = args['imageUrl']?.toString();
        vendorLocation = LatLng(lat, lng);

        if (kDebugMode) {
          print('📍 Données du vendeur extraites: $vendorName à $lat, $lng');
        }
      } catch (e) {
        if (kDebugMode) {
          print('📍 Erreur lors de l\'extraction des coordonnées: $e');
        }
      }
    } else {
      if (kDebugMode) {
        print('📍 Pas d\'arguments reçus');
      }
    }

    _loadInitialData();

    // Restore state if needed
    _restoreStateIfNeeded();
  }

  void _loadInitialData() async {
    try {
      // Get current location first
      await getCurrentLocation();

      // If no vendor data, show error
      if (vendorLocation == null) {
        Get.snackbar(
          'error'.tr(),
          'map.vendor_info_failed'.tr(),
          backgroundColor: Colors.red,
          colorText: Colors.white,
        );
        return;
      }

      // Add markers
      _addCurrentLocationMarker();
      _addVendorMarker();

      // If map is already created, fit markers immediately
      if (mapController.value != null) {
        Future.delayed(const Duration(milliseconds: 800), () {
          _fitMarkersOnMap();
        });
      }
    } catch (e) {
      if (kDebugMode) {
        print('📍 Erreur dans _loadInitialData: $e');
      }
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> getCurrentLocation() async {
    try {
      // Check location permission
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          Get.snackbar('error'.tr(), 'map.location_permission_denied'.tr());
          return;
        }
      }

      // Get current position
      Position position = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.high);

      currentLocation = LatLng(position.latitude, position.longitude);

      if (kDebugMode) {
        print(
            '📍 Position actuelle: ${position.latitude}, ${position.longitude}');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error getting current location: $e');
      }
      Get.snackbar('error'.tr(), 'map.location_current_failed'.tr());
    }
  }

  void _addCurrentLocationMarker() {
    final markerId = MarkerId('current_location');

    final marker = Marker(
      markerId: markerId,
      position: currentLocation,
      infoWindow: InfoWindow(title: 'current_position'.tr()),
      icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueBlue),
      zIndex: 2,
    );

    markers.add(marker);
    update();
  }

  void _addVendorMarker() {
    if (vendorLocation == null) return;

    final markerId = MarkerId('vendor_$vendorId');

    final marker = Marker(
      markerId: markerId,
      position: vendorLocation!,
      infoWindow: InfoWindow(
        title: vendorName,
        snippet: vendorCategory,
      ),
      icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed),
      onTap: () => showVendorDetails(),
    );

    markers.add(marker);
    update();
  }

  void _fitMarkersOnMap() {
    if (mapController.value == null || markers.isEmpty) {
      if (kDebugMode) {
        print(
            '📍 Cannot fit markers: controller=${mapController.value != null}, markers=${markers.length}');
      }
      return;
    }

    if (kDebugMode) {
      print('📍 Fitting ${markers.length} markers on map');
    }

    // If only one marker, just center on it
    if (markers.length == 1) {
      final marker = markers.first;
      mapController.value!.animateCamera(
        CameraUpdate.newCameraPosition(
          CameraPosition(
            target: marker.position,
            zoom: 15.0,
          ),
        ),
      );
      return;
    }

    // Create bounds from markers
    double minLat = 90.0;
    double maxLat = -90.0;
    double minLng = 180.0;
    double maxLng = -180.0;

    for (var marker in markers) {
      if (marker.position.latitude < minLat) minLat = marker.position.latitude;
      if (marker.position.latitude > maxLat) maxLat = marker.position.latitude;
      if (marker.position.longitude < minLng) {
        minLng = marker.position.longitude;
      }
      if (marker.position.longitude > maxLng) {
        maxLng = marker.position.longitude;
      }
    }

    // Add some padding to ensure markers are not at the edge
    final latPadding = (maxLat - minLat) * 0.1; // 10% padding
    final lngPadding = (maxLng - minLng) * 0.1; // 10% padding

    minLat -= latPadding;
    maxLat += latPadding;
    minLng -= lngPadding;
    maxLng += lngPadding;

    if (kDebugMode) {
      print('📍 Bounds: SW($minLat, $minLng) NE($maxLat, $maxLng)');
    }

    // Animate camera to show all markers with adequate padding
    try {
      mapController.value!.animateCamera(
        CameraUpdate.newLatLngBounds(
          LatLngBounds(
            southwest: LatLng(minLat, minLng),
            northeast: LatLng(maxLat, maxLng),
          ),
          150.0, // Sufficient padding around the bounds
        ),
      );

      if (kDebugMode) {
        print('📍 Camera animation started successfully');
      }
    } catch (e) {
      if (kDebugMode) {
        print('📍 Error animating camera: $e');
      }
    }
  }

  // Called when map is created
  void onMapCreated(GoogleMapController controller) {
    if (kDebugMode) {
      print('📍 onMapCreated() démarré');
    }

    mapController.value = controller;
    applyMapStyle();

    // Fit markers on map once everything is ready
    if (vendorLocation != null && markers.isNotEmpty) {
      Future.delayed(const Duration(milliseconds: 1000), () {
        _fitMarkersOnMap();
      });
    }
  }

  // Apply dark theme to map
  Future<void> applyMapStyle() async {
    if (mapController.value == null) return;

    try {
      String style = '''
        [
          {
            "elementType": "geometry",
            "stylers": [
              {
                "color": "#212121"
              }
            ]
          },
          {
            "elementType": "labels.icon",
            "stylers": [
              {
                "visibility": "off"
              }
            ]
          },
          {
            "elementType": "labels.text.fill",
            "stylers": [
              {
                "color": "#757575"
              }
            ]
          },
          {
            "elementType": "labels.text.stroke",
            "stylers": [
              {
                "color": "#212121"
              }
            ]
          },
          {
            "featureType": "administrative",
            "elementType": "geometry",
            "stylers": [
              {
                "color": "#757575"
              }
            ]
          },
          {
            "featureType": "administrative.country",
            "elementType": "labels.text.fill",
            "stylers": [
              {
                "color": "#9e9e9e"
              }
            ]
          },
          {
            "featureType": "administrative.land_parcel",
            "stylers": [
              {
                "visibility": "off"
              }
            ]
          },
          {
            "featureType": "administrative.locality",
            "elementType": "labels.text.fill",
            "stylers": [
              {
                "color": "#bdbdbd"
              }
            ]
          },
          {
            "featureType": "poi",
            "elementType": "labels.text.fill",
            "stylers": [
              {
                "color": "#757575"
              }
            ]
          },
          {
            "featureType": "poi.park",
            "elementType": "geometry",
            "stylers": [
              {
                "color": "#181818"
              }
            ]
          },
          {
            "featureType": "poi.park",
            "elementType": "labels.text.fill",
            "stylers": [
              {
                "color": "#616161"
              }
            ]
          },
          {
            "featureType": "poi.park",
            "elementType": "labels.text.stroke",
            "stylers": [
              {
                "color": "#1b1b1b"
              }
            ]
          },
          {
            "featureType": "road",
            "elementType": "geometry.fill",
            "stylers": [
              {
                "color": "#2c2c2c"
              }
            ]
          },
          {
            "featureType": "road",
            "elementType": "labels.text.fill",
            "stylers": [
              {
                "color": "#8a8a8a"
              }
            ]
          },
          {
            "featureType": "road.arterial",
            "elementType": "geometry",
            "stylers": [
              {
                "color": "#373737"
              }
            ]
          },
          {
            "featureType": "road.highway",
            "elementType": "geometry",
            "stylers": [
              {
                "color": "#3c3c3c"
              }
            ]
          },
          {
            "featureType": "road.highway.controlled_access",
            "elementType": "geometry",
            "stylers": [
              {
                "color": "#4e4e4e"
              }
            ]
          },
          {
            "featureType": "road.local",
            "elementType": "labels.text.fill",
            "stylers": [
              {
                "color": "#616161"
              }
            ]
          },
          {
            "featureType": "transit",
            "elementType": "labels.text.fill",
            "stylers": [
              {
                "color": "#757575"
              }
            ]
          },
          {
            "featureType": "water",
            "elementType": "geometry",
            "stylers": [
              {
                "color": "#000000"
              }
            ]
          },
          {
            "featureType": "water",
            "elementType": "labels.text.fill",
            "stylers": [
              {
                "color": "#3d3d3d"
              }
            ]
          }
        ]
      ''';

      await mapController.value!.setMapStyle(style);
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error applying map style: $e');
      }
    }
  }

// Show vendor details in bottom sheet
  void showVendorDetails() {
    if (vendorLocation == null) return;

    Get.bottomSheet(
      Builder(
        builder: (context) => Container(
          padding: EdgeInsets.all(context.horizontalPadding),
          decoration: BoxDecoration(
            color: context.surfaceColor,
            borderRadius: BorderRadius.vertical(
                top: Radius.circular(
                    context.borderRadius(BorderRadiusType.large).topLeft.x)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.4),
                blurRadius: 15,
                offset: const Offset(0, -3),
                spreadRadius: 2,
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Handle
              Center(
                child: Container(
                  width: 40,
                  height: 5,
                  margin: EdgeInsets.only(bottom: context.elementSpacing),
                  decoration: BoxDecoration(
                    color: AppThemeSystem.grey500,
                    borderRadius: BorderRadius.circular(2.5),
                  ),
                ),
              ),

              // Vendor info
              Row(
                children: [
                  // Profile picture
                  Container(
                    width: context.deviceType == DeviceType.mobile ? 56 : 64,
                    height: context.deviceType == DeviceType.mobile ? 56 : 64,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color:
                            AppThemeSystem.primaryColor.withValues(alpha: 0.4),
                        width: 2.5,
                      ),
                    ),
                    child: ClipOval(
                      child: vendorImageUrl != null
                          ? Image.network(
                              vendorImageUrl!,
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) =>
                                  Icon(
                                Icons.person,
                                color: AppThemeSystem.grey400,
                                size: 32,
                              ),
                            )
                          : Icon(
                              Icons.person,
                              color: AppThemeSystem.grey400,
                              size: 32,
                            ),
                    ),
                  ),
                  SizedBox(width: context.elementSpacing),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          vendorName,
                          style: context.h5.copyWith(
                            color: context.primaryTextColor,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(height: context.elementSpacing / 4),
                        Text(
                          vendorCategory,
                          style: context.caption.copyWith(
                            color: context.secondaryTextColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              SizedBox(height: context.sectionSpacing),

              // Action buttons - First row
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => calculateRoute(),
                      icon: const Icon(Icons.directions,
                          color: AppThemeSystem.whiteColor),
                      label: Text('itinerary'.tr()),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppThemeSystem.primaryColor,
                        foregroundColor: AppThemeSystem.whiteColor,
                        padding: EdgeInsets.symmetric(
                            vertical: context.elementSpacing),
                        shape: RoundedRectangleBorder(
                          borderRadius:
                              context.borderRadius(BorderRadiusType.medium),
                        ),
                      ),
                    ),
                  ),
                ],
              ),

              SizedBox(height: context.elementSpacing),

              // Contact buttons - Second row
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => contactVendorCall(),
                      icon: const Icon(Icons.call,
                          color: AppThemeSystem.whiteColor),
                      label: const Text('Phone'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppThemeSystem.primaryColor,
                        foregroundColor: AppThemeSystem.whiteColor,
                        padding: EdgeInsets.symmetric(
                            vertical: context.elementSpacing),
                        shape: RoundedRectangleBorder(
                          borderRadius:
                              context.borderRadius(BorderRadiusType.medium),
                        ),
                      ),
                    ),
                  ),
                  SizedBox(width: context.elementSpacing),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => contactVendorWhatsApp(),
                      icon: SvgPicture.asset(
                        'assets/icons/whatsapp.svg',
                        height: 20,
                        width: 20,
                        colorFilter: const ColorFilter.mode(
                          AppThemeSystem.whiteColor,
                          BlendMode.srcIn,
                        ),
                      ),
                      label: const Text('WhatsApp'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF25D366),
                        foregroundColor: AppThemeSystem.whiteColor,
                        padding: EdgeInsets.symmetric(
                            vertical: context.elementSpacing),
                        shape: RoundedRectangleBorder(
                          borderRadius:
                              context.borderRadius(BorderRadiusType.medium),
                        ),
                      ),
                    ),
                  ),
                ],
              ),

              SizedBox(height: context.elementSpacing),

              ElevatedButton.icon(
                onPressed: () => viewVendorProfile(),
                icon: Icon(Icons.person, color: context.primaryTextColor),
                label: Text('view_profile'.tr()),
                style: ElevatedButton.styleFrom(
                  backgroundColor: context.surfaceColor,
                  foregroundColor: context.primaryTextColor,
                  padding:
                      EdgeInsets.symmetric(vertical: context.elementSpacing),
                  minimumSize: Size(double.infinity, context.buttonHeight),
                  shape: RoundedRectangleBorder(
                    borderRadius: context.borderRadius(BorderRadiusType.medium),
                  ),
                  side: BorderSide(
                    color: context.borderColor,
                    width: 1,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      isScrollControlled: true,
    );
  }

  // Contact vendor via WhatsApp
  void contactVendorWhatsApp() async {
    if (!_tempStorage.isUserLoggedIn()) {
      Get.snackbar(
        'map.login_required'.tr(),
        'map.login_required_contact'.tr(),
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
      Get.toNamed(Routes.LOGIN);
      return;
    }

    try {
      // Show loading
      Get.dialog(
        const Center(
          child: CircularProgressIndicator(),
        ),
        barrierDismissible: false,
      );

      // Fetch vendor profile to get phone number
      final profileService = ProfileService();
      final vendorIdInt = int.tryParse(vendorId);

      if (vendorIdInt == null) {
        Get.back(); // Dismiss loading
        Get.snackbar(
          'error'.tr(),
          'map.vendor_id_invalid'.tr(),
          backgroundColor: Colors.red,
          colorText: Colors.white,
        );
        return;
      }

      final profileData = await profileService.getOtherUserProfile(vendorIdInt);

      // Dismiss loading
      Get.back();

      if (profileData == null) {
        Get.snackbar(
          'error'.tr(),
          'map.vendor_info_failed'.tr(),
          backgroundColor: Colors.red,
          colorText: Colors.white,
        );
        return;
      }

      final phoneNumber = profileData.mobileNumber;

      if (kDebugMode) {
        print('phoneNumber --------- $phoneNumber');
        print('vendorId --------- $vendorId');
      }

      if (phoneNumber.isEmpty) {
        Get.snackbar(
          'map.whatsapp_unavailable'.tr(),
          'map.whatsapp_no_number'.tr(),
          backgroundColor: Colors.orange,
          colorText: Colors.white,
        );
        return;
      }

      // Format phone number
      String formattedNumber =
          phoneNumber.replaceAll(RegExp(r'[\s\(\)\-]'), '');

      // Add country code if not present
      if (!formattedNumber.startsWith('+')) {
        if (formattedNumber.startsWith('0')) {
          formattedNumber = formattedNumber.substring(1);
        }
        formattedNumber = '+237$formattedNumber';
      }

      // Create WhatsApp URL
      final whatsappUrl = Uri.parse('https://wa.me/$formattedNumber');

      // Save current state before launching WhatsApp
      _saveCurrentState();

      // Try to launch WhatsApp
      if (await canLaunchUrl(whatsappUrl)) {
        await launchUrl(whatsappUrl, mode: LaunchMode.externalApplication);
      } else {
        // Fallback to WhatsApp Web
        final webUrl =
            Uri.parse('https://web.whatsapp.com/send?phone=$formattedNumber');
        if (await canLaunchUrl(webUrl)) {
          await launchUrl(webUrl, mode: LaunchMode.externalApplication);
        } else {
          Get.snackbar(
            'error'.tr(),
            'map.whatsapp_open_failed'.tr(),
            backgroundColor: Colors.red,
            colorText: Colors.white,
          );
        }
      }
    } catch (e) {
      // Dismiss loading if still showing
      if (Get.isDialogOpen ?? false) {
        Get.back();
      }

      if (kDebugMode) {
        print('Erreur WhatsApp: $e');
      }
      Get.snackbar(
        'error'.tr(),
        'map.general_error'.tr(namedArgs: {'error': e.toString()}),
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    }
  }

  // Contact vendor via phone call
  void contactVendorCall() async {
    if (!_tempStorage.isUserLoggedIn()) {
      Get.snackbar(
        'map.login_required'.tr(),
        'map.login_required_contact'.tr(),
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
      Get.toNamed(Routes.LOGIN);
      return;
    }

    try {
      // Show loading
      Get.dialog(
        const Center(
          child: CircularProgressIndicator(),
        ),
        barrierDismissible: false,
      );

      // Fetch vendor profile to get phone number
      final profileService = ProfileService();
      final vendorIdInt = int.tryParse(vendorId);

      if (vendorIdInt == null) {
        Get.back(); // Dismiss loading
        Get.snackbar(
          'error'.tr(),
          'map.vendor_id_invalid'.tr(),
          backgroundColor: Colors.red,
          colorText: Colors.white,
        );
        return;
      }

      final profileData = await profileService.getOtherUserProfile(vendorIdInt);

      // Dismiss loading
      Get.back();

      if (profileData == null) {
        Get.snackbar(
          'error'.tr(),
          'map.vendor_info_failed'.tr(),
          backgroundColor: Colors.red,
          colorText: Colors.white,
        );
        return;
      }

      final phoneNumber = profileData.mobileNumber;

      if (kDebugMode) {
        print('phoneNumber --------- $phoneNumber');
        print('vendorId --------- $vendorId');
      }

      if (phoneNumber.isEmpty) {
        Get.snackbar(
          'map.phone_unavailable'.tr(),
          'map.phone_no_number'.tr(),
          backgroundColor: Colors.orange,
          colorText: Colors.white,
        );
        return;
      }

      // Format phone number for call
      String formattedNumber = phoneNumber
          .replaceAll(RegExp(r'\s+'), '')
          .replaceAll(RegExp(r'[()-]'), '');

      // Add country code if not present
      if (!formattedNumber.startsWith('+')) {
        if (formattedNumber.startsWith('0')) {
          formattedNumber = '+237${formattedNumber.substring(1)}';
        } else if (!formattedNumber.startsWith('237')) {
          formattedNumber = '+237$formattedNumber';
        } else if (formattedNumber.startsWith('237')) {
          formattedNumber = '+$formattedNumber';
        }
      }

      // Create phone call URL
      final telUrl = Uri.parse('tel:$formattedNumber');

      // Save current state before launching call
      _saveCurrentState();

      // Try to launch phone call
      if (await canLaunchUrl(telUrl)) {
        await launchUrl(telUrl);
      } else {
        Get.snackbar(
          'error'.tr(),
          'map.phone_open_failed'.tr(),
          backgroundColor: Colors.red,
          colorText: Colors.white,
        );
      }
    } catch (e) {
      // Dismiss loading if still showing
      if (Get.isDialogOpen ?? false) {
        Get.back();
      }

      if (kDebugMode) {
        print('Erreur Phone Call: $e');
      }
      Get.snackbar(
        'error'.tr(),
        'map.general_error'.tr(namedArgs: {'error': e.toString()}),
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    }
  }

  // Navigation to vendor profile
  void viewVendorProfile() {
    Get.toNamed(Routes.OTHERPROFILE, arguments: int.parse(vendorId));
  }

// Calculate route between current location and vendor
  Future<void> calculateRoute() async {
    if (vendorLocation == null) return;

    try {
      isLoadingRoute.value = true;
      showRoute.value = true;

      Get.snackbar(
        'map.calculating_route'.tr(),
        'map.searching_best_route'.tr(),
        backgroundColor: Colors.black.withValues(alpha: 0.7),
        colorText: Colors.white,
        duration: const Duration(seconds: 2),
        snackPosition: SnackPosition.TOP,
        icon: const CircularProgressIndicator(
          color: Colors.white,
          strokeWidth: 2.0,
          valueColor: AlwaysStoppedAnimation(Colors.white),
        ),
      );

      // API call to OSRM for routing
      final response = await http
          .get(Uri.parse('http://router.project-osrm.org/route/v1/driving/'
              '${currentLocation.longitude},${currentLocation.latitude};'
              '${vendorLocation!.longitude},${vendorLocation!.latitude}'
              '?overview=full&geometries=geojson&steps=true'));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);

        if (data['routes'] != null && data['routes'].isNotEmpty) {
          final route = data['routes'][0];

          // Extract route coordinates
          final List coordinates = route['geometry']['coordinates'];
          final List<LatLng> routePoints = coordinates.map((coord) {
            return LatLng(coord[1] as double, coord[0] as double);
          }).toList();

          // Calculate distance and duration from OSRM
          final distance = route['distance'] as num;
          final duration = route['duration'] as num;

          // Format distance
          if (distance > 1000) {
            final km = distance / 1000;
            if (km > 10) {
              routeDistance.value = '${km.round()} km';
            } else {
              routeDistance.value = '${km.toStringAsFixed(1)} km';
            }
          } else {
            routeDistance.value = '${distance.toInt()} m';
          }

          // Format duration
          final minutes = (duration / 60).round();
          if (minutes >= 60) {
            final hours = minutes ~/ 60;
            final remainingMinutes = minutes % 60;
            routeDuration.value =
                '${hours}h ${remainingMinutes > 0 ? "${remainingMinutes}min" : ""}';
          } else {
            routeDuration.value = '$minutes min';
          }

          // Clear any existing polylines
          polylines.clear();

          // Définir les couleurs pour le dégradé
          List<Color> gradientColors = [
            Colors.blue[700]!,
            Colors.blue[500]!,
            Colors.blue[300]!,
            Colors.blue[200]!,
            AppThemeSystem.primaryColor.withValues(alpha: 0.7),
            AppThemeSystem.primaryColor.withValues(alpha: 0.9),
            AppThemeSystem.primaryColor,
          ];

          // 1. Polyline d'ombre pour donner de la profondeur (plus épaisse et sombre)
          final shadowPolyline = Polyline(
            polylineId: const PolylineId('route_shadow'),
            points: routePoints,
            color: Colors.black.withValues(alpha: 0.4),
            width: 9, // Plus épais que les autres pour créer une ombre
            zIndex: 1,
            endCap: Cap.roundCap,
            startCap: Cap.roundCap,
            jointType: JointType.round,
          );
          polylines.add(shadowPolyline);

          // 2. Polyline principale
          final mainPolyline = Polyline(
            polylineId: const PolylineId('route_main'),
            points: routePoints,
            color: Colors.blue[600]!,
            width: 7,
            zIndex: 2,
            endCap: Cap.roundCap,
            startCap: Cap.roundCap,
            jointType: JointType.round,
          );
          polylines.add(mainPolyline);

          // 3. Créer un effet de dégradé avec des polylines qui se chevauchent
          if (routePoints.length > 5) {
            int numSegments = 5;

            for (int i = 0; i < numSegments; i++) {
              double endProgress = (i + 1) / numSegments;
              int endIdx = (endProgress * routePoints.length).toInt();
              endIdx = math.min(endIdx, routePoints.length - 1);

              double colorIdx =
                  i / (numSegments - 1) * (gradientColors.length - 1);
              int colorIndex = colorIdx.floor();
              double colorRatio = colorIdx - colorIndex;

              Color startColor = gradientColors[colorIndex];
              Color endColor = colorIndex < gradientColors.length - 1
                  ? gradientColors[colorIndex + 1]
                  : gradientColors.last;

              Color segmentColor =
                  Color.lerp(startColor, endColor, colorRatio)!;

              List<LatLng> segmentPoints = routePoints.sublist(0, endIdx + 1);

              double width = 6.0 - (i * 0.5);
              width = math.max(width, 3.0);

              Polyline segmentPolyline = Polyline(
                polylineId: PolylineId('route_segment_$i'),
                points: segmentPoints,
                color: segmentColor.withValues(alpha: 0.7),
                width: width.round(),
                zIndex: 3 + i,
                endCap: Cap.roundCap,
                startCap: Cap.roundCap,
                jointType: JointType.round,
              );

              polylines.add(segmentPolyline);
            }

            // 4. Ajouter un effet de halo lumineux sur la première partie
            int firstThird = (routePoints.length / 3).round();
            List<LatLng> startHighlightPoints = routePoints.sublist(
                0, math.min(firstThird, routePoints.length));

            if (startHighlightPoints.length >= 2) {
              Polyline highlightPolyline = Polyline(
                polylineId: const PolylineId('route_highlight'),
                points: startHighlightPoints,
                color: Colors.blue[300]!.withValues(alpha: 0.9),
                width: 4,
                zIndex: 10,
                endCap: Cap.roundCap,
                startCap: Cap.roundCap,
                jointType: JointType.round,
              );

              polylines.add(highlightPolyline);
            }
          }

          // Save current state after route calculation
          _saveCurrentState();

          // Show success message
          Get.snackbar(
            'map.route_found'.tr(),
            'map.route_distance_duration'.tr(namedArgs: {
              'distance': routeDistance.value,
              'duration': routeDuration.value
            }),
            backgroundColor: Colors.green[800],
            colorText: Colors.white,
            snackPosition: SnackPosition.TOP,
            icon: const Icon(Icons.check_circle, color: Colors.white),
            duration: const Duration(seconds: 3),
          );
        }
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error calculating route: $e');
      }
      Get.snackbar(
        'error'.tr(),
        'map.route_calculation_failed'.tr(),
        backgroundColor: Colors.red,
        colorText: Colors.white,
        icon: const Icon(Icons.error, color: Colors.white),
      );

      showRoute.value = false;
      polylines.clear();
    } finally {
      isLoadingRoute.value = false;
      update(); // Make sure UI is updated
    }
  }

  // Stop displaying route
  void stopRoute() {
    showRoute.value = false;
    routeDistance.value = '';
    routeDuration.value = '';
    polylines.clear();

    // Save current state
    _saveCurrentState();

    update(); // Make sure UI is updated
  }

  // Center map on current location
  void centerOnCurrentLocation() {
    if (mapController.value != null) {
      mapController.value!.animateCamera(
        CameraUpdate.newCameraPosition(
          CameraPosition(
            target: currentLocation,
            zoom: 15.0,
          ),
        ),
      );

      // Save current state when position changes
      _saveCurrentState();
    }
  }

  @override
  void onClose() {
    if (mapController.value != null) {
      mapController.value!.dispose();
    }
    super.onClose();
  }

  // Restore state if user recently switched apps
  void _restoreStateIfNeeded() {
    if (!_lifecycleService.hasRecentlySwitchedApps) return;

    try {
      // Restore current location
      final savedLatitude =
          _lifecycleService.getState<double>('lite_map_current_latitude');
      final savedLongitude =
          _lifecycleService.getState<double>('lite_map_current_longitude');
      if (savedLatitude != null && savedLongitude != null) {
        currentLocation = LatLng(savedLatitude, savedLongitude);
      }

      // Restore camera position
      final savedCameraLat =
          _lifecycleService.getState<double>('lite_map_camera_latitude');
      final savedCameraLng =
          _lifecycleService.getState<double>('lite_map_camera_longitude');
      final savedCameraZoom =
          _lifecycleService.getState<double>('lite_map_camera_zoom');
      if (savedCameraLat != null &&
          savedCameraLng != null &&
          savedCameraZoom != null) {
        initialCameraPosition.value = CameraPosition(
          target: LatLng(savedCameraLat, savedCameraLng),
          zoom: savedCameraZoom,
        );
      }

      // Restore route state
      final savedShowRoute =
          _lifecycleService.getState<bool>('lite_map_show_route');
      if (savedShowRoute != null) {
        showRoute.value = savedShowRoute;
      }

      final savedRouteDistance =
          _lifecycleService.getState<String>('lite_map_route_distance');
      if (savedRouteDistance != null) {
        routeDistance.value = savedRouteDistance;
      }

      final savedRouteDuration =
          _lifecycleService.getState<String>('lite_map_route_duration');
      if (savedRouteDuration != null) {
        routeDuration.value = savedRouteDuration;
      }

      // Restore vendor data
      final savedVendorId =
          _lifecycleService.getState<String>('lite_map_vendor_id');
      if (savedVendorId != null) {
        vendorId = savedVendorId;
      }

      final savedVendorName =
          _lifecycleService.getState<String>('lite_map_vendor_name');
      if (savedVendorName != null) {
        vendorName = savedVendorName;
      }

      final savedVendorCategory =
          _lifecycleService.getState<String>('lite_map_vendor_category');
      if (savedVendorCategory != null) {
        vendorCategory = savedVendorCategory;
      }

      final savedVendorImageUrl =
          _lifecycleService.getState<String>('lite_map_vendor_image_url');
      if (savedVendorImageUrl != null) {
        vendorImageUrl = savedVendorImageUrl;
      }

      final savedVendorLat =
          _lifecycleService.getState<double>('lite_map_vendor_latitude');
      final savedVendorLng =
          _lifecycleService.getState<double>('lite_map_vendor_longitude');
      if (savedVendorLat != null && savedVendorLng != null) {
        vendorLocation = LatLng(savedVendorLat, savedVendorLng);
      }

      if (kDebugMode) {
        print('✅ LiteMap: État restauré depuis AppLifecycleService');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ LiteMap: Erreur lors de la restauration d\'état: $e');
      }
    }
  }

  // Save current state to AppLifecycleService
  void _saveCurrentState() {
    try {
      // Save current location
      _lifecycleService.saveState(
          'lite_map_current_latitude', currentLocation.latitude);
      _lifecycleService.saveState(
          'lite_map_current_longitude', currentLocation.longitude);

      // Save camera position if available
      if (mapController.value != null) {
        mapController.value!
            .getLatLng(ScreenCoordinate(x: 0, y: 0))
            .then((center) {
          _lifecycleService.saveState(
              'lite_map_camera_latitude', center.latitude);
          _lifecycleService.saveState(
              'lite_map_camera_longitude', center.longitude);
        }).catchError((e) {
          // Fallback to current location if getLatLng fails
          _lifecycleService.saveState(
              'lite_map_camera_latitude', currentLocation.latitude);
          _lifecycleService.saveState(
              'lite_map_camera_longitude', currentLocation.longitude);
        });

        mapController.value!.getZoomLevel().then((zoom) {
          _lifecycleService.saveState('lite_map_camera_zoom', zoom);
        }).catchError((e) {
          _lifecycleService.saveState('lite_map_camera_zoom', 14.0);
        });
      }

      // Save route state
      _lifecycleService.saveState('lite_map_show_route', showRoute.value);
      _lifecycleService.saveState(
          'lite_map_route_distance', routeDistance.value);
      _lifecycleService.saveState(
          'lite_map_route_duration', routeDuration.value);

      // Save vendor data
      _lifecycleService.saveState('lite_map_vendor_id', vendorId);
      _lifecycleService.saveState('lite_map_vendor_name', vendorName);
      _lifecycleService.saveState('lite_map_vendor_category', vendorCategory);
      if (vendorImageUrl != null) {
        _lifecycleService.saveState(
            'lite_map_vendor_image_url', vendorImageUrl!);
      }
      if (vendorLocation != null) {
        _lifecycleService.saveState(
            'lite_map_vendor_latitude', vendorLocation!.latitude);
        _lifecycleService.saveState(
            'lite_map_vendor_longitude', vendorLocation!.longitude);
      }

      if (kDebugMode) {
        print('💾 LiteMap: État sauvegardé vers AppLifecycleService');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ LiteMap: Erreur lors de la sauvegarde d\'état: $e');
      }
    }
  }
}
