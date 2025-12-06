import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart' hide Trans;
import 'package:easy_localization/easy_localization.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';
import 'package:eachat/app/data/services/event_bus_service.dart';
import 'dart:math' as math;
import 'package:eachat/app/data/storage/temp_storage_service.dart';
import 'package:eachat/app/data/provider/location_provider.dart';
import 'package:eachat/app/data/services/profile_payment_service.dart';
import 'package:eachat/app/data/services/user_preference_service.dart';
import 'package:eachat/app/data/services/category_service.dart';
import 'package:eachat/app/data/models/ngoma_category.dart' as cat;
import 'package:eachat/app/utils/translation_helper.dart';
import 'package:eachat/app/modules/map/widgets/custom_marker_widget.dart';
import 'package:eachat/app/modules/map/widgets/widget_to_map_icon.dart';
import 'package:eachat/app/routes/app_pages.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:url_launcher/url_launcher.dart';
import 'package:eachat/app/data/services/profile_service.dart';
import 'package:eachat/app/data/services/app_lifecycle_service.dart';

// Définition mise à jour de VendorMarker qui utilise LatLng de Google Maps
class VendorMarker {
  final String id;
  final String name;
  final String category;
  final LatLng location;
  final bool isOpen;
  final String? imageUrl;
  final double rating;
  final int totalReviews;
  final bool isFreeTrial;
  final CertificationType certificationType;

  VendorMarker({
    required this.id,
    required this.name,
    required this.category,
    required this.location,
    required this.isOpen,
    this.imageUrl,
    required this.rating,
    required this.totalReviews,
    required this.isFreeTrial,
    required this.certificationType,
  });

  bool get isCertified => certificationType != CertificationType.none;

  String? get certificationLabel {
    switch (certificationType) {
      case CertificationType.vip:
        return 'VIP';
      case CertificationType.eco:
        return 'ECO';
      case CertificationType.classic:
        return 'Classic';
      default:
        return null;
    }
  }

  Color get markerColor {
    switch (certificationType) {
      case CertificationType.vip:
        return Colors.amber;
      case CertificationType.eco:
        return Colors.green;
      case CertificationType.classic:
        return Colors.blue;
      default:
        return Colors.grey;
    }
  }

  // Ajout d'une méthode pour obtenir la couleur du marqueur pour Google Maps
  BitmapDescriptor get markerIcon {
    switch (certificationType) {
      case CertificationType.vip:
        return BitmapDescriptor.defaultMarkerWithHue(
            BitmapDescriptor.hueYellow);
      case CertificationType.eco:
        return BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueGreen);
      case CertificationType.classic:
        return BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueAzure);
      default:
        // return BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueViolet);
        return BitmapDescriptor.defaultMarkerWithHue(
            BitmapDescriptor.hueAzure * 0.05);
    }
  }
}

// Enum pour les types de certification
enum CertificationType {
  none,
  classic,
  eco,
  vip,
}

class NgomaMapController extends GetxController {
  // Map controller
  Rx<GoogleMapController?> mapController = Rx<GoogleMapController?>(null);

  // Non-reactive state (regular variables)
  bool isLoading = true;
  String selectedCategory = 'all'.tr();
  List<VendorMarker> vendors = [];
  List<VendorMarker> filteredVendors = [];
  List<cat.Category> categories = [];
  Map<String, int> categoryCounts = {};
  List<String> autocompleteResults = [];
  bool showAutocomplete = false;
  bool isSearching = false;
  List<LatLng> routePoints = [];
  String routeDistance = '';
  String routeDuration = '';
  String routeInstructions = '';
  bool showRoute = false;
  LatLng currentLocation = LatLng(3.848, 11.502); // Yaoundé default
  bool isLoadingRoute = false;
  VendorMarker? selectedVendor;
  final RxBool isCategoriesLoading = true.obs;
  // Ajout d'un indicateur pour le chargement de la photo
  bool isLoadingProfileImage = false;
  final RxBool isOfflineMode = false.obs;
  CameraPosition initialCameraPosition = CameraPosition(
    target: LatLng(3.848, 11.502),
    zoom: 16.0,
  );

  final Rx<TextEditingController?> _searchController =
      Rx<TextEditingController?>(null);

  TextEditingController get searchController {
    _searchController.value ??= TextEditingController();
    return _searchController.value!;
  }

  final RxBool isDisposed = false.obs;

  // Markers & Polylines for Google Maps
  final Map<MarkerId, Marker> _markers = {};
  final Set<Polyline> _polylines = {};

  // Route-specific markers (start and end)
  Marker? _routeStartMarker;
  Marker? _routeEndMarker;

  // Getter for Google Maps to access markers
  Set<Marker> get markers {
    Set<Marker> allMarkers = Set.of(_markers.values);
    if (_routeStartMarker != null) allMarkers.add(_routeStartMarker!);
    if (_routeEndMarker != null) allMarkers.add(_routeEndMarker!);
    return allMarkers;
  }

  // Getter for polylines
  Set<Polyline> get polylines => _polylines;

  // Services
  final TempStorageService _tempStorage = Get.find<TempStorageService>();
  final LocationProvider _locationProvider = Get.find<LocationProvider>();
  final ProfilePaymentService _profilePaymentService =
      Get.find<ProfilePaymentService>();
  late final UserPreferenceService _preferenceService;
  late final CategoryService _categoryService;
  late final AppLifecycleService _lifecycleService;

  bool get isUserLoggedIn => _tempStorage.isUserLoggedIn();

  @override
  void onInit() {
    super.onInit();

    // Initialiser le controller une seule fois
    _searchController.value ??= TextEditingController();

    // Ajouter le listener
    _searchController.value!.addListener(_onSearchChanged);

    // Initialize services
    _preferenceService = Get.find<UserPreferenceService>();
    _categoryService = Get.find<CategoryService>();
    _lifecycleService = Get.find<AppLifecycleService>();

    // Initialize lifecycle service and restore state if needed
    _restoreStateIfNeeded();

    isOfflineMode.value = !_tempStorage.isUserLoggedIn();

    if (isOfflineMode.value) {
      if (kDebugMode) {
        print('🔌 Map: Mode hors ligne détecté');
      }
    }

    if (Get.isRegistered<EventBusService>()) {
      final eventBus = Get.find<EventBusService>();

      // Écouter les mises à jour de catégories
      eventBus.onCategoriesUpdated.listen((_) {
        if (kDebugMode) {
          print('🔔 Map: Événement de mise à jour des catégories reçu');
        }
        loadCategories();
      });

      // Écouter les suppressions de catégories
      eventBus.onCategoryRemoved.listen((categoryId) {
        if (categoryId != null &&
            selectedCategory == getNameForCategoryId(categoryId)) {
          if (kDebugMode) {
            print('🔔 Map: Catégorie sélectionnée supprimée, retour à "Tous"');
          }
          // Revenir à "Tous" si la catégorie actuelle est supprimée
          selectedCategory = 'all'.tr();
          update();
        }
      });
    }
    // Initialize with default categories
    categories = [cat.Category(id: 0, name: 'all'.tr(), logo: "")];

    // Start loading data
    _loadInitialData();
  }

  String getNameForCategoryId(int categoryId) {
    // Trouver la catégorie par ID et retourner son nom traduit
    final category = categories.firstWhere((cat) => cat.id == categoryId,
        orElse: () => cat.Category(id: 0, name: 'all'.tr(), logo: ''));
    return TranslationHelper.getCategoryDisplayName(category);
  }

  void _onSearchChanged() {
    // Vérifiez si le contrôleur a été détruit
    if (isDisposed.value) return;

    final query = searchController.text;

    // Déclencher la recherche pour toute modification
    searchVendors(query);
  }

  Future<void> _recreateAllMarkers() async {
    _markers.clear();
    await _addCurrentLocationMarker();

    // Recréer les marqueurs en batch pour éviter les blocages UI
    const batchSize = 5;
    for (int i = 0; i < filteredVendors.length; i += batchSize) {
      final end = (i + batchSize < filteredVendors.length)
          ? i + batchSize
          : filteredVendors.length;
      final batch = filteredVendors.sublist(i, end);

      await Future.wait(batch.map((vendor) => _addHybridVendorMarker(vendor)));

      // Mise à jour progressive pour une meilleure UX
      if (end < filteredVendors.length) {
        update();
        await Future.delayed(const Duration(milliseconds: 50));
      }
    }
  }

  Future<void> _loadInitialData() async {
    try {
      if (kDebugMode) {
        print('🚀 Map: Chargement des données initiales...');
      }

      await getCurrentLocation();

      // TOUJOURS recharger les catégories à chaque ouverture
      await loadCategories();

      await loadVendors();

      // Définir l'état final
      isLoading = false;
      update();

      if (kDebugMode) {
        print('✅ Map: Données initiales chargées');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Map: Erreur chargement données initiales: $e');
      }
      isLoading = false;
      update();
    }
  }

  bool isCurrentUserVendor(String vendorId) {
    final currentUserId = _tempStorage.getUserId()?.toString();
    return currentUserId != null && vendorId == currentUserId;
  }

  Future<void> loadCategories() async {
    try {
      isCategoriesLoading.value = true;

      if (kDebugMode) {
        print('🔄 MapController: Chargement des catégories...');
      }

      // En mode hors ligne, charger des catégories minimales
      if (isOfflineMode.value) {
        if (kDebugMode) {
          print('🔌 Map: Mode hors ligne - chargement minimal');
        }

        // Charger uniquement depuis localStorage
        final userCategories = _tempStorage.getUserCategories();

        // Catégories de base
        categories = [cat.Category(id: 0, name: 'all'.tr(), logo: "")];

        // Ajouter les catégories sauvegardées si disponibles
        if (userCategories != null && userCategories.isNotEmpty) {
          categories.addAll(userCategories);
          if (kDebugMode) {
            print(
                '📱 Map: ${userCategories.length} catégories chargées depuis localStorage');
          }
        }

        update();
        isCategoriesLoading.value = false;
        return;
      }

      // Code normal pour le mode en ligne...
      List<cat.Category>? userCategories;

      // Charger depuis le service de préférences
      try {
        final preferencesData = await _preferenceService.getUserPreferences();
        final categoriesData = preferencesData['categories'];

        if (categoriesData != null && categoriesData is List) {
          userCategories = categoriesData
              .map<cat.Category>((catJson) => cat.Category.fromJson(catJson))
              .toList();

          if (kDebugMode) {
            print(
                '✅ Map: ${userCategories.length} catégories chargées depuis le service');
          }
        }
      } catch (e) {
        if (kDebugMode) {
          print('⚠️ Map: Erreur service, fallback vers localStorage: $e');
        }
      }

      // Fallback vers localStorage
      if (userCategories == null) {
        userCategories = _tempStorage.getUserCategories();
        if (kDebugMode) {
          print(
              '📱 Map: ${userCategories!.length} catégories chargées depuis localStorage');
        }
      }

      // Mise à jour des catégories
      categories = [cat.Category(id: 0, name: 'all'.tr(), logo: "")];
      if (userCategories!.isNotEmpty) {
        categories.addAll(userCategories);
      }

      update();
    } catch (e) {
      if (kDebugMode) {
        print('❌ Map: Erreur lors du chargement des catégories: $e');
      }
    } finally {
      isCategoriesLoading.value = false;
    }
  }

  Future<void> getCurrentLocation() async {
    try {
      isLoading = true;
      update();

      // Check location permission
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          Get.snackbar('map.error'.tr(), 'map.location_permission_denied'.tr());
          return;
        }
      }

      // Get current position
      Position position = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.high);

      currentLocation = LatLng(position.latitude, position.longitude);

      // Update camera position
      if (mapController.value != null) {
        mapController.value!.animateCamera(
          CameraUpdate.newCameraPosition(
            CameraPosition(
              target: currentLocation,
              zoom: 16.0,
            ),
          ),
        );
      }

      // Create a marker for current position
      _addCurrentLocationMarker();

      update(); // Important: manually trigger UI update
    } catch (e) {
      print('❌ Error getting current location: $e');
      Get.snackbar('map.error'.tr(), 'map.location_current_failed'.tr());
    } finally {
      isLoading = false;
      update(); // Important: manually trigger UI update again
    }
  }

  Future<void> _addCurrentLocationMarker() async {
    final markerId = MarkerId('current_location');

    try {
      // Créer le widget personnalisé pour la position actuelle
      final customLocationWidget = const CurrentLocationMarkerWidget();

      // Convertir en BitmapDescriptor
      final customIcon = await customLocationWidget.toBitmapDescriptor(
        logicalSize: const Size(60, 90),
        imageSize: const Size(120, 180),
        waitToRender: const Duration(milliseconds: 300),
      );

      final marker = Marker(
        markerId: markerId,
        position: currentLocation,
        icon: customIcon,
        zIndex: 15, // Au-dessus de tous les autres marqueurs
      );

      _markers[markerId] = marker;
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur création marqueur position actuelle: $e');
      }

      // Fallback vers l'ancien système
      final marker = Marker(
        markerId: markerId,
        position: currentLocation,
        infoWindow: const InfoWindow(title: 'Ma position actuelle'),
        icon: BitmapDescriptor.defaultMarkerWithHue(
            BitmapDescriptor.hueAzure * 0.05),
        zIndex: 15,
      );

      _markers[markerId] = marker;
    }

    update();
  }

  Future<void> _preloadCertifiedVendorImages(List<VendorMarker> vendors) async {
    // Filtrer uniquement les vendeurs certifiés avec des images
    final certifiedWithImages = vendors
        .where((v) =>
            v.isCertified && v.imageUrl != null && v.imageUrl!.isNotEmpty)
        .toList();

    if (certifiedWithImages.isEmpty) {
      if (kDebugMode) {
        print('⚠️ Aucune image de vendeur certifié à précharger');
      }
      return;
    }

    if (kDebugMode) {
      print(
          '🖼️ Préchargement de ${certifiedWithImages.length} images de vendeurs certifiés');
    }

    // Précharger uniquement les images des certifiés
    int successCount = 0;
    int failCount = 0;

    await Future.wait(
      certifiedWithImages.map((vendor) async {
        try {
          await precacheImage(
            NetworkImage(vendor.imageUrl!),
            Get.context!,
          );
          successCount++;
        } catch (e) {
          failCount++;
          if (kDebugMode) {
            print('⚠️ Échec préchargement pour ${vendor.name}: $e');
          }
        }
      }),
    );

    if (kDebugMode) {
      print('✅ Préchargement terminé: $successCount succès, $failCount échecs');
    }
  }

  Future<void> loadVendors() async {
    try {
      isLoading = true;
      update();

      // Clear existing data
      vendors = [];
      filteredVendors = [];
      categoryCounts = {};
      _markers.clear();

      // Add back the current location marker
      _addCurrentLocationMarker();

      // Get user ID
      final userId = _tempStorage.getUserId();
      if (userId == null && isUserLoggedIn) {
        Get.snackbar('map.error'.tr(), 'map.user_id_failed'.tr());
        return;
      }

      // Try to fetch all profile payments from the API
      final profileResponses =
          await _profilePaymentService.getAllProfilePayments();
      List<VendorMarker> loadedVendors = [];

      if (profileResponses.isNotEmpty) {
        // Use real API data
        print(
            '📊 Using real profile payment data from API: ${profileResponses.length} profiles');

        // Process each profile payment response
        for (final response in profileResponses) {
          final profile = response.profile;

          // Skip profiles without locations or that aren't visible
          if (profile.localisations.isEmpty || !profile.isVisible) continue;

          // Get the primary location
          final location = profile.localisations.first;

          // Get the primary category name (translated)
          String categoryName = 'Non spécifié';
          if (profile.categories.isNotEmpty) {
            final profileCategory = profile.categories.first;
            // Find the corresponding category in our list to get the translated name
            final matchingCategory = categories.firstWhere(
              (cat) => cat.id == profileCategory.id,
              orElse: () => profileCategory, // fallback to profile category
            );
            categoryName =
                TranslationHelper.getCategoryDisplayName(matchingCategory);
          }

          // Update category counts
          if (categoryCounts.containsKey(categoryName)) {
            categoryCounts[categoryName] = categoryCounts[categoryName]! + 1;
          } else {
            categoryCounts[categoryName] = 1;
          }

          // Determine certification type and free trial status from subscriptions
          CertificationType certificationType = CertificationType.none;
          bool isFreeTrial = true;

          // Look for subscriptions to determine certification type
          if (response.subscriptions.isNotEmpty) {
            // First, check for any active subscription with certification
            final activeWithCert = response.subscriptions.firstWhereOrNull(
                (sub) =>
                    sub.isActive &&
                    !sub.isExpired &&
                    sub.package != null &&
                    (sub.package!.isCertifVip ||
                        sub.package!.isCertifEco ||
                        sub.package!.isCertifClassic));

            if (activeWithCert != null && activeWithCert.package != null) {
              // User has an active subscription with certification
              isFreeTrial = activeWithCert.isFreeTrial;
              final package = activeWithCert.package!;

              try {
                if (package.isCertifVip) {
                  certificationType = CertificationType.vip;
                  if (kDebugMode) {
                    print("📌 User ${profile.user.id} has VIP certification");
                  }
                } else if (package.isCertifEco) {
                  certificationType = CertificationType.eco;
                  if (kDebugMode) {
                    print("📌 User ${profile.user.id} has ECO certification");
                  }
                } else if (package.isCertifClassic) {
                  certificationType = CertificationType.classic;
                  if (kDebugMode) {
                    print(
                        "📌 User ${profile.user.id} has Classic certification");
                  }
                }
              } catch (e) {
                if (kDebugMode) {
                  print("❌ Error determining certification type: $e");
                }
              }
            } else {
              // Next, check for any active non-free trial subscription
              final activeNonFreeSub = response.subscriptions.firstWhereOrNull(
                  (sub) => !sub.isFreeTrial && sub.isActive && !sub.isExpired);

              if (activeNonFreeSub != null) {
                // User has an active paid subscription but no certification
                isFreeTrial = false;
              } else {
                // Check if there's a free trial
                isFreeTrial =
                    response.subscriptions.any((sub) => sub.isFreeTrial);
              }
            }
          }

          // Get the total number of products across all subscriptions
          final totalProducts = response.subscriptions
              .fold<int>(0, (sum, sub) => sum + sub.productsCount);

          // Create vendor marker from profile data
          final vendor = VendorMarker(
            id: profile.user.id.toString(),
            name: profile.user.username ??
                '${profile.user.firstname} ${profile.user.lastname}',
            category: categoryName,
            location: LatLng(location.latitude, location.longitude),
            isOpen: false,
            imageUrl: profile.user.profile,
            rating: 0.0,
            totalReviews: totalProducts,
            isFreeTrial: isFreeTrial,
            certificationType: certificationType,
          );

          loadedVendors.add(vendor);
        }

        // ✅ NOUVELLE APPROCHE HYBRIDE
        // 1. Précharger uniquement les images des vendeurs certifiés
        await _preloadCertifiedVendorImages(loadedVendors);

        // 2. Créer tous les marqueurs avec l'approche hybride
        await _createHybridMarkersInBatch(loadedVendors);
      }

      // Add "Tous" category with total count
      categoryCounts['all'.tr()] = loadedVendors.length;

      // Update state
      vendors = loadedVendors;
      filteredVendors = loadedVendors;

      if (kDebugMode) {
        print('📊 Résumé du chargement:');
        print('   - Total vendeurs: ${vendors.length}');
        print('   - Certifiés: ${vendors.where((v) => v.isCertified).length}');
        print('   - Standards: ${vendors.where((v) => !v.isCertified).length}');
        print('   - Categories: $categoryCounts');
      }
    } catch (e, stackTrace) {
      print('❌ Error loading vendors: $e');
      print('📍 Stack trace: $stackTrace');
      Get.snackbar(
        'map.error'.tr(),
        'map.vendors_load_failed'.tr(),
        backgroundColor: Colors.red[700],
        colorText: Colors.white,
        icon: const Icon(Icons.error_outline, color: Colors.white),
      );
    } finally {
      isLoading = false;
      update();
    }
  }

  Future<void> _addHybridVendorMarker(VendorMarker vendor) async {
    final markerId = MarkerId('vendor_${vendor.id}');

    try {
      // Vérifier si c'est l'utilisateur actuel
      final isCurrentUser = isCurrentUserVendor(vendor.id);

      // POUR LES COMPTES CERTIFIÉS AVEC PHOTOS : ABSOLUMENT GARDER LES PHOTOS
      if (vendor.isCertified &&
          vendor.imageUrl != null &&
          vendor.imageUrl!.isNotEmpty) {
        if (kDebugMode) {
          print('📸 Chargement OBLIGATOIRE de la photo pour ${vendor.name}');
        }

        // Afficher un loader temporaire pendant le chargement
        final tempMarker = Marker(
          markerId: MarkerId('temp_${vendor.id}'),
          position: vendor.location,
          icon:
              BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueOrange),
          infoWindow: InfoWindow(
            title: '⏳ Chargement...',
            snippet: vendor.name,
          ),
        );
        _markers[markerId] = tempMarker;
        update(); // Afficher le loader

        // Précharger l'image SANS TIMEOUT pour les certifiés
        try {
          await precacheImage(
            NetworkImage(vendor.imageUrl!),
            Get.context!,
          ); // AUCUN TIMEOUT - on attend le temps qu'il faut

          if (kDebugMode) {
            print('✅ Image préchargée avec succès pour ${vendor.name}');
          }
        } catch (e) {
          if (kDebugMode) {
            print('⚠️ Échec préchargement pour ${vendor.name}: $e');
          }
          // Même en cas d'échec, on continue - le widget va essayer de charger l'image
        }

        // Créer le widget personnalisé
        final customMarkerWidget = CustomMarkerWidget(
          vendor: vendor,
          isCurrentUser: isCurrentUser,
        );

        // Pour les certifiés avec photos : attendre LONGTEMPS pour être sûr
        const Duration waitForCertifiedImage =
            Duration(milliseconds: 3000); // 3 secondes

        BitmapDescriptor? customIcon;
        int attempts = 0;
        const maxAttempts = 3; // Plus de tentatives pour les certifiés

        while (customIcon == null && attempts < maxAttempts) {
          try {
            attempts++;
            if (kDebugMode) {
              print(
                  '🔄 Tentative $attempts de création du marqueur photo pour ${vendor.name}');
            }

            customIcon = await customMarkerWidget.toBitmapDescriptor(
              logicalSize: const Size(85, 105),
              imageSize: const Size(170, 210),
              waitToRender: waitForCertifiedImage, // Temps long pour les photos
            ); // AUCUN TIMEOUT sur toBitmapDescriptor
          } catch (e) {
            if (kDebugMode) {
              print('⚠️ Tentative $attempts échouée pour ${vendor.name}: $e');
            }
            if (attempts < maxAttempts) {
              // Attendre un peu avant de réessayer
              await Future.delayed(const Duration(milliseconds: 500));
            }
          }
        }

        if (customIcon != null) {
          // Succès ! Créer le marqueur avec la photo
          final marker = Marker(
            markerId: markerId,
            position: vendor.location,
            icon: customIcon,
            onTap: () => showVendorDetails(vendor),
            zIndex: isCurrentUser
                ? 15
                : 10, // Haute priorité pour les certifiés avec photos
          );

          _markers[markerId] = marker;

          if (kDebugMode) {
            print('🎉 Marqueur avec PHOTO créé pour ${vendor.name}');
          }
          return;
        }

        // Si vraiment impossible d'avoir la photo, on affiche au moins un marqueur spécial
        if (kDebugMode) {
          print(
              '😞 Impossible de créer la photo pour ${vendor.name}, marqueur spécial certifié');
        }
      }

      // Pour les autres cas (non-certifiés ou pas de photo)
      final customMarkerWidget = CustomMarkerWidget(
        vendor: vendor,
        isCurrentUser: isCurrentUser,
      );

      Duration waitDuration = const Duration(milliseconds: 200);

      final customIcon = await customMarkerWidget
          .toBitmapDescriptor(
            logicalSize: const Size(85, 105),
            imageSize: const Size(170, 210),
            waitToRender: waitDuration,
          )
          .timeout(const Duration(milliseconds: 2000));

      final marker = Marker(
        markerId: markerId,
        position: vendor.location,
        icon: customIcon,
        onTap: () => showVendorDetails(vendor),
        zIndex: isCurrentUser
            ? 15
            : vendor.isCertified
                ? 5
                : 1,
      );

      _markers[markerId] = marker;
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur création marqueur pour ${vendor.name}: $e');
      }

      // Fallback vers marqueur standard
      BitmapDescriptor icon;

      if (isCurrentUserVendor(vendor.id)) {
        icon =
            BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueMagenta);
      } else if (vendor.isCertified) {
        icon = vendor.markerIcon;
      } else {
        icon = BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed);
      }

      final marker = Marker(
        markerId: markerId,
        position: vendor.location,
        infoWindow: InfoWindow(
          title: vendor.name,
          snippet: vendor.category,
        ),
        icon: icon,
        onTap: () => showVendorDetails(vendor),
        zIndex: isCurrentUserVendor(vendor.id)
            ? 15
            : vendor.isCertified
                ? 5
                : 1,
      );

      _markers[markerId] = marker;
    }
  }

  Future<void> _createHybridMarkersInBatch(List<VendorMarker> vendors) async {
    // Séparer les vendeurs par type
    final currentUserVendor =
        vendors.where((v) => isCurrentUserVendor(v.id)).toList();
    final certifiedVendors = vendors
        .where((v) => v.isCertified && !isCurrentUserVendor(v.id))
        .toList();
    final standardVendors = vendors
        .where((v) => !v.isCertified && !isCurrentUserVendor(v.id))
        .toList();

    if (kDebugMode) {
      print('📊 Création des marqueurs:');
      print('   - Utilisateur actuel: ${currentUserVendor.length}');
      print('   - Certifiés: ${certifiedVendors.length}');
      print('   - Standards: ${standardVendors.length}');
    }

    // 1. Créer d'abord le marqueur de l'utilisateur actuel (s'il existe)
    for (var vendor in currentUserVendor) {
      await _addHybridVendorMarker(vendor);
    }

    // 2. Créer les marqueurs certifiés (avec photos potentielles)
    const int certifiedBatchSize = 3; // Plus petit batch car plus complexe
    for (int i = 0; i < certifiedVendors.length; i += certifiedBatchSize) {
      final end = (i + certifiedBatchSize < certifiedVendors.length)
          ? i + certifiedBatchSize
          : certifiedVendors.length;
      final batch = certifiedVendors.sublist(i, end);

      await Future.wait(batch.map((vendor) => _addHybridVendorMarker(vendor)));

      // Mettre à jour l'UI progressivement
      update();

      // Petit délai entre les batches
      if (end < certifiedVendors.length) {
        await Future.delayed(const Duration(milliseconds: 50));
      }
    }

    // 3. Créer les marqueurs standards (icônes uniquement, plus rapide)
    const int standardBatchSize = 10; // Plus grand batch car plus simple
    for (int i = 0; i < standardVendors.length; i += standardBatchSize) {
      final end = (i + standardBatchSize < standardVendors.length)
          ? i + standardBatchSize
          : standardVendors.length;
      final batch = standardVendors.sublist(i, end);

      await Future.wait(batch.map((vendor) => _addHybridVendorMarker(vendor)));

      // Mettre à jour l'UI
      update();
    }

    if (kDebugMode) {
      print('✅ Tous les marqueurs créés');
    }
  }

  Future<void> _addVendorMarker(VendorMarker vendor) async {
    final markerId = MarkerId('vendor_${vendor.id}');

    try {
      // Vérifier si c'est l'utilisateur actuel
      final isCurrentUser = isCurrentUserVendor(vendor.id);

      // Créer le widget personnalisé pour le marqueur
      final customMarkerWidget = CustomMarkerWidget(
        vendor: vendor,
        isCurrentUser: isCurrentUser,
      );

      // Convertir le widget en BitmapDescriptor
      final customIcon = await customMarkerWidget.toBitmapDescriptor(
        logicalSize: const Size(85, 105), // Taille logique du widget
        imageSize: const Size(
            170, 210), // Taille de l'image finale (2x pour la qualité)
        waitToRender: const Duration(
            milliseconds: 500), // Attendre le chargement des images
      );

      // Créer le marqueur avec l'icône personnalisée
      final marker = Marker(
        markerId: markerId,
        position: vendor.location,
        icon: customIcon,
        onTap: () => showVendorDetails(vendor),
        zIndex:
            isCurrentUser ? 10 : 1, // L'utilisateur actuel au-dessus des autres
      );

      _markers[markerId] = marker;
    } catch (e) {
      if (kDebugMode) {
        print(
            '❌ Erreur création marqueur personnalisé pour ${vendor.name}: $e');
      }

      // Fallback vers l'ancien système en cas d'erreur
      BitmapDescriptor icon;

      if (isCurrentUserVendor(vendor.id)) {
        icon =
            BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueMagenta);
      } else {
        icon = vendor.markerIcon;
      }

      final marker = Marker(
        markerId: markerId,
        position: vendor.location,
        infoWindow: InfoWindow(
          title: vendor.name,
          snippet: vendor.category,
        ),
        icon: icon,
        onTap: () => showVendorDetails(vendor),
      );

      _markers[markerId] = marker;
    }
  }

  // Update test data to include certification status
  Future<List<Map<String, dynamic>>> getUsersWithLocations() async {
    try {
      // Simulating network delay
      await Future.delayed(const Duration(milliseconds: 800));

      // Generate random users with locations around the current location
      List<Map<String, dynamic>> users = [];

      // Use dynamic categories from the loaded categories
      // Skip the first category as it's "Tous" (All)
      final availableCategories =
          categories.where((cat) => cat.id != 0).toList();

      // If no categories loaded, return empty list
      if (availableCategories.isEmpty) {
        if (kDebugMode) {
          print(
              '⚠️ Map: Aucune catégorie disponible pour générer les vendeurs');
        }
        return [];
      }

      // Extract category names for random assignment
      final categoryNames = availableCategories.map((cat) => cat.name).toList();

      // Base position (user's current location)
      final baseLat = currentLocation.latitude;
      final baseLng = currentLocation.longitude;

      for (int i = 1; i <= 15; i++) {
        // Create small random offsets to spread markers around
        final latOffset = (math.Random().nextDouble() - 0.5) * 0.025;
        final lngOffset = (math.Random().nextDouble() - 0.5) * 0.025;

        users.add({
          'id': 'user_$i',
          'name': 'Vendeur $i',
          'category': categoryNames[i % categoryNames.length],
          'latitude': baseLat + latOffset,
          'longitude': baseLng + lngOffset,
          'isOpen': false, // Not using online status anymore
          'imageUrl': null,
          'rating': 0.0, // Not using ratings anymore
          'totalReviews': math.Random().nextInt(200) + 10,
          'isFreeTrial': math.Random().nextBool(),
          'isCertified':
              math.Random().nextDouble() > 0.7, // 30% chance of being certified
        });
      }

      return users;
    } catch (e) {
      print('❌ Error getting users with locations: $e');
      return [];
    }
  }

  void searchVendors(String query) {
    if (isDisposed.value) return;

    // Débounce pour éviter trop d'appels
    Future.delayed(const Duration(milliseconds: 300), () {
      if (isDisposed.value) return;

      _performSearch(query);
    });
  }

  void _performSearch(String query) async {
    // Track search state
    isSearching = true;
    update();

    // Show/hide autocomplete based on query
    showAutocomplete = query.isNotEmpty;

    if (query.isEmpty) {
      // Reset everything if query is empty
      filteredVendors = vendors;
      autocompleteResults = [];
      isSearching = false;
      showAutocomplete = false;
      await _recreateAllMarkers();
      _saveCurrentState();
      update();
      return;
    }

    // Filter vendors
    filteredVendors = vendors
        .where((vendor) =>
            vendor.name.toLowerCase().contains(query.toLowerCase()) ||
            vendor.category.toLowerCase().contains(query.toLowerCase()))
        .toList();

    // Update markers to show only filtered vendors
    _markers.clear();
    await _addCurrentLocationMarker();

    for (var vendor in filteredVendors) {
      await _addHybridVendorMarker(vendor);
    }

    // Generate autocomplete suggestions
    final String lowerQuery = query.toLowerCase();
    List<String> results = [];

    // For username search (@)
    if (lowerQuery.startsWith('@')) {
      String usernameQuery = lowerQuery.substring(1); // Remove @ symbol

      // Get usernames that start with the query
      var exactMatches = vendors
          .where((v) => v.name.toLowerCase().startsWith(usernameQuery))
          .map((v) => '@${v.name}')
          .toSet();

      // Then get usernames that contain the query
      var partialMatches = vendors
          .where((v) =>
              !v.name.toLowerCase().startsWith(usernameQuery) &&
              v.name.toLowerCase().contains(usernameQuery))
          .map((v) => '@${v.name}')
          .toSet();

      // Combine and limit results
      results = [...exactMatches, ...partialMatches].take(5).toList();
    } else {
      // Normal search: include usernames, categories, and location names

      // Get exact matches first
      var exactMatches = <String>{};

      // Add username matches
      exactMatches.addAll(vendors
          .where((v) => v.name.toLowerCase().startsWith(lowerQuery))
          .map((v) => v.name));

      // Add category matches
      exactMatches.addAll(vendors
          .where((v) => v.category.toLowerCase().startsWith(lowerQuery))
          .map((v) => v.category));

      // Then get partial matches
      var partialMatches = <String>{};

      // Add username partial matches
      partialMatches.addAll(vendors
          .where((v) =>
              !v.name.toLowerCase().startsWith(lowerQuery) &&
              v.name.toLowerCase().contains(lowerQuery))
          .map((v) => v.name));

      // Add category partial matches
      partialMatches.addAll(vendors
          .where((v) =>
              !v.category.toLowerCase().startsWith(lowerQuery) &&
              v.category.toLowerCase().contains(lowerQuery))
          .map((v) => v.category));

      // Format username suggestions with @ symbol
      results = [...exactMatches, ...partialMatches]
          .map((result) {
            // If this is a username (not a category), add @ symbol
            if (vendors.any((v) => v.name == result)) {
              return '@$result';
            }
            return result;
          })
          .take(5)
          .toList();
    }

    autocompleteResults = results;
    isSearching = false;

    // Save current state
    _saveCurrentState();

    // Force UI update pour l'autocomplete
    update();
  }

  Future<void> selectAutocompleteResult(String result) async {
    if (result.startsWith('@')) {
      // Username search
      String username = result.substring(1);
      searchController.text = '@$username';

      // Filter to show only this user
      filteredVendors = vendors
          .where(
              (vendor) => vendor.name.toLowerCase() == username.toLowerCase())
          .toList();
    } else {
      // Category or other search
      searchController.text = result;

      // Filter to show matching vendors
      filteredVendors = vendors
          .where((vendor) =>
              vendor.name.toLowerCase().contains(result.toLowerCase()) ||
              vendor.category.toLowerCase().contains(result.toLowerCase()))
          .toList();
    }

    // Clear existing markers and add current location
    _markers.clear();
    await _addCurrentLocationMarker();

    // Add filtered vendors with proper async handling
    for (var vendor in filteredVendors) {
      await _addHybridVendorMarker(vendor);
    }

    // Hide autocomplete and update
    showAutocomplete = false;

    // Save current state
    _saveCurrentState();

    update();

    // Update controller position
    searchController.selection = TextSelection.fromPosition(
        TextPosition(offset: searchController.text.length));
  }

  Future<void> filterByCategory(String category) async {
    selectedCategory = category;

    // Clear search
    searchController.clear();
    autocompleteResults = [];
    showAutocomplete = false;

    // Apply filter
    if (category == 'all'.tr()) {
      filteredVendors = vendors;
    } else {
      filteredVendors = vendors.where((v) => v.category == category).toList();
    }

    // Update markers avec la nouvelle méthode
    await _recreateAllMarkers();

    // Save current state
    _saveCurrentState();

    update(); // Important: manually trigger UI update

    // Show snackbar with count information
    final count = filteredVendors.length;
    final message = category == 'all'.tr()
        ? 'map.vendors_found_total'.tr(namedArgs: {'count': count.toString()})
        : 'map.vendors_found_category'
            .tr(namedArgs: {'count': count.toString(), 'category': category});

    Get.snackbar(
      'map.filters_applied'.tr(),
      message,
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: Colors.black.withValues(alpha: 0.7),
      colorText: Colors.white,
      margin: const EdgeInsets.all(10),
      duration: const Duration(seconds: 2),
      borderRadius: 10,
      icon: Icon(category == 'all'.tr() ? Icons.list : Icons.filter_list,
          color: Colors.blue),
    );
  }

  void openTagView() {
    if (kDebugMode) {
      print('🏷️ Map: Ouverture de TagView avec les catégories locales');
    }

    // Navigation simple sans callback
    Get.toNamed(Routes.TAG, arguments: {'allCategories': categories});

    // La mise à jour se fera au retour via onResumed
  }

  void onResumed() {
    if (kDebugMode) {
      print('🔄 MapController: onResumed - Rechargement des catégories');
    }
    loadCategories();
  }

// Calcul d'itinéraire avec dégradé fluide incluant orange
  Future<void> calculateRoute(LatLng destination) async {
    try {
      isLoadingRoute = true;
      showRoute = true;
      routePoints = [];

      // Clear all markers except current location and destination
      _markers.clear();
      await _addCurrentLocationMarker();

      update(); // Update UI to show loading state

      // Show a temporary snackbar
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
              '${destination.longitude},${destination.latitude}'
              '?overview=full&geometries=geojson&steps=true'));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);

        if (data['routes'] != null && data['routes'].isNotEmpty) {
          final route = data['routes'][0];

          // Extract route coordinates
          final List coordinates = route['geometry']['coordinates'];
          routePoints = coordinates.map((coord) {
            return LatLng(coord[1] as double, coord[0] as double);
          }).toList();

          // Calculate distance and duration from OSRM
          final distance = route['distance'] as num;
          final duration = route['duration'] as num;

          // Format distance
          if (distance > 1000) {
            final km = distance / 1000;
            if (km > 10) {
              routeDistance = '${km.round()} km';
            } else {
              routeDistance = '${km.toStringAsFixed(1)} km';
            }
          } else {
            routeDistance = '${distance.toInt()} m';
          }

          // Format duration
          final minutes = (duration / 60).round();
          if (minutes >= 60) {
            final hours = minutes ~/ 60;
            final remainingMinutes = minutes % 60;
            routeDuration =
                '${hours}h ${remainingMinutes > 0 ? "${remainingMinutes}min" : ""}';
          } else {
            routeDuration = '$minutes min';
          }

          // Extract directions
          // [Code pour les instructions reste inchangé]

          // Clear any existing polylines
          _polylines.clear();

          // Définir les couleurs pour le dégradé
          List<Color> gradientColors = [
            Colors.blue[700]!,
            Colors.blue[500]!,
            Colors.blue[300]!,
            Colors.blue[200]!,
            Colors.orange[300]!,
            Colors.orange[500]!,
            Colors.orange[700]!,
          ];

          // APPROCHE OPTIMISÉE: Créer deux polylines superposées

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
          _polylines.add(shadowPolyline);

          // 2. Polyline principale pour un dégradé uniforme sans découpes
          // Au lieu de découper en plusieurs segments, nous utilisons une texture uniforme
          final mainPolyline = Polyline(
            polylineId: const PolylineId('route_main'),
            points: routePoints,
            color: Colors.blue[600]!, // Couleur de base
            width: 7,
            zIndex: 2,
            endCap: Cap.roundCap,
            startCap: Cap.roundCap,
            jointType: JointType.round,
            patterns: [
              PatternItem.dash(20), // 20 pixels colorés
              PatternItem.gap(0), // 0 pixel de gap (pas d'espace)
            ],
          );
          _polylines.add(mainPolyline);

          // 3. Créer un effet de dégradé avec de longues polylines transparentes qui se chevauchent
          // Plutôt que beaucoup de petits segments, utiliser quelques grands segments
          if (routePoints.length > 5) {
            int numSegments =
                5; // Moins de segments = moins de découpes visibles

            for (int i = 0; i < numSegments; i++) {
              // Segment qui commence au début et va jusqu'à un point variable selon i
              double endProgress = (i + 1) / numSegments;
              int endIdx = (endProgress * routePoints.length).toInt();
              endIdx = math.min(endIdx, routePoints.length - 1);

              // Calculer la couleur proportionnellement à la position dans le dégradé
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

              // Utiliser une largeur variable pour renforcer l'effet de profondeur
              double width = 6.0 - (i * 0.5);
              width = math.max(width, 3.0); // Pas en dessous de 3px

              Polyline segmentPolyline = Polyline(
                polylineId: PolylineId('route_segment_$i'),
                points: segmentPoints,
                color: segmentColor.withValues(alpha: 0.7), // Semi-transparent
                width: width.round(),
                zIndex: 3 + i, // Empilés les uns sur les autres
                endCap: Cap.roundCap,
                startCap: Cap.roundCap,
                jointType: JointType.round,
              );

              _polylines.add(segmentPolyline);
            }

            // 4. Ajouter un effet de halo lumineux sur la première partie de l'itinéraire
            int firstThird = (routePoints.length / 3).round();
            List<LatLng> startHighlightPoints = routePoints.sublist(
                0, math.min(firstThird, routePoints.length));

            if (startHighlightPoints.length >= 2) {
              Polyline highlightPolyline = Polyline(
                polylineId: const PolylineId('route_highlight'),
                points: startHighlightPoints,
                color: Colors.blue[300]!.withValues(alpha: 0.9),
                width: 4,
                zIndex: 10, // Au-dessus de tout le reste
                endCap: Cap.roundCap,
                startCap: Cap.roundCap,
                jointType: JointType.round,
              );

              _polylines.add(highlightPolyline);
            }
          } else {
            // Pour les routes très courtes, une simple polyline bleue est suffisante
            final simplePolyline = Polyline(
              polylineId: const PolylineId('route_simple'),
              points: routePoints,
              color: Colors.blue,
              width: 6,
              zIndex: 3,
              endCap: Cap.roundCap,
              startCap: Cap.roundCap,
              jointType: JointType.round,
            );

            _polylines.add(simplePolyline);
          }

          // Add route markers (start and end)
          _routeStartMarker = Marker(
            markerId: const MarkerId('route_start'),
            position: routePoints.first,
            icon:
                BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueBlue),
            infoWindow: const InfoWindow(title: 'Départ'),
            zIndex: 20, // Au-dessus de tout
          );

          _routeEndMarker = Marker(
            markerId: const MarkerId('route_end'),
            position: routePoints.last,
            icon:
                BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed),
            infoWindow: const InfoWindow(title: 'Destination'),
            zIndex: 20,
          );

          // Adjust map viewport to show the entire route
          if (mapController.value != null) {
            LatLngBounds bounds = _createBoundsFromPoints(routePoints);
            mapController.value!
                .animateCamera(CameraUpdate.newLatLngBounds(bounds, 50.0));
          }

          // Show success message
          Get.snackbar(
            'map.route_found'.tr(),
            'map.route_distance_duration'.tr(namedArgs: {
              'distance': routeDistance,
              'duration': routeDuration
            }),
            backgroundColor: Colors.green[800],
            colorText: Colors.white,
            snackPosition: SnackPosition.TOP,
            icon: const Icon(Icons.check_circle, color: Colors.white),
            duration: const Duration(seconds: 2),
          );
        }
      }
    } catch (e) {
      print('❌ Error calculating route: $e');
      Get.snackbar(
        'map.error'.tr(),
        'map.route_calculation_failed'.tr(),
        backgroundColor: Colors.red,
        colorText: Colors.white,
        icon: const Icon(Icons.error, color: Colors.white),
      );

      // Clear route display on error
      showRoute = false;
      _polylines.clear();
      _routeStartMarker = null;
      _routeEndMarker = null;
    } finally {
      isLoadingRoute = false;
      update(); // Important: manually trigger UI update
    }
  }

  // Helper method to create bounds from a list of points
  LatLngBounds _createBoundsFromPoints(List<LatLng> points) {
    double minLat = points.first.latitude;
    double maxLat = points.first.latitude;
    double minLng = points.first.longitude;
    double maxLng = points.first.longitude;

    for (LatLng point in points) {
      if (point.latitude < minLat) minLat = point.latitude;
      if (point.latitude > maxLat) maxLat = point.latitude;
      if (point.longitude < minLng) minLng = point.longitude;
      if (point.longitude > maxLng) maxLng = point.longitude;
    }

    return LatLngBounds(
      southwest: LatLng(minLat, minLng),
      northeast: LatLng(maxLat, maxLng),
    );
  }

  void centerOnLocation(LatLng location, {double zoom = 15.0}) {
    if (mapController.value != null) {
      mapController.value!.animateCamera(
        CameraUpdate.newCameraPosition(
          CameraPosition(
            target: location,
            zoom: zoom,
          ),
        ),
      );
      // Save current state when position changes
      _saveCurrentState();
    }
  }

  void stopRoute() async {
    showRoute = false;
    routePoints = [];
    routeDistance = '';
    routeDuration = '';
    routeInstructions = '';
    _polylines.clear();

    // Clear route markers
    _routeStartMarker = null;
    _routeEndMarker = null;

    // Restore all vendor markers
    await _recreateAllMarkers();

    update(); // Important: manually trigger UI update
  }

  void showVendorDetails(VendorMarker vendor) {
    // Activer l'indicateur de chargement de l'image
    isLoadingProfileImage = true;
    selectedVendor = vendor;
    update();

    // Center the map on the selected vendor
    if (mapController.value != null) {
      mapController.value!.animateCamera(
        CameraUpdate.newCameraPosition(
          CameraPosition(
            target: vendor.location,
            zoom: 15.0,
          ),
        ),
      );
    }

    // Simuler le chargement de l'image (si une URL d'image est fournie)
    if (vendor.imageUrl != null) {
      // Utiliser un délai pour simuler le chargement de l'image
      Future.delayed(const Duration(milliseconds: 800), () {
        isLoadingProfileImage = false;
        update();
      });
    } else {
      // Pas d'image à charger
      isLoadingProfileImage = false;
      update();
    }
  }

  void contactVendor(String vendorId) {
    if (!isUserLoggedIn) {
      Get.snackbar(
        'map.login_required'.tr(),
        'map.login_required_contact'.tr(),
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
      Get.toNamed(Routes.LOGIN);
      return;
    }

    // Navigate to messaging with the vendor
    Get.toNamed(Routes.MESSAGES, arguments: {
      'userId': vendorId,
      // Additional user info would be passed here
    });
  }

  Future<void> contactVendorWhatsApp(String vendorId) async {
    if (!isUserLoggedIn) {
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
      // Handle both real user IDs (e.g., "123") and fake IDs (e.g., "user_123")
      String cleanVendorId = vendorId;
      if (vendorId.startsWith('user_')) {
        cleanVendorId = vendorId.replaceAll('user_', '');
      }
      final vendorIdInt = int.tryParse(cleanVendorId);

      if (vendorIdInt == null) {
        Get.back(); // Dismiss loading
        Get.snackbar(
          'map.error'.tr(),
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
          'map.error'.tr(),
          'map.vendor_info_failed'.tr(),
          backgroundColor: Colors.red,
          colorText: Colors.white,
        );
        return;
      }

      final phoneNumber = profileData.mobileNumber;

      print('phoneNumber --------- $phoneNumber');
      print('vendorId --------- $vendorId');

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

      // Create WhatsApp URL without predefined message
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
            'map.error'.tr(),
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

      Get.snackbar(
        'map.error'.tr(),
        'map.general_error'.tr(namedArgs: {'error': e.toString()}),
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    }
  }

  Future<void> contactVendorCall(String vendorId) async {
    if (!isUserLoggedIn) {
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
      // Handle both real user IDs (e.g., "123") and fake IDs (e.g., "user_123")
      String cleanVendorId = vendorId;
      if (vendorId.startsWith('user_')) {
        cleanVendorId = vendorId.replaceAll('user_', '');
      }
      final vendorIdInt = int.tryParse(cleanVendorId);

      if (vendorIdInt == null) {
        Get.back(); // Dismiss loading
        Get.snackbar(
          'map.error'.tr(),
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
          'map.error'.tr(),
          'map.vendor_info_failed'.tr(),
          backgroundColor: Colors.red,
          colorText: Colors.white,
        );
        return;
      }

      final phoneNumber = profileData.mobileNumber;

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
          'map.error'.tr(),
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

      Get.snackbar(
        'map.error'.tr(),
        'map.general_error'.tr(namedArgs: {'error': e.toString()}),
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    }
  }

  void viewVendorProfile(String vendorId) {
    Get.toNamed(Routes.OTHERPROFILE, arguments: int.parse(vendorId));
  }

  // Method to apply dark mode to Google Maps when created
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
      print('❌ Error applying map style: $e');
    }
  }

  // Called when the map is created
  void onMapCreated(GoogleMapController controller) {
    mapController.value = controller;
    applyMapStyle();

    // Make sure to add current location marker
    _addCurrentLocationMarker();

    update();
  }

  @override
  void onClose() {
    try {
      isDisposed.value = true;

      if (kDebugMode) {
        print('🧹 MapController: Nettoyage en cours...');
      }

      try {
        if (_searchController.value != null) {
          _searchController.value!.removeListener(_onSearchChanged);
          _searchController.value!.dispose();
          _searchController.value = null;
        }
      } catch (e) {
        if (kDebugMode) {
          print('⚠️ Erreur lors de la disposition du searchController: $e');
        }
      }

      // Dispose Google Maps controller safely
      try {
        if (mapController.value != null) {
          mapController.value!.dispose();
        }
      } catch (e) {
        if (kDebugMode) print('⚠️ Erreur dispose mapController: $e');
      }

      // Clear collections
      _markers.clear();
      _polylines.clear();
      vendors.clear();
      filteredVendors.clear();
      autocompleteResults.clear();
      routePoints.clear();

      if (kDebugMode) {
        print('✅ MapController: Nettoyage terminé');
      }
    } catch (e) {
      if (kDebugMode) {
        print('⚠️ MapController: Erreur lors du nettoyage: $e');
      }
    }

    super.onClose();
  }

  // Restore state if user recently switched apps
  void _restoreStateIfNeeded() {
    if (!_lifecycleService.hasRecentlySwitchedApps) return;

    try {
      // Restore search text
      final savedSearchText =
          _lifecycleService.getState<String>('map_search_text');
      if (savedSearchText != null && savedSearchText.isNotEmpty) {
        searchController.text = savedSearchText;
      }

      // Restore selected category
      final savedCategory =
          _lifecycleService.getState<String>('map_selected_category');
      if (savedCategory != null) {
        selectedCategory = savedCategory;
      }

      // Restore autocomplete state
      final savedShowAutocomplete =
          _lifecycleService.getState<bool>('map_show_autocomplete');
      if (savedShowAutocomplete != null) {
        showAutocomplete = savedShowAutocomplete;
      }

      final savedAutocompleteResults =
          _lifecycleService.getState<List<String>>('map_autocomplete_results');
      if (savedAutocompleteResults != null) {
        autocompleteResults = savedAutocompleteResults;
      }

      // Restore current location
      final savedLatitude =
          _lifecycleService.getState<double>('map_current_latitude');
      final savedLongitude =
          _lifecycleService.getState<double>('map_current_longitude');
      if (savedLatitude != null && savedLongitude != null) {
        currentLocation = LatLng(savedLatitude, savedLongitude);
      }

      // Restore camera position
      final savedCameraLat =
          _lifecycleService.getState<double>('map_camera_latitude');
      final savedCameraLng =
          _lifecycleService.getState<double>('map_camera_longitude');
      final savedCameraZoom =
          _lifecycleService.getState<double>('map_camera_zoom');
      if (savedCameraLat != null &&
          savedCameraLng != null &&
          savedCameraZoom != null) {
        initialCameraPosition = CameraPosition(
          target: LatLng(savedCameraLat, savedCameraLng),
          zoom: savedCameraZoom,
        );

        // If map controller is already available, update camera
        if (mapController.value != null) {
          mapController.value!.animateCamera(
            CameraUpdate.newCameraPosition(initialCameraPosition),
          );
        }
      }

      // Restore route state
      final savedShowRoute = _lifecycleService.getState<bool>('map_show_route');
      if (savedShowRoute != null) {
        showRoute = savedShowRoute;
      }

      final savedRouteDistance =
          _lifecycleService.getState<String>('map_route_distance');
      if (savedRouteDistance != null) {
        routeDistance = savedRouteDistance;
      }

      final savedRouteDuration =
          _lifecycleService.getState<String>('map_route_duration');
      if (savedRouteDuration != null) {
        routeDuration = savedRouteDuration;
      }

      // Restore selected vendor
      final savedVendorId =
          _lifecycleService.getState<String>('map_selected_vendor_id');
      if (savedVendorId != null) {
        try {
          selectedVendor = vendors.firstWhere((v) => v.id == savedVendorId);
        } catch (e) {
          selectedVendor = null;
        }
      }

      if (kDebugMode) {
        print('✅ Map: État restauré depuis AppLifecycleService');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Map: Erreur lors de la restauration d\'état: $e');
      }
    }
  }

  // Save current state to AppLifecycleService
  void _saveCurrentState() {
    try {
      // Save search state
      _lifecycleService.saveState('map_search_text', searchController.text);
      _lifecycleService.saveState('map_selected_category', selectedCategory);
      _lifecycleService.saveState('map_show_autocomplete', showAutocomplete);
      _lifecycleService.saveState(
          'map_autocomplete_results', autocompleteResults);

      // Save current location
      _lifecycleService.saveState(
          'map_current_latitude', currentLocation.latitude);
      _lifecycleService.saveState(
          'map_current_longitude', currentLocation.longitude);

      // Save camera position if available
      if (mapController.value != null) {
        mapController.value!
            .getLatLng(ScreenCoordinate(x: 0, y: 0))
            .then((center) {
          _lifecycleService.saveState('map_camera_latitude', center.latitude);
          _lifecycleService.saveState('map_camera_longitude', center.longitude);
        }).catchError((e) {
          // Fallback to current location if getLatLng fails
          _lifecycleService.saveState(
              'map_camera_latitude', currentLocation.latitude);
          _lifecycleService.saveState(
              'map_camera_longitude', currentLocation.longitude);
        });

        mapController.value!.getZoomLevel().then((zoom) {
          _lifecycleService.saveState('map_camera_zoom', zoom);
        }).catchError((e) {
          _lifecycleService.saveState('map_camera_zoom', 14.0);
        });
      }

      // Save route state
      _lifecycleService.saveState('map_show_route', showRoute);
      _lifecycleService.saveState('map_route_distance', routeDistance);
      _lifecycleService.saveState('map_route_duration', routeDuration);

      // Save selected vendor
      if (selectedVendor != null) {
        _lifecycleService.saveState(
            'map_selected_vendor_id', selectedVendor!.id);
      }

      if (kDebugMode) {
        print('💾 Map: État sauvegardé vers AppLifecycleService');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Map: Erreur lors de la sauvegarde d\'état: $e');
      }
    }
  }
}
