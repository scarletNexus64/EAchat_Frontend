import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

/// Service pour gérer les achats In-App iOS avec StoreKit 2
/// Gère la communication avec la plateforme iOS pour les achats
class IosIapService extends GetxService {
  static const MethodChannel _channel = MethodChannel('ngoma_iap');
  
  // Stream controllers pour les événements
  final StreamController<Map<String, dynamic>> _purchaseUpdatesController = 
      StreamController<Map<String, dynamic>>.broadcast();
  final StreamController<Map<String, dynamic>> _purchaseErrorController = 
      StreamController<Map<String, dynamic>>.broadcast();
  
  // Getters pour les streams
  Stream<Map<String, dynamic>> get purchaseUpdates => _purchaseUpdatesController.stream;
  Stream<Map<String, dynamic>> get purchaseErrors => _purchaseErrorController.stream;
  
  // État du service
  final RxBool _isInitialized = false.obs;
  final RxBool _isLoading = false.obs;
  final RxList<Map<String, dynamic>> _availableProducts = <Map<String, dynamic>>[].obs;
  
  // Getters publics
  bool get isInitialized => _isInitialized.value;
  bool get isLoading => _isLoading.value;
  List<Map<String, dynamic>> get availableProducts => _availableProducts;

  @override
  void onInit() {
    super.onInit();
    if (Platform.isIOS) {
      _setupMethodCallHandler();
      _initializeStore();
    }
  }

  @override
  void onClose() {
    _purchaseUpdatesController.close();
    _purchaseErrorController.close();
    super.onClose();
  }

  /// Configure le gestionnaire d'appels de méthode depuis iOS
  void _setupMethodCallHandler() {
    if (kDebugMode) {
      print('🛒 [IosIapService] Configuration du gestionnaire d\'appels de méthode iOS');
    }
    
    _channel.setMethodCallHandler((MethodCall call) async {
      try {
        if (kDebugMode) {
          print('🛒 [IosIapService] Appel de méthode reçu: ${call.method}');
          print('🛒 [IosIapService] Arguments: ${call.arguments}');
        }

        switch (call.method) {
          case 'onPurchaseUpdate':
            _handlePurchaseUpdate(call.arguments);
            break;
          case 'onPurchaseError':
            _handlePurchaseError(call.arguments);
            break;
          case 'onRestoreCompleted':
            _handleRestoreCompleted(call.arguments);
            break;
          case 'onProductsLoaded':
            _handleProductsLoaded(call.arguments);
            break;
          default:
            if (kDebugMode) {
              print('⚠️ [IosIapService] Méthode non gérée: ${call.method}');
            }
        }
      } catch (e) {
        if (kDebugMode) {
          print('❌ [IosIapService] Erreur lors du traitement de l\'appel: $e');
        }
      }
    });
  }

  /// Initialise le store iOS
  Future<bool> _initializeStore() async {
    if (!Platform.isIOS) {
      if (kDebugMode) {
        print('⚠️ [IosIapService] Tentative d\'initialisation sur une plateforme non-iOS');
      }
      return false;
    }

    try {
      if (kDebugMode) {
        print('🛒 [IosIapService] Début de l\'initialisation du store iOS...');
      }

      _isLoading.value = true;
      
      final bool result = await _channel.invokeMethod('initializeStore');
      
      if (kDebugMode) {
        print('🛒 [IosIapService] Résultat de l\'initialisation: $result');
      }

      if (result) {
        _isInitialized.value = true;
        await _loadProducts();
      }

      return result;
    } catch (e) {
      if (kDebugMode) {
        print('❌ [IosIapService] Erreur lors de l\'initialisation du store: $e');
      }
      return false;
    } finally {
      _isLoading.value = false;
    }
  }

  /// Charge les produits disponibles depuis le Configuration.storekit
  Future<bool> _loadProducts() async {
    try {
      if (kDebugMode) {
        print('🛒 [IosIapService] Chargement des produits...');
      }

      final List<dynamic> products = await _channel.invokeMethod('loadProducts');
      
      if (kDebugMode) {
        print('🛒 [IosIapService] Produits chargés: ${products.length}');
        for (var product in products) {
          print('🛒 [IosIapService] Produit: $product');
        }
      }

      // Conversion sécurisée vers Map<String, dynamic>
      final List<Map<String, dynamic>> convertedProducts = products
          .map((product) => Map<String, dynamic>.from(product as Map))
          .toList();
      _availableProducts.value = convertedProducts;
      return true;
    } catch (e) {
      if (kDebugMode) {
        print('❌ [IosIapService] Erreur lors du chargement des produits: $e');
      }
      return false;
    }
  }

  /// Trouve un produit par son ID
  Map<String, dynamic>? getProductById(String productId) {
    if (kDebugMode) {
      print('🛒 [IosIapService] Recherche du produit: $productId');
    }

    final product = _availableProducts.firstWhereOrNull(
      (product) => product['productID'] == productId
    );

    if (kDebugMode) {
      if (product != null) {
        print('🛒 [IosIapService] Produit trouvé: $product');
      } else {
        print('⚠️ [IosIapService] Produit non trouvé: $productId');
        print('🛒 [IosIapService] Produits disponibles: ${_availableProducts.map((p) => p['productID']).toList()}');
      }
    }

    return product;
  }

  /// Lance un achat pour un produit donné
  Future<bool> purchaseProduct(String productId, {Map<String, dynamic>? metadata}) async {
    if (!Platform.isIOS) {
      if (kDebugMode) {
        print('⚠️ [IosIapService] Tentative d\'achat sur une plateforme non-iOS');
      }
      return false;
    }

    if (!_isInitialized.value) {
      if (kDebugMode) {
        print('⚠️ [IosIapService] Store non initialisé pour l\'achat de: $productId');
      }
      return false;
    }

    try {
      if (kDebugMode) {
        print('🛒 [IosIapService] Début de l\'achat pour le produit: $productId');
        if (metadata != null) {
          print('🛒 [IosIapService] Métadonnées d\'achat: $metadata');
        }
      }

      final product = getProductById(productId);
      if (product == null) {
        if (kDebugMode) {
          print('❌ [IosIapService] Produit non trouvé pour l\'achat: $productId');
        }
        return false;
      }

      _isLoading.value = true;

      final Map<String, dynamic> purchaseArgs = {
        'productId': productId,
        'metadata': metadata ?? {},
      };

      if (kDebugMode) {
        print('🛒 [IosIapService] Arguments d\'achat: $purchaseArgs');
      }

      final bool result = await _channel.invokeMethod('purchaseProduct', purchaseArgs);
      
      if (kDebugMode) {
        print('🛒 [IosIapService] Résultat de la demande d\'achat: $result');
      }

      return result;
    } catch (e) {
      if (kDebugMode) {
        print('❌ [IosIapService] Erreur lors de l\'achat: $e');
      }
      return false;
    } finally {
      _isLoading.value = false;
    }
  }

  /// Restaure les achats précédents
  Future<bool> restorePurchases() async {
    if (!Platform.isIOS) {
      if (kDebugMode) {
        print('⚠️ [IosIapService] Tentative de restauration sur une plateforme non-iOS');
      }
      return false;
    }

    if (!_isInitialized.value) {
      if (kDebugMode) {
        print('⚠️ [IosIapService] Store non initialisé pour la restauration');
      }
      return false;
    }

    try {
      if (kDebugMode) {
        print('🛒 [IosIapService] Début de la restauration des achats...');
      }

      _isLoading.value = true;
      
      final bool result = await _channel.invokeMethod('restorePurchases');
      
      if (kDebugMode) {
        print('🛒 [IosIapService] Résultat de la restauration: $result');
      }

      return result;
    } catch (e) {
      if (kDebugMode) {
        print('❌ [IosIapService] Erreur lors de la restauration: $e');
      }
      return false;
    } finally {
      _isLoading.value = false;
    }
  }

  /// Gère les mises à jour d'achat depuis iOS
  void _handlePurchaseUpdate(dynamic arguments) {
    try {
      if (kDebugMode) {
        print('🛒 [IosIapService] Mise à jour d\'achat reçue: $arguments');
      }

      final Map<String, dynamic> purchaseData = Map<String, dynamic>.from(arguments);
      
      if (kDebugMode) {
        print('🛒 [IosIapService] État de l\'achat: ${purchaseData['state']}');
        print('🛒 [IosIapService] ID du produit: ${purchaseData['productID']}');
        print('🛒 [IosIapService] ID de transaction: ${purchaseData['transactionID']}');
      }

      _purchaseUpdatesController.add(purchaseData);
    } catch (e) {
      if (kDebugMode) {
        print('❌ [IosIapService] Erreur lors du traitement de la mise à jour d\'achat: $e');
      }
    }
  }

  /// Gère les erreurs d'achat depuis iOS
  void _handlePurchaseError(dynamic arguments) {
    try {
      if (kDebugMode) {
        print('❌ [IosIapService] Erreur d\'achat reçue: $arguments');
      }

      final Map<String, dynamic> errorData = Map<String, dynamic>.from(arguments);
      
      if (kDebugMode) {
        print('❌ [IosIapService] Code d\'erreur: ${errorData['code']}');
        print('❌ [IosIapService] Message d\'erreur: ${errorData['message']}');
        print('❌ [IosIapService] Domaine d\'erreur: ${errorData['domain']}');
      }

      _purchaseErrorController.add(errorData);
    } catch (e) {
      if (kDebugMode) {
        print('❌ [IosIapService] Erreur lors du traitement de l\'erreur d\'achat: $e');
      }
    }
  }

  /// Gère la restauration terminée depuis iOS
  void _handleRestoreCompleted(dynamic arguments) {
    try {
      if (kDebugMode) {
        print('🛒 [IosIapService] Restauration terminée: $arguments');
      }

      final Map<String, dynamic> restoreData = Map<String, dynamic>.from(arguments);
      
      if (kDebugMode) {
        print('🛒 [IosIapService] Nombre d\'achats restaurés: ${restoreData['restoredCount']}');
      }

      // Émettre un événement spécial pour la restauration
      _purchaseUpdatesController.add({
        'type': 'restore_completed',
        'restoredCount': restoreData['restoredCount'],
        'restoredTransactions': restoreData['restoredTransactions'] ?? [],
      });
    } catch (e) {
      if (kDebugMode) {
        print('❌ [IosIapService] Erreur lors du traitement de la restauration: $e');
      }
    }
  }

  /// Gère les produits chargés depuis iOS
  void _handleProductsLoaded(dynamic arguments) {
    try {
      if (kDebugMode) {
        print('🛒 [IosIapService] Produits chargés depuis iOS: $arguments');
      }

      final List<dynamic> products = List<dynamic>.from(arguments);
      // Conversion sécurisée vers Map<String, dynamic>
      final List<Map<String, dynamic>> convertedProducts = products
          .map((product) => Map<String, dynamic>.from(product as Map))
          .toList();
      _availableProducts.value = convertedProducts;
      
      if (kDebugMode) {
        print('🛒 [IosIapService] ${products.length} produits mis à jour dans la liste');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ [IosIapService] Erreur lors de la mise à jour des produits: $e');
      }
    }
  }

  /// Valide un reçu d'achat avec Apple
  Future<Map<String, dynamic>?> validateReceipt(String transactionId) async {
    if (!Platform.isIOS) {
      if (kDebugMode) {
        print('⚠️ [IosIapService] Tentative de validation sur une plateforme non-iOS');
      }
      return null;
    }

    try {
      if (kDebugMode) {
        print('🛒 [IosIapService] Validation du reçu pour la transaction: $transactionId');
      }

      final Map<String, dynamic> validationArgs = {
        'transactionId': transactionId,
      };

      final Map<dynamic, dynamic> result = await _channel.invokeMethod(
        'validateReceipt', 
        validationArgs
      );
      
      final Map<String, dynamic> validationResult = Map<String, dynamic>.from(result);
      
      if (kDebugMode) {
        print('🛒 [IosIapService] Résultat de la validation: $validationResult');
      }

      return validationResult;
    } catch (e) {
      if (kDebugMode) {
        print('❌ [IosIapService] Erreur lors de la validation du reçu: $e');
      }
      return null;
    }
  }

  /// Finalise une transaction (indique à iOS que le traitement est terminé)
  Future<bool> finishTransaction(String transactionId) async {
    if (!Platform.isIOS) {
      if (kDebugMode) {
        print('⚠️ [IosIapService] Tentative de finalisation sur une plateforme non-iOS');
      }
      return false;
    }

    try {
      if (kDebugMode) {
        print('🛒 [IosIapService] Finalisation de la transaction: $transactionId');
      }

      final bool result = await _channel.invokeMethod('finishTransaction', {
        'transactionId': transactionId,
      });
      
      if (kDebugMode) {
        print('🛒 [IosIapService] Transaction finalisée: $result');
      }

      return result;
    } catch (e) {
      if (kDebugMode) {
        print('❌ [IosIapService] Erreur lors de la finalisation: $e');
      }
      return false;
    }
  }

  /// Obtient les informations détaillées sur le store
  Future<Map<String, dynamic>?> getStoreInfo() async {
    if (!Platform.isIOS) return null;

    try {
      if (kDebugMode) {
        print('🛒 [IosIapService] Récupération des informations du store...');
      }

      final Map<dynamic, dynamic> result = await _channel.invokeMethod('getStoreInfo');
      final Map<String, dynamic> storeInfo = Map<String, dynamic>.from(result);
      
      if (kDebugMode) {
        print('🛒 [IosIapService] Informations du store: $storeInfo');
      }

      return storeInfo;
    } catch (e) {
      if (kDebugMode) {
        print('❌ [IosIapService] Erreur lors de la récupération des infos store: $e');
      }
      return null;
    }
  }

  /// Mappe les IDs des packages backend vers les IDs des produits iOS
  String mapPackageToProductId(String packageType, {String? packageName}) {
    if (kDebugMode) {
      print('🛒 [IosIapService] Mappage du package: $packageType, nom: $packageName');
    }

    String productId;
    
    switch (packageType.toLowerCase()) {
      case 'storage':
        // Mapping basé sur les noms réels des packages backend
        if (packageName?.toLowerCase().contains('starter') == true) {
          productId = 'STORAGE_L'; // Pack Starter -> 300 MB
        } else if (packageName?.toLowerCase().contains('growth') == true) {
          productId = 'STORAGE_M'; // Pack Growth -> 700 MB
        } else if (packageName?.toLowerCase().contains('pro') == true) {
          productId = 'STORAGE_S'; // Pack Pro -> 1 GB
        } else if (packageName?.toLowerCase().contains('elite') == true) {
          productId = 'STORAGE_ELITE'; // Pack Elite -> 10 GB
        } else {
          productId = 'STORAGE_L'; // Défaut
        }
        break;
      case 'premium':
        productId = 'PREMIUM';
        break;
      case 'certification':
        if (packageName?.toLowerCase().contains('growth') == true) {
          productId = 'CERTIFICATION_ECO'; // Certification Growth
        } else if (packageName?.toLowerCase().contains('business') == true) {
          productId = 'CERTIFICATION_CLASSIC'; // Certification Business
        } else if (packageName?.toLowerCase().contains('enterprise') == true || 
                   packageName?.toLowerCase().contains('vip') == true) {
          productId = 'CERTIFICATION_VIP'; // Certification Enterprise
        } else {
          productId = 'CERTIFICATION_ECO'; // Défaut
        }
        break;
      default:
        productId = 'PREMIUM'; // Défaut
    }

    if (kDebugMode) {
      print('🛒 [IosIapService] ID produit mappé: $productId');
    }

    return productId;
  }
}