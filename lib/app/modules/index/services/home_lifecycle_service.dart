import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:eachat/app/data/models/ngoma_product.dart';
import 'package:eachat/app/data/models/ngoma_category.dart' as cat;
import '../controllers/home_controller.dart';

class HomeLifecycleService {
  // Clés de stockage
  static const String _storageKey = 'home_state';
  static const String _cacheValidityKey = 'home_cache_validity';
  static const String _lastRefreshKey = 'home_last_refresh';
  static const String _isWarmStartKey = 'home_warm_start';

  // Durées de validité du cache
  static const int _cacheValidityDuration =
      300000; // 5 minutes en millisecondes
  static const int _quickCacheValidityDuration =
      60000; // 1 minute pour navigation rapide
  static const int _maxStateAge = 1800000; // 30 minutes

  // Clés pour SharedPreferences (persistant)
  static const String _persistentStateKey = 'persistent_home_state';
  static const String _persistentTimestampKey = 'persistent_home_timestamp';
  static const String _persistentLoadingStatesKey =
      'persistent_home_loading_states';
  static const String _persistentSelectedCategoryKey =
      'persistent_home_selected_category';
  static const String _persistentBannerIndexKey =
      'persistent_home_banner_index';
  static const String _persistentScrollPositionKey =
      'persistent_home_scroll_position';
  static const String _persistentSearchTextKey = 'persistent_home_search_text';

  final GetStorage _storage = GetStorage();
  bool _isActive = true;
  DateTime? _pausedAt;
  DateTime? _lastDataRefresh;

  // État de démarrage
  bool _isFirstLaunch = true;
  bool _hasValidCache = false;

  // Callbacks
  Function(Map<String, dynamic>)? onStateRestored;
  Function()? onAppResumed;
  Function()? onAppPaused;
  Function(bool)? onCacheValidityChanged;

  // Méthode pour vérifier si c'est un cold start ou warm start
  bool get isWarmStart => !_isFirstLaunch && _hasValidCache;
  bool get isColdStart => _isFirstLaunch || !_hasValidCache;

  // Vérifier la validité du cache
  Future<bool> isCacheValid({bool quickCheck = false}) async {
    try {
      // Récupérer le timestamp du dernier refresh
      final prefs = await SharedPreferences.getInstance();
      final lastRefreshTimestamp = prefs.getInt(_lastRefreshKey);

      if (lastRefreshTimestamp == null) return false;

      final now = DateTime.now().millisecondsSinceEpoch;
      final age = now - lastRefreshTimestamp;

      // Utiliser une durée plus courte pour les vérifications rapides
      final validityDuration =
          quickCheck ? _quickCacheValidityDuration : _cacheValidityDuration;

      final isValid = age < validityDuration;
      _hasValidCache = isValid;

      debugPrint(
          '📊 Cache validity: ${isValid ? "VALID" : "EXPIRED"} (age: ${(age / 1000).toStringAsFixed(1)}s)');

      return isValid;
    } catch (e) {
      debugPrint('❌ Error checking cache validity: $e');
      return false;
    }
  }

  // Sauvegarder l'état complet avec gestion intelligente du cache
  Future<void> saveCompleteHomeState({
    required int selectedCategoryId,
    required int currentBannerIndex,
    required double scrollPosition,
    required String searchText,
    required List<Product> recentProducts,
    required List<Product> nearbyProducts,
    required List<Product> favoriteProducts,
    required List<Product> premiumProducts,
    required List<cat.Category> categories,
    required Map<String, bool> loadingStates, // États de chargement
    Map<String, dynamic>? additionalData,
    bool isDataRefresh = false, // Indique si c'est un refresh de données
  }) async {
    try {
      if (!_isActive) return;

      final timestamp = DateTime.now().millisecondsSinceEpoch;

      // Si c'est un refresh de données, mettre à jour le timestamp
      if (isDataRefresh) {
        _lastDataRefresh = DateTime.now();
        final prefs = await SharedPreferences.getInstance();
        await prefs.setInt(_lastRefreshKey, timestamp);
      }

      // Préparer l'état complet
      final state = {
        'selectedCategoryId': selectedCategoryId,
        'currentBannerIndex': currentBannerIndex,
        'scrollPosition': scrollPosition,
        'searchText': searchText,
        'timestamp': timestamp,
        'isWarmStart': true,

        // Sauvegarder les IDs et infos essentielles des produits
        'recentProductsData': _serializeProducts(recentProducts),
        'nearbyProductsData': _serializeProducts(nearbyProducts),
        'favoriteProductsData': _serializeProducts(favoriteProducts),
        'premiumProductsData': _serializeProducts(premiumProducts),

        // Nombre de produits (pour validation)
        'recentProductsCount': recentProducts.length,
        'nearbyProductsCount': nearbyProducts.length,
        'favoriteProductsCount': favoriteProducts.length,
        'premiumProductsCount': premiumProducts.length,

        // Catégories
        'categories': categories.map((c) => c.toJson()).toList(),

        // États de chargement
        'loadingStates': loadingStates,

        // Données additionnelles
        'additionalData': additionalData ?? {},

        // Métadonnées
        'cacheMetadata': {
          'lastRefresh': timestamp,
          'dataVersion': 1,
          'isComplete': true,
        }
      };

      // 1. Sauvegarde rapide en mémoire
      await _storage.write(_storageKey, state);
      _hasValidCache = true;

      // 2. Sauvegarde persistante asynchrone
      _savePersistentState(state);

      debugPrint(
          '💾 Home state saved - Cache valid for ${(_cacheValidityDuration / 60000).toStringAsFixed(1)} minutes');
    } catch (e) {
      debugPrint('❌ Error saving complete home state: $e');
    }
  }

  // Sauvegarde de l'état actuel de la page d'accueil (compatible avec l'ancienne méthode)
  Future<void> saveHomeState({
    required int selectedCategoryId,
    required int currentBannerIndex,
    required double scrollPosition,
    required String searchText,
    required List<Product> recentProducts,
    required List<Product> nearbyProducts,
    required List<Product> favoriteProducts,
    required List<Product> premiumProducts,
    required List<cat.Category> categories,
    Map<String, dynamic>? additionalData,
  }) async {
    // Construire les états de chargement à partir des listes de produits
    final loadingStates = {
      'isCategoriesLoading': false,
      'isRecentLoading': false,
      'isNearbyLoading': false,
      'isFavoritesLoading': false,
      'isPremiumProductsLoading': false,
    };

    await saveCompleteHomeState(
      selectedCategoryId: selectedCategoryId,
      currentBannerIndex: currentBannerIndex,
      scrollPosition: scrollPosition,
      searchText: searchText,
      recentProducts: recentProducts,
      nearbyProducts: nearbyProducts,
      favoriteProducts: favoriteProducts,
      premiumProducts: premiumProducts,
      categories: categories,
      loadingStates: loadingStates,
      additionalData: additionalData,
      isDataRefresh: true,
    );
  }

  // Restaurer l'état avec vérification de validité
  Future<Map<String, dynamic>?> restoreCompleteHomeState() async {
    try {
      // Vérifier d'abord la validité du cache
      final cacheValid = await isCacheValid();

      // 1. Essayer la mémoire (GetStorage)
      final memoryState = _storage.read(_storageKey);
      if (memoryState != null && cacheValid) {
        _isFirstLaunch = false;
        debugPrint('✅ Home state restored from memory (warm start)');
        return _processRestoredState(memoryState as Map<String, dynamic>);
      }

      // 2. Essayer le stockage persistant
      final persistentState = await _loadPersistentState();
      if (persistentState != null && cacheValid) {
        _isFirstLaunch = false;
        debugPrint('✅ Home state restored from persistent storage');
        return _processRestoredState(persistentState);
      }

      // 3. Aucun cache valide - cold start
      _isFirstLaunch = true;
      _hasValidCache = false;
      debugPrint('🥶 No valid cache found - cold start required');
      return null;
    } catch (e) {
      debugPrint('❌ Error restoring home state: $e');
      return null;
    }
  }

  // Restaurer l'état de la page d'accueil (compatible avec l'ancienne méthode)
  Future<Map<String, dynamic>?> restoreHomeState() async {
    return await restoreCompleteHomeState();
  }

  // Déterminer si on doit afficher les shimmers
  Future<bool> shouldShowShimmers({
    required String dataType, // 'categories', 'recent', 'nearby', etc.
    bool forceRefresh = false,
  }) async {
    try {
      // Si refresh forcé, toujours afficher les shimmers
      if (forceRefresh) return true;

      // Si cold start, afficher les shimmers
      if (isColdStart) return true;

      // Si warm start avec cache valide, pas de shimmers
      if (isWarmStart && await isCacheValid(quickCheck: true)) {
        // Vérifier si on a des données pour ce type spécifique
        final savedState = _storage.read(_storageKey) as Map<String, dynamic>?;
        if (savedState != null) {
          // Vérifier le nombre de produits sauvegardés
          switch (dataType) {
            case 'Categories':
              return savedState['categories'] == null ||
                  (savedState['categories'] as List).isEmpty;
            case 'Recent':
              return savedState['recentProductsCount'] == null ||
                  savedState['recentProductsCount'] == 0;
            case 'Nearby':
              return savedState['nearbyProductsCount'] == null ||
                  savedState['nearbyProductsCount'] == 0;
            case 'Favorites':
              return savedState['favoriteProductsCount'] == null ||
                  savedState['favoriteProductsCount'] == 0;
            case 'Premium':
              return savedState['premiumProductsCount'] == null ||
                  savedState['premiumProductsCount'] == 0;
            default:
              return true;
          }
        }
      }

      return true; // Par défaut, afficher les shimmers
    } catch (e) {
      debugPrint('❌ Error checking shimmer state: $e');
      return true; // En cas d'erreur, afficher les shimmers par sécurité
    }
  }

  // Sérialiser les produits (garder seulement l'essentiel)
  List<Map<String, dynamic>> _serializeProducts(List<Product> products) {
    return products
        .take(10)
        .map((p) => {
              'id': p.id,
              'name': p.name,
              'price': p.price,
              'images': p.images.take(1).map((img) => img.imageUrl).toList(),
              'location': p.location.name,
              'categoryId': p.category.id,
              'isCertified': p.isCertified,
            })
        .toList();
  }

  // Traiter l'état restauré
  Map<String, dynamic> _processRestoredState(Map<String, dynamic> state) {
    // Ajouter des flags pour indiquer que c'est un warm start
    state['isWarmStart'] = true;
    state['shouldShowShimmers'] = false;

    // Marquer le cache comme valide
    _hasValidCache = true;

    return state;
  }

  // Sauvegarder l'état persistant
  Future<void> _savePersistentState(Map<String, dynamic> state) async {
    try {
      final prefs = await SharedPreferences.getInstance();

      // Sauvegarder l'état complet en JSON
      final stateJson = json.encode(state);
      await prefs.setString(_persistentStateKey, stateJson);
      await prefs.setInt(
          _persistentTimestampKey, DateTime.now().millisecondsSinceEpoch);

      // Sauvegarder les états de chargement séparément pour un accès rapide
      final loadingStates = state['loadingStates'] as Map<String, dynamic>?;
      if (loadingStates != null) {
        await prefs.setString(
            _persistentLoadingStatesKey, json.encode(loadingStates));
      }

      // Sauvegarder les valeurs critiques individuellement
      await Future.wait([
        prefs.setInt(
            _persistentSelectedCategoryKey, state['selectedCategoryId'] ?? 0),
        prefs.setInt(
            _persistentBannerIndexKey, state['currentBannerIndex'] ?? 0),
        prefs.setDouble(
            _persistentScrollPositionKey, state['scrollPosition'] ?? 0.0),
        prefs.setString(_persistentSearchTextKey, state['searchText'] ?? ''),
      ]);
    } catch (e) {
      debugPrint('❌ Error saving persistent state: $e');
    }
  }

  // Charger l'état persistant
  Future<Map<String, dynamic>?> _loadPersistentState() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final stateJson = prefs.getString(_persistentStateKey);

      if (stateJson != null) {
        return json.decode(stateJson) as Map<String, dynamic>;
      }

      return null;
    } catch (e) {
      debugPrint('❌ Error loading persistent state: $e');
      return null;
    }
  }

  // Invalider le cache
  Future<void> invalidateCache() async {
    try {
      _hasValidCache = false;
      _isFirstLaunch = true;

      await _storage.remove(_storageKey);
      await _storage.remove(_cacheValidityKey);

      final prefs = await SharedPreferences.getInstance();
      await Future.wait([
        prefs.remove(_lastRefreshKey),
        prefs.remove(_persistentStateKey),
        prefs.remove(_persistentTimestampKey),
        prefs.remove(_persistentLoadingStatesKey),
        prefs.remove(_persistentSelectedCategoryKey),
        prefs.remove(_persistentBannerIndexKey),
        prefs.remove(_persistentScrollPositionKey),
        prefs.remove(_persistentSearchTextKey),
      ]);

      debugPrint('🧹 Cache invalidated');
    } catch (e) {
      debugPrint('❌ Error invalidating cache: $e');
    }
  }

  // Efface l'état sauvegardé (compatible avec l'ancienne méthode)
  Future<void> clearHomeState() async {
    await invalidateCache();
  }

  // Rafraîchir le timestamp du cache
  Future<void> refreshCacheTimestamp() async {
    try {
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_lastRefreshKey, timestamp);
      _lastDataRefresh = DateTime.now();
      _hasValidCache = true;

      debugPrint('🔄 Cache timestamp refreshed');
    } catch (e) {
      debugPrint('❌ Error refreshing cache timestamp: $e');
    }
  }

  // Obtenir l'âge du cache en secondes
  Future<int> getCacheAge() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final lastRefresh = prefs.getInt(_lastRefreshKey);

      if (lastRefresh == null) return 999999; // Très vieux

      final now = DateTime.now().millisecondsSinceEpoch;
      return ((now - lastRefresh) / 1000).round();
    } catch (e) {
      return 999999;
    }
  }

  // Sauvegarde partielle (uniquement les données modifiées)
  Future<void> savePartialState({
    int? selectedCategoryId,
    int? currentBannerIndex,
    double? scrollPosition,
    String? searchText,
  }) async {
    try {
      // Récupérer l'état actuel
      final currentState = _storage.read(_storageKey) as Map<String, dynamic>?;
      if (currentState == null) return;

      // Mettre à jour seulement les champs fournis
      if (selectedCategoryId != null) {
        currentState['selectedCategoryId'] = selectedCategoryId;
      }
      if (currentBannerIndex != null) {
        currentState['currentBannerIndex'] = currentBannerIndex;
      }
      if (scrollPosition != null) {
        currentState['scrollPosition'] = scrollPosition;
      }
      if (searchText != null) {
        currentState['searchText'] = searchText;
      }

      currentState['timestamp'] = DateTime.now().millisecondsSinceEpoch;

      // Sauvegarder l'état mis à jour
      await _storage.write(_storageKey, currentState);

      // Sauvegarder aussi dans SharedPreferences pour la persistance
      final prefs = await SharedPreferences.getInstance();
      if (selectedCategoryId != null) {
        await prefs.setInt(_persistentSelectedCategoryKey, selectedCategoryId);
      }
      if (currentBannerIndex != null) {
        await prefs.setInt(_persistentBannerIndexKey, currentBannerIndex);
      }
      if (scrollPosition != null) {
        await prefs.setDouble(_persistentScrollPositionKey, scrollPosition);
      }
      if (searchText != null) {
        await prefs.setString(_persistentSearchTextKey, searchText);
      }

      debugPrint('💾 Partial home state saved');
    } catch (e) {
      debugPrint('❌ Error saving partial state: $e');
    }
  }

  // Vérifie si on doit restaurer l'état
  bool shouldRestoreState() {
    if (_pausedAt == null) return false;

    final pauseDuration = DateTime.now().difference(_pausedAt!);
    // Restaurer si l'app était en pause moins de 30 minutes
    return pauseDuration.inMinutes < 30;
  }

  // Marqueurs de cycle de vie
  void markPaused() {
    _pausedAt = DateTime.now();
    onAppPaused?.call();
    debugPrint('⏸️ Home lifecycle: App paused at $_pausedAt');
  }

  void markResumed() {
    if (_pausedAt != null) {
      final pauseDuration = DateTime.now().difference(_pausedAt!);
      debugPrint(
          '▶️ Home lifecycle: App resumed after ${pauseDuration.inSeconds}s');

      // Si l'app était en pause plus de 30 secondes, potentiellement invalider le cache
      if (pauseDuration.inSeconds > 30) {
        isCacheValid().then((valid) {
          if (!valid) {
            onCacheValidityChanged?.call(false);
          }
        });
      }
    }
    _pausedAt = null;
    _isFirstLaunch =
        false; // Marquer comme pas le premier lancement après un resume
    onAppResumed?.call();
  }

  void activate() {
    _isActive = true;
  }

  void deactivate() {
    _isActive = false;
  }

  // Nettoyer les vieilles données
  Future<void> cleanupOldData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final keys = prefs.getKeys();

      for (String key in keys) {
        if (key.startsWith('home_') && key.contains('_old_')) {
          await prefs.remove(key);
        }
      }

      debugPrint('🧹 Old home data cleaned up');
    } catch (e) {
      debugPrint('❌ Error cleaning up old data: $e');
    }
  }
}

// Widget pour observer le lifecycle
class HomeLifecycleWidget extends StatefulWidget {
  final Widget child;
  final HomeLifecycleService service;

  const HomeLifecycleWidget({
    super.key,
    required this.child,
    required this.service,
  });

  @override
  State<HomeLifecycleWidget> createState() => _HomeLifecycleWidgetState();
}

class _HomeLifecycleWidgetState extends State<HomeLifecycleWidget>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.service.activate();

    // Restaurer l'état au démarrage si nécessaire
    _tryRestoreState();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.service.deactivate();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    debugPrint('🔄 Home Native Lifecycle: $state');

    switch (state) {
      case AppLifecycleState.resumed:
        widget.service.markResumed();
        _handleResume();
        break;

      case AppLifecycleState.inactive:
        // L'app est inactive (transition)
        break;

      case AppLifecycleState.paused:
        widget.service.markPaused();
        _handlePause();
        break;

      case AppLifecycleState.detached:
        widget.service.deactivate();
        break;

      case AppLifecycleState.hidden:
        // L'app est cachée
        break;
    }
  }

  Future<void> _tryRestoreState() async {
    // Vérifier d'abord si on doit afficher les shimmers
    final shouldShowCategoryShimmer =
        await widget.service.shouldShowShimmers(dataType: 'Categories');
    final shouldShowProductShimmer =
        await widget.service.shouldShowShimmers(dataType: 'Recent');

    // Si on ne doit pas afficher les shimmers, restaurer l'état immédiatement
    if (!shouldShowCategoryShimmer || !shouldShowProductShimmer) {
      // Attendre que le controller soit prêt
      await Future.delayed(const Duration(milliseconds: 100));

      if (!mounted) return;

      final state = await widget.service.restoreCompleteHomeState();
      if (state != null) {
        widget.service.onStateRestored?.call(state);
      }
    } else {
      // Si c'est un cold start, attendre un peu plus
      await Future.delayed(const Duration(milliseconds: 500));

      if (!mounted) return;

      final state = await widget.service.restoreCompleteHomeState();
      if (state != null) {
        widget.service.onStateRestored?.call(state);
      }
    }
  }

  void _handleResume() async {
    // Attendre un peu pour que l'UI soit prête
    await Future.delayed(const Duration(milliseconds: 300));

    if (!mounted) return;

    // Vérifier la validité du cache
    final cacheValid = await widget.service.isCacheValid(quickCheck: true);

    if (cacheValid) {
      // Cache valide, restaurer sans shimmer
      final state = await widget.service.restoreCompleteHomeState();
      if (state != null && mounted) {
        widget.service.onStateRestored?.call(state);
      }
    } else if (widget.service.shouldRestoreState()) {
      // Cache expiré mais on peut restaurer avec refresh
      final state = await widget.service.restoreCompleteHomeState();
      if (state != null && mounted) {
        state['forceRefresh'] = true; // Indiquer qu'il faut rafraîchir
        widget.service.onStateRestored?.call(state);
      }
    }
  }

  void _handlePause() {
    // Sauvegarder l'état actuel via le controller
    if (Get.isRegistered<HomeController>()) {
      final controller = Get.find<HomeController>();
      controller.saveCurrentHomeState();
    }
  }

  @override
  Widget build(BuildContext context) {
    return widget.child;
  }
}
