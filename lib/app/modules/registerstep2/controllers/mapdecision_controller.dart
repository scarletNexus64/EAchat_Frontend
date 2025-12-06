import 'package:flutter/material.dart';
import 'package:get/get.dart' hide Trans;
import 'package:easy_localization/easy_localization.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:sliding_up_panel/sliding_up_panel.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:math';
import 'package:geolocator/geolocator.dart';
import 'package:connectivity_plus/connectivity_plus.dart'; // Ajoutez cette dépendance
import 'package:shared_preferences/shared_preferences.dart'; // Ajoutez cette dépendance
import 'package:eachat/app/utils/constants/map_styles.dart';

class MapdecisionController extends GetxController
    with GetSingleTickerProviderStateMixin {
  // Controllers
  Rx<GoogleMapController?> mapController = Rx<GoogleMapController?>(null);
  final searchController = TextEditingController();
  final placeNameController = TextEditingController();
  final panelController = PanelController();

  // Animation controller pour le marker pulse
  late AnimationController pulseAnimationController;
  late Animation<double> pulseAnimation;

  // Observable values
  final selectedPosition =
      LatLng(4.0511, 9.7679).obs; // Position par défaut (Douala)
  final selectedPlace = ''.obs;
  final isLoading = false.obs;
  final isEditMode = false.obs;
  final panelExpanded = true.obs; // Panneau ouvert par défaut
  final placeNameEdited =
      false.obs; // Pour savoir si l'utilisateur a modifié le nom du lieu
  final isOffline = false.obs; // Pour détecter les problèmes de connectivité

  // Marqueur sélectionné - utilisation d'un RxSet pour assurer la réactivité
  final markers = RxSet<Marker>({});

  // Place details
  String placeName = '';
  String placeAddress = '';
  double latitude = 0.0;
  double longitude = 0.0;

  // Contrôle de la carte
  final initialZoom = 15.0.obs;
  final cameraPosition = Rx<CameraPosition>(
    CameraPosition(
      target: LatLng(4.0511, 9.7679),
      zoom: 15.0,
    ),
  );

  // État de la carte
  final mapReady = false.obs;
  final mapError = ''.obs;

  // Cache local pour les recherches récentes
  Map<String, List<Map<String, dynamic>>> _searchCache = {};
  Map<String, Map<String, dynamic>> _reverseGeocodeCache = {};

  @override
  void onInit() {
    super.onInit();
    print("🔄 Initialisation du MapdecisionController");

    // Initialiser l'animation
    pulseAnimationController = AnimationController(
      vsync: this,
      duration: Duration(seconds: 1),
    )..repeat(reverse: true);

    pulseAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: pulseAnimationController,
        curve: Curves.easeInOut,
      ),
    );

    // Écouter les changements dans le champ de texte du lieu
    placeNameController.addListener(() {
      if (placeNameController.text != selectedPlace.value) {
        placeNameEdited.value = true;
      }
    });

    // Vérifier la connectivité
    _checkConnectivity();

    // Écouter les changements de connectivité
    Connectivity().onConnectivityChanged.listen((result) {
      isOffline.value = (result == ConnectivityResult.none);
      if (!isOffline.value) {
        // Si on récupère la connexion, on peut réessayer les opérations qui ont échoué
        print("📶 Connexion internet rétablie");
      } else {
        print("📶 Connexion internet perdue");
      }
    });

    // Vérifier si des arguments initiaux sont disponibles
    if (Get.arguments != null && Get.arguments is Map) {
      try {
        final args = Get.arguments as Map;
        if (args.containsKey('initialPosition')) {
          final initialPos = args['initialPosition'] as Map;

          // Définir la position initiale
          double lat = initialPos['latitude'] ?? 4.0511;
          double lng = initialPos['longitude'] ?? 9.7679;
          String name = initialPos['name'] ?? '';

          print("📍 Position initiale: $lat, $lng ($name)");

          selectedPosition.value = LatLng(lat, lng);
          selectedPlace.value = name;
          searchController.text = name;
          placeNameController.text = name;
          isEditMode.value = true;

          // Mettre à jour les valeurs stockées
          latitude = lat;
          longitude = lng;
          placeName = name;

          // Initialiser la position de la caméra
          cameraPosition.value = CameraPosition(
            target: selectedPosition.value,
            zoom: initialZoom.value,
          );

          // Créer un marqueur rouge initial (même si la carte n'est pas encore prête)
          _addRedMarker(LatLng(lat, lng), name);
        }
      } catch (e) {
        print("❌ Erreur lors de l'initialisation avec arguments: $e");
      }
    }

    // Charger le cache local des recherches précédentes
    _loadSearchCache();

    // Toujours tenter d'obtenir la position actuelle avec un délai
    Future.delayed(Duration(milliseconds: 1000), () {
      getCurrentLocation();
    });
  }

  @override
  void onClose() {
    pulseAnimationController.dispose();
    searchController.dispose();
    placeNameController.dispose();
    if (mapController.value != null) {
      mapController.value!.dispose();
    }
    super.onClose();
  }

  // Vérifier la connectivité
  Future<void> _checkConnectivity() async {
    var connectivityResult = await Connectivity().checkConnectivity();
    isOffline.value = (connectivityResult == ConnectivityResult.none);
    print(
        "📶 État de la connexion: ${isOffline.value ? 'Hors ligne' : 'En ligne'}");
  }

  // Charger le cache local
  Future<void> _loadSearchCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final searchCacheJson = prefs.getString('search_cache');
      final geocodeCacheJson = prefs.getString('geocode_cache');

      if (searchCacheJson != null) {
        final Map<String, dynamic> decoded = json.decode(searchCacheJson);
        _searchCache = decoded.map((key, value) => MapEntry(
            key,
            (value as List)
                .map((item) => Map<String, dynamic>.from(item as Map))
                .toList()));
        print("📦 Cache de recherche chargé: ${_searchCache.length} entrées");
      }

      if (geocodeCacheJson != null) {
        final Map<String, dynamic> decoded = json.decode(geocodeCacheJson);
        _reverseGeocodeCache = decoded.map((key, value) =>
            MapEntry(key, Map<String, dynamic>.from(value as Map)));
        print(
            "📦 Cache de géocodage chargé: ${_reverseGeocodeCache.length} entrées");
      }
    } catch (e) {
      print("❌ Erreur lors du chargement du cache: $e");
    }
  }

  // Sauvegarder le cache local
  Future<void> _saveSearchCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      // Limiter la taille du cache (garder uniquement les 50 dernières entrées)
      if (_searchCache.length > 50) {
        final keys = _searchCache.keys.toList();
        keys.sort((a, b) =>
            _searchCache[a]!.length.compareTo(_searchCache[b]!.length));
        for (int i = 0; i < keys.length - 50; i++) {
          _searchCache.remove(keys[i]);
        }
      }

      if (_reverseGeocodeCache.length > 50) {
        final keys = _reverseGeocodeCache.keys.toList();
        final keysToRemove = keys.sublist(0, keys.length - 50);
        for (var key in keysToRemove) {
          _reverseGeocodeCache.remove(key);
        }
      }

      await prefs.setString('search_cache', json.encode(_searchCache));
      await prefs.setString('geocode_cache', json.encode(_reverseGeocodeCache));
      print("📦 Cache sauvegardé");
    } catch (e) {
      print("❌ Erreur lors de la sauvegarde du cache: $e");
    }
  }

  // Méthode spécifique pour ajouter un marqueur rouge
  void _addRedMarker(LatLng position, String title) {
    print(
        "🔴 Ajout d'un marqueur rouge à: ${position.latitude}, ${position.longitude}");

    final newMarker = Marker(
      markerId: MarkerId('selected_location'),
      position: position,
      infoWindow:
          InfoWindow(title: title.isEmpty ? 'Emplacement sélectionné' : title),
      icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed),
      zIndex: 1,
      visible: true,
    );

    // Mettre à jour le jeu de marqueurs
    markers.clear();
    markers.add(newMarker);
    markers.refresh(); // Important pour forcer la mise à jour de l'interface

    print("✅ Marqueur ajouté - Nombre total: ${markers.length}");
  }

  // Obtenir la position actuelle de l'utilisateur
  Future<void> getCurrentLocation() async {
    try {
      isLoading.value = true;
      print("🔍 Récupération de la position actuelle...");

      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        print("⚠️ Service de localisation désactivé");
        Get.snackbar(
          'location.location_service_disabled'.tr(),
          'map.location_service_disabled_msg'.tr(),
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.red,
          colorText: Colors.white,
        );
        isLoading.value = false;
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          print("⚠️ Permission de localisation refusée");
          Get.snackbar(
            'map.permission_denied'.tr(),
            'map.location_permission_required'.tr(),
            snackPosition: SnackPosition.BOTTOM,
            backgroundColor: Colors.red,
            colorText: Colors.white,
          );
          isLoading.value = false;
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        print("⚠️ Permission de localisation refusée définitivement");
        Get.snackbar(
          'map.permanent_permission_denied'.tr(),
          'map.enable_permissions_in_settings'.tr(),
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.red,
          colorText: Colors.white,
        );
        isLoading.value = false;
        return;
      }

      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );

      selectedPosition.value = LatLng(position.latitude, position.longitude);

      print('✅ Position obtenue: ${position.latitude}, ${position.longitude}');

      // Mettre à jour la caméra
      if (mapController.value != null && mapReady.value) {
        print("🔄 Animation de la caméra vers la position actuelle");
        await mapController.value!.animateCamera(
          CameraUpdate.newCameraPosition(
            CameraPosition(
              target: selectedPosition.value,
              zoom: initialZoom.value,
            ),
          ),
        );
      } else {
        print("🔄 Mise à jour de la position de caméra initiale");
        cameraPosition.value = CameraPosition(
          target: selectedPosition.value,
          zoom: initialZoom.value,
        );
      }

      // Ajouter un marqueur rouge à la position actuelle
      _addRedMarker(selectedPosition.value, 'Ma position actuelle');

      // Obtenir l'adresse à partir des coordonnées
      await getAddressFromCoordinates(position.latitude, position.longitude);
    } catch (e) {
      print('❌ Erreur lors de la récupération de la position: $e');
      Get.snackbar(
        'map.error'.tr(),
        'map.cannot_get_current_location'.tr(),
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    } finally {
      isLoading.value = false;
    }
  }

  // Recherche de lieux avec Nominatim API (OpenStreetMap)
  Future<List<Map<String, dynamic>>> searchPlaces(String query) async {
    if (query.length < 3) return [];

    // Vérifier d'abord dans le cache
    if (_searchCache.containsKey(query)) {
      print("📦 Résultats trouvés dans le cache pour: $query");
      return _searchCache[query]!;
    }

    // Si nous sommes hors ligne, retourner une liste vide
    if (isOffline.value) {
      print("📶 Mode hors ligne: recherche désactivée");
      Get.snackbar(
        'map.offline_mode'.tr(),
        'map.search_requires_internet'.tr(),
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.orange,
        colorText: Colors.white,
      );
      return [];
    }

    try {
      print("🔍 Recherche de lieux OSM: $query");

      // Utiliser l'API Nominatim de OpenStreetMap avec prise en charge du Cameroun
      final response = await http.get(
          Uri.parse(
              'https://nominatim.openstreetmap.org/search?q=$query&countrycodes=cm&format=json&addressdetails=1&limit=10'),
          headers: {
            'User-Agent': 'NgomaMobileApp/1.0', // Obligatoire pour Nominatim
          }).timeout(Duration(
          seconds: 5)); // Timeout court pour éviter les attentes prolongées

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        print("✅ ${data.length} suggestions trouvées");

        final results = data.map((place) {
          return {
            'place_id': place['place_id'].toString(),
            'name': place['name'] ?? place['display_name'].split(',')[0],
            'address': place['display_name'],
            'lat': double.parse(place['lat']),
            'lon': double.parse(place['lon']),
          };
        }).toList();

        // Sauvegarder dans le cache
        _searchCache[query] = results;
        _saveSearchCache();

        return results;
      } else {
        print("⚠️ Status code: ${response.statusCode}");
        return _getFallbackSearchResults(query);
      }
    } catch (e) {
      print('❌ Erreur de recherche de lieu: $e');
      return _getFallbackSearchResults(query);
    }
  }

  // Résultats de recherche de secours en cas d'échec
  List<Map<String, dynamic>> _getFallbackSearchResults(String query) {
    print("🔄 Utilisation des résultats de recherche de secours");

    // Points d'intérêt prédéfinis pour Yaoundé
    final fallbackPOIs = [
      {
        'place_id': 'fb_1',
        'name': 'Centre-ville de Yaoundé',
        'address': 'Centre-ville, Yaoundé, Cameroun',
        'lat': 3.8667,
        'lon': 11.5167,
      },
      {
        'place_id': 'fb_2',
        'name': 'Bastos',
        'address': 'Bastos, Yaoundé, Cameroun',
        'lat': 3.8960,
        'lon': 11.5137,
      },
      {
        'place_id': 'fb_3',
        'name': 'Marché Central',
        'address': 'Marché Central, Yaoundé, Cameroun',
        'lat': 3.8658,
        'lon': 11.5212,
      },
      {
        'place_id': 'fb_4',
        'name': 'Quartier du Lac',
        'address': 'Quartier du Lac, Yaoundé, Cameroun',
        'lat': 3.8522,
        'lon': 11.5011,
      },
    ];

    // Filtrer les résultats selon la requête
    final filteredResults = fallbackPOIs
        .where((poi) =>
            poi['name'].toString().toLowerCase().contains(query.toLowerCase()))
        .toList();

    return filteredResults;
  }

  // Quand un lieu est sélectionné dans les résultats
  void onPlaceSelected(Map<String, dynamic> place) async {
    print("🔍 Lieu sélectionné: ${place['name']}");

    // Mettre à jour immédiatement le texte affiché
    searchController.text = place['name'];
    selectedPlace.value = place['name'];
    placeNameController.text =
        place['name']; // Mettre à jour le champ de texte du panneau
    placeNameEdited.value = false; // Réinitialiser l'état d'édition
    placeAddress = place['address'];

    try {
      isLoading.value = true;

      // Les coordonnées sont déjà disponibles dans la réponse de Nominatim
      latitude = place['lat'];
      longitude = place['lon'];
      selectedPosition.value = LatLng(latitude, longitude);

      print("📍 Coordonnées du lieu: $latitude, $longitude");

      // Mettre à jour la caméra
      if (mapController.value != null && mapReady.value) {
        await mapController.value!.animateCamera(
          CameraUpdate.newCameraPosition(
            CameraPosition(
              target: selectedPosition.value,
              zoom: initialZoom.value,
            ),
          ),
        );
      }

      // Ajouter un marqueur rouge à l'emplacement sélectionné
      _addRedMarker(selectedPosition.value, selectedPlace.value);
    } catch (e) {
      print('❌ Erreur lors de la récupération des détails du lieu: $e');
    } finally {
      isLoading.value = false;
    }

    // S'assurer que le panneau est ouvert
    if (!panelExpanded.value) {
      panelController.open();
      panelExpanded.value = true;
    }
  }

  // Quand la carte est tapée directement
  void onMapTap(LatLng latLng) {
    print("👆 Tap sur la carte: ${latLng.latitude}, ${latLng.longitude}");
    selectedPosition.value = latLng;

    // Mettre à jour les coordonnées
    latitude = latLng.latitude;
    longitude = latLng.longitude;

    // Ajouter immédiatement un marqueur rouge
    _addRedMarker(
        latLng,
        selectedPlace.value.isNotEmpty
            ? selectedPlace.value
            : 'Emplacement sélectionné');

    // Ensuite, obtenir l'adresse pour ce point
    getAddressFromCoordinates(latLng.latitude, latLng.longitude);

    // S'assurer que le panneau est ouvert
    if (!panelExpanded.value) {
      panelController.open();
      panelExpanded.value = true;
    }
  }

  // Géocodage inversé avec Nominatim
  Future<void> getAddressFromCoordinates(double lat, double lng) async {
    // Clé de cache unique pour ces coordonnées
    final String cacheKey =
        '${lat.toStringAsFixed(5)},${lng.toStringAsFixed(5)}';

    // Vérifier dans le cache local d'abord
    if (_reverseGeocodeCache.containsKey(cacheKey)) {
      print("📦 Adresse trouvée dans le cache pour: $lat, $lng");
      final cachedData = _reverseGeocodeCache[cacheKey]!;

      placeName = cachedData['name'];
      placeAddress = cachedData['address'];

      selectedPlace.value = placeName;
      searchController.text = placeName;

      // Ne mettre à jour le champ de texte du panneau que si l'utilisateur ne l'a pas encore modifié
      if (!placeNameEdited.value) {
        placeNameController.text = placeName;
      }

      // Mettre à jour le marqueur avec le nom correct de l'emplacement
      _addRedMarker(selectedPosition.value, placeName);
      return;
    }

    // Si mode hors ligne, utiliser les noms de lieux génériques
    if (isOffline.value) {
      print("📶 Mode hors ligne: utilisation d'un nom générique");
      _useGenericPlaceName(lat, lng);
      return;
    }

    try {
      print("🔍 Récupération de l'adresse avec OSM pour: $lat, $lng");

      // Sauvegarder les coordonnées
      latitude = lat;
      longitude = lng;

      // Utiliser l'API de géocodage inversé de Nominatim
      final response = await http.get(
          Uri.parse(
              'https://nominatim.openstreetmap.org/reverse?lat=$lat&lon=$lng&format=json&addressdetails=1'),
          headers: {
            'User-Agent': 'NgomaMobileApp/1.0', // Obligatoire pour Nominatim
          }).timeout(Duration(
          seconds: 5)); // Timeout court pour éviter les attentes prolongées

      if (response.statusCode == 200) {
        final data = json.decode(response.body);

        if (data != null && data.containsKey('display_name')) {
          final String formattedAddress = data['display_name'];

          // Extraire le nom du lieu en utilisant des composants d'adresse
          String name = '';

          // Essayer d'extraire un nom plus significatif des détails d'adresse
          if (data.containsKey('address')) {
            final address = data['address'];
            if (address.containsKey('amenity')) {
              name = address['amenity'];
            } else if (address.containsKey('road')) {
              name = address['road'];
            } else if (address.containsKey('neighbourhood')) {
              name = address['neighbourhood'];
            } else if (address.containsKey('suburb')) {
              name = address['suburb'];
            } else {
              // Utiliser le premier composant de l'adresse formatée
              List<String> addressComponents = formattedAddress.split(',');
              name = addressComponents[0].trim();
            }
          } else {
            // Utiliser le premier composant de l'adresse formatée
            List<String> addressComponents = formattedAddress.split(',');
            name = addressComponents[0].trim();
          }

          placeName = name;

          // Pour l'adresse, utiliser les 2-3 premiers composants
          List<String> addressComponents = formattedAddress.split(',');
          placeAddress = addressComponents
              .take(min(3, addressComponents.length))
              .join(', ')
              .trim();

          // Mettre à jour l'interface
          selectedPlace.value = placeName;
          searchController.text = placeName;

          // Ne mettre à jour le champ de texte du panneau que si l'utilisateur ne l'a pas encore modifié
          if (!placeNameEdited.value) {
            placeNameController.text = placeName;
          }

          print("✅ Adresse trouvée: $placeName");

          // Mettre à jour le marqueur avec le nom correct de l'emplacement
          _addRedMarker(selectedPosition.value, placeName);

          // Sauvegarder dans le cache
          _reverseGeocodeCache[cacheKey] = {
            'name': placeName,
            'address': placeAddress,
          };
          _saveSearchCache();
        } else {
          print("⚠️ Réponse Nominatim invalide");
          _useGenericPlaceName(lat, lng);
        }
      } else {
        print("⚠️ Status code géocodage: ${response.statusCode}");
        _useGenericPlaceName(lat, lng);
      }
    } catch (e) {
      print('❌ Erreur lors de la récupération de l\'adresse: $e');
      _useGenericPlaceName(lat, lng);
    }
  }

  // Utiliser un nom de lieu générique si le géocodage échoue
  void _useGenericPlaceName(double lat, double lng) {
    // Générer un nom basé sur les coordonnées
    final String areaName = _getAreaNameFromCoordinates(lat, lng);
    placeName = areaName;
    placeAddress = '$areaName, Yaoundé, Cameroun';

    selectedPlace.value = placeName;
    searchController.text = placeName;

    if (!placeNameEdited.value) {
      placeNameController.text = placeName;
    }

    // Mettre à jour le marqueur
    _addRedMarker(selectedPosition.value, placeName);

    // Sauvegarder dans le cache
    final String cacheKey =
        '${lat.toStringAsFixed(5)},${lng.toStringAsFixed(5)}';
    _reverseGeocodeCache[cacheKey] = {
      'name': placeName,
      'address': placeAddress,
    };
    _saveSearchCache();
  }

  // Obtenir un nom de zone approximatif basé sur les coordonnées
  String _getAreaNameFromCoordinates(double lat, double lng) {
    // Coordonnées de référence pour les quartiers principaux de Yaoundé
    final Map<String, Map<String, dynamic>> yaoundeAreas = {
      'Bastos': {'lat': 3.8960, 'lon': 11.5137, 'radius': 0.8},
      'Centre-ville': {'lat': 3.8667, 'lon': 11.5167, 'radius': 0.8},
      'Mfandena': {'lat': 3.8833, 'lon': 11.5333, 'radius': 0.7},
      'Nsimeyong': {'lat': 3.8389, 'lon': 11.4889, 'radius': 0.7},
      'Ngousso': {'lat': 3.9000, 'lon': 11.5333, 'radius': 0.7},
      'Mvog-Mbi': {'lat': 3.8500, 'lon': 11.5167, 'radius': 0.6},
      'Biyem-Assi': {'lat': 3.8333, 'lon': 11.4833, 'radius': 0.8},
    };

    // Trouver le quartier le plus proche
    double minDistance = double.infinity;
    String nearestArea = 'Emplacement personnalisé';

    yaoundeAreas.forEach((name, area) {
      final double distance =
          _calculateDistance(lat, lng, area['lat'], area['lon']);

      if (distance < minDistance) {
        minDistance = distance;
        nearestArea = name;
      }
    });

    // Vérifier si nous sommes dans le rayon du quartier
    final areaInfo = yaoundeAreas[nearestArea];
    if (minDistance <= areaInfo!['radius']) {
      return 'Près de $nearestArea';
    }

    return 'Emplacement personnalisé';
  }

  // Calculer la distance entre deux points en km
  double _calculateDistance(
      double lat1, double lon1, double lat2, double lon2) {
    const double p = 0.017453292519943295; // Math.PI / 180
    final double a = 0.5 -
        cos((lat2 - lat1) * p) / 2 +
        cos(lat1 * p) * cos(lat2 * p) * (1 - cos((lon2 - lon1) * p)) / 2;
    return 12742 * asin(sqrt(a)); // 2 * R; R = 6371 km
  }

  // Contrôles de zoom
  void zoomIn() {
    if (mapController.value != null && mapReady.value) {
      print("🔍 Zoom in");
      mapController.value!.animateCamera(CameraUpdate.zoomIn());
    }
  }

  void zoomOut() {
    if (mapController.value != null && mapReady.value) {
      print("🔍 Zoom out");
      mapController.value!.animateCamera(CameraUpdate.zoomOut());
    }
  }

  // Centrer sur la position de l'utilisateur
  void centerOnUserLocation() {
    print("🔍 Centrage sur la position de l'utilisateur");
    getCurrentLocation();
  }

  // Basculer l'état du panneau
  void togglePanel() {
    print("🔍 Toggle panneau: ${panelExpanded.value ? 'fermer' : 'ouvrir'}");
    if (panelExpanded.value) {
      panelController.close();
    } else {
      panelController.open();
    }
    panelExpanded.value = !panelExpanded.value;
  }

// Confirmer la sélection et retourner à l'écran précédent
  void confirmSelection() {
    // Utiliser le nom personnalisé si l'utilisateur l'a modifié
    String finalPlaceName = placeNameController.text.isNotEmpty
        ? placeNameController.text
        : selectedPlace.value;

    if (finalPlaceName.isEmpty) {
      Get.snackbar(
        'map.information_missing'.tr(),
        'map.please_enter_location_name'.tr(),
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.amber,
        colorText: Colors.black,
      );
      return;
    }

    // Préparer les données à retourner
    final locationData = {
      'name': finalPlaceName,
      'address': placeAddress,
      'latitude': latitude,
      'longitude': longitude,
    };

    print("✅ Sélection confirmée: $locationData");

    // Retourner les données à l'écran précédent
    Get.back(result: locationData);
  }

  // Indiquer que la carte est prête
  void onMapCreated(GoogleMapController controller) {
    print("🗺️ Carte Google Maps créée");
    mapController.value = controller;
    mapReady.value = true;

    // Appliquer le style sombre
    applyMapStyle();

    // Si nous avons déjà une position, s'assurer que le marqueur est affiché
    _addRedMarker(
        selectedPosition.value,
        selectedPlace.value.isNotEmpty
            ? selectedPlace.value
            : 'Emplacement sélectionné');
  }

  // Appliquer le style à la carte
  Future<void> applyMapStyle() async {
    if (mapController.value == null) return;

    try {
      print("🎨 Application du style sombre à la carte");
      // Use the centralized dark map style from MapStyles
      await mapController.value!.setMapStyle(MapStyles.darkMapStyle);
      print("✅ Style appliqué à la carte");
    } catch (e) {
      print('❌ Erreur lors de l\'application du style à la carte: $e');
      mapError.value = e.toString();
    }
  }

  // Récupérer une adresse approximative à partir de coordonnées (méthode hors ligne)
  String _getApproximateAddressFromCoordinates(double lat, double lng) {
    // Si nous sommes près de Yaoundé
    if (lat > 3.8 && lat < 4.0 && lng > 11.4 && lng < 11.6) {
      // Calculer la distance par rapport au centre-ville
      final distanceToCenter = _calculateDistance(lat, lng, 3.8667, 11.5167);
      if (distanceToCenter < 3) {
        return 'À proximité du centre de Yaoundé';
      } else if (distanceToCenter < 5) {
        return 'Périphérie de Yaoundé';
      } else {
        return 'Région de Yaoundé';
      }
    }
    // Si nous sommes près de Douala
    else if (lat > 4.0 && lat < 4.2 && lng > 9.6 && lng < 9.8) {
      return 'Région de Douala';
    }
    // Sinon retourner une description générique
    else {
      return 'Emplacement au Cameroun';
    }
  }

  // Formater les coordonnées en DMS (degrés, minutes, secondes)
  String _formatCoordinatesDMS(double lat, double lng) {
    String formatDMS(double coordinate, {bool isLatitude = true}) {
      final String direction = isLatitude
          ? (coordinate >= 0 ? "N" : "S")
          : (coordinate >= 0 ? "E" : "W");

      coordinate = coordinate.abs();
      final int degrees = coordinate.floor();
      final double minutesDecimal = (coordinate - degrees) * 60;
      final int minutes = minutesDecimal.floor();
      final int seconds = ((minutesDecimal - minutes) * 60).round();

      return "$degrees°$minutes'$seconds\"$direction";
    }

    return "${formatDMS(lat, isLatitude: true)}, ${formatDMS(lng, isLatitude: false)}";
  }

  // Gestion des erreurs récurrentes
  void handleRecurringError(String message) {
    // Éviter d'afficher plusieurs fois la même erreur
    if (!isOffline.value) {
      isOffline.value = true;
      Get.snackbar(
        'map.connection_problem'.tr(),
        'map.offline_mode_activated'.tr(),
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.orange,
        colorText: Colors.white,
        duration: Duration(seconds: 3),
      );
    }
  }
}
