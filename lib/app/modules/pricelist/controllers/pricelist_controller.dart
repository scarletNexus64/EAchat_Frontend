import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart' hide Trans;
import 'package:easy_localization/easy_localization.dart';
import 'package:eachat/app/utils/theme/app_theme_system.dart';
import 'package:eachat/app/data/models/ngoma_package.dart';
import 'package:eachat/app/data/models/ngoma_user.dart';
import 'package:eachat/app/data/models/ngoma_profile.dart';
import 'package:eachat/app/data/services/package_service.dart';
import 'package:eachat/app/data/services/profile_service.dart';
import 'package:eachat/app/data/provider/api_provider.dart';
import 'package:eachat/app/data/storage/temp_storage_service.dart';
import 'package:eachat/app/modules/package/controllers/package_controller.dart';
import 'package:eachat/app/modules/pricelist/views/product_selection_bottom_sheet.dart';
import 'package:eachat/app/utils/theme/ngoma_theme.dart';
import 'package:eachat/app/data/core/api_constants.dart';
import 'package:eachat/app/data/services/ios_iap_service.dart';
import 'package:eachat/app/data/services/app_lifecycle_service.dart';
import 'package:eachat/app/routes/app_pages.dart';
import 'package:eachat/app/modules/package/controllers/package_controller.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class PricelistController extends GetxController {
  final PackageService _packageService = Get.find<PackageService>();
  final TempStorageService _tempStorage = Get.find<TempStorageService>();
  final ProfileService _profileService = Get.find<ProfileService>();
  late final IosIapService _iapService;

  final RxBool isLoading = true.obs;
  final RxList<Map<String, dynamic>> mainPackages =
      <Map<String, dynamic>>[].obs;

  final selectedPackage = Rxn<Map<String, dynamic>>();
  final selectedSubPackage = Rxn<Map<String, dynamic>>();
  final currentSubPackageIndex = 0.obs;

  final RxString username = ''.obs;
  final Rx<User?> user = Rx<User?>(null);

  // Nouvelle propriété pour gérer la section par défaut
  final RxString defaultSection = 'storage'.obs;

  // Observable pour les produits StoreKit iOS
  final RxList<Map<String, dynamic>> storeKitProducts =
      <Map<String, dynamic>>[].obs;

  // Propriétés pour le boost de produit
  final RxBool fromBoost = false.obs;
  final RxInt selectedProductId = 0.obs;
  final RxList<GalleryItem> userProducts = <GalleryItem>[].obs;

  // Stocker le produit Apple sélectionné pour usage ultérieur
  Map<String, dynamic>? _selectedAppleProduct;

  @override
  void onInit() {
    super.onInit();

    // Initialiser le service IAP iOS
    if (Platform.isIOS) {
      _initializeIapService();
    }

    if (kDebugMode) {
      print('🎮 [PricelistController] Initialisation du contrôleur de prix');
    }

    // Récupérer la section par défaut depuis les arguments
    final arguments = Get.arguments;
    if (arguments != null && arguments is Map<String, dynamic>) {
      final section = arguments['section'] as String?;
      if (section != null &&
          ['storage', 'premium', 'certification'].contains(section)) {
        defaultSection.value = section;
      }

      // Vérifier si on vient du boost
      final isFromBoost = arguments['fromBoost'] as bool? ?? false;
      final productId = arguments['productId'] as int?;

      if (isFromBoost) {
        fromBoost.value = true;
        if (productId != null) {
          selectedProductId.value = productId;
        }
      }
    }

    loadUserData();
    fetchPackages();

    // Toujours charger les produits utilisateur car on pourrait avoir besoin du boost
    loadUserProducts();

    // Initialiser la section par défaut après un délai pour s'assurer que le packageController est prêt
    Future.delayed(const Duration(milliseconds: 100), () {
      initializeDefaultSection();
    });
  }

  /// Initialise le service IAP iOS et configure les listeners
  Future<void> _initializeIapService() async {
    try {
      if (kDebugMode) {
        print('🎮 [PricelistController] Initialisation du service IAP iOS...');
      }

      _iapService = Get.put(IosIapService());

      // Écouter les mises à jour d'achat
      _iapService.purchaseUpdates.listen((purchaseData) {
        _handlePurchaseUpdate(purchaseData);
      });

      // Écouter les erreurs d'achat
      _iapService.purchaseErrors.listen((errorData) {
        _handlePurchaseError(errorData);
      });

      // Initialiser directement la liste observable
      storeKitProducts.value = _iapService.availableProducts;

      if (kDebugMode) {
        print(
            '🎮 [PricelistController] Service IAP iOS initialisé avec succès');
      }
    } catch (e) {
      if (kDebugMode) {
        print(
            '❌ [PricelistController] Erreur lors de l\'initialisation IAP: $e');
      }
    }
  }

  /// Gère les mises à jour d'achat iOS
  void _handlePurchaseUpdate(Map<String, dynamic> purchaseData) {
    if (kDebugMode) {
      print(
          '🎮 [PricelistController] Mise à jour d\'achat reçue: $purchaseData');
    }

    final String state = purchaseData['state'] ?? '';
    final String productId = purchaseData['productID'] ?? '';
    final String transactionId = purchaseData['transactionID'] ?? '';

    switch (state) {
      case 'purchased':
        _handleSuccessfulPurchase(purchaseData);
        break;
      case 'restored':
        _handleRestoredPurchase(purchaseData);
        break;
      case 'pending':
        _handlePendingPurchase(purchaseData);
        break;
      case 'failed':
        _handleFailedPurchase(purchaseData);
        break;
      default:
        if (kDebugMode) {
          print('⚠️ [PricelistController] État d\'achat non géré: $state');
        }
    }
  }

  /// Gère les erreurs d'achat iOS
  void _handlePurchaseError(Map<String, dynamic> errorData) {
    if (kDebugMode) {
      print('❌ [PricelistController] Erreur d\'achat: $errorData');
    }

    final int code = errorData['code'] ?? 0;
    final String message = errorData['message'] ?? 'Erreur inconnue';

    String userMessage;
    switch (code) {
      case 2: // SKErrorPaymentCancelled
        userMessage = 'Achat annulé par l\'utilisateur';
        break;
      case 3: // SKErrorPaymentInvalid
        userMessage = 'Informations de paiement invalides';
        break;
      case 4: // SKErrorPaymentNotAllowed
        userMessage = 'Achats non autorisés sur cet appareil';
        break;
      case 5: // SKErrorStoreProductNotAvailable
        userMessage = 'Produit non disponible dans le store';
        break;
      default:
        userMessage = 'Erreur lors de l\'achat: $message';
    }

    Get.snackbar(
      'Erreur d\'achat',
      userMessage,
      backgroundColor: Colors.red,
      colorText: Colors.white,
      snackPosition: SnackPosition.BOTTOM,
      duration: const Duration(seconds: 5),
    );
  }

  /// Gère un achat réussi
  Future<void> _handleSuccessfulPurchase(
      Map<String, dynamic> purchaseData) async {
    if (kDebugMode) {
      print('🎉 [PricelistController] Achat réussi: $purchaseData');
    }

    try {
      final String productId = purchaseData['productID'] ?? '';
      final String transactionId = purchaseData['transactionID'] ?? '';
      final String originalTransactionId =
          purchaseData['originalTransactionID'] ?? transactionId;

      if (kDebugMode) {
        print(
            '🎉 [PricelistController] Traitement de l\'achat pour le produit: $productId');
        print('🎉 [PricelistController] ID de transaction: $transactionId');
      }

      // Valider le reçu avec Apple
      final validationResult = await _iapService.validateReceipt(transactionId);

      if (validationResult != null && validationResult['valid'] == true) {
        if (kDebugMode) {
          print('✅ [PricelistController] Reçu validé avec Apple');
        }

        // Synchroniser avec le backend (avec métadonnées)
        Map<String, dynamic>? metadata;
        if (purchaseData['metadata'] != null) {
          metadata = Map<String, dynamic>.from(purchaseData['metadata'] as Map);
          if (kDebugMode) {
            print('🔄 [PricelistController] Métadonnées extraites: $metadata');
          }
        }
        final success = await _syncPurchaseWithBackend(
            productId, transactionId, validationResult,
            metadata: metadata);

        if (success) {
          if (kDebugMode) {
            print('✅ [PricelistController] Achat synchronisé avec le backend');
          }

          // Finaliser la transaction avec Apple
          await _iapService.finishTransaction(transactionId);

          // Afficher le message de succès
          _showPurchaseSuccessDialog(productId);
        } else {
          if (kDebugMode) {
            print(
                '❌ [PricelistController] Échec de la synchronisation backend');
          }
          _showPurchaseErrorDialog('Erreur lors de la validation de l\'achat');
        }
      } else {
        if (kDebugMode) {
          print('❌ [PricelistController] Reçu invalide');
        }
        _showPurchaseErrorDialog('Reçu d\'achat invalide');
      }
    } catch (e) {
      if (kDebugMode) {
        print(
            '❌ [PricelistController] Erreur lors du traitement de l\'achat: $e');
      }
      _showPurchaseErrorDialog('Erreur lors du traitement de l\'achat');
    }
  }

  /// Gère un achat restauré
  void _handleRestoredPurchase(Map<String, dynamic> purchaseData) {
    if (kDebugMode) {
      print('🔄 [PricelistController] Achat restauré: $purchaseData');
    }

    Get.snackbar(
      'Achat restauré',
      'Votre achat a été restauré avec succès',
      backgroundColor: Colors.green,
      colorText: Colors.white,
      snackPosition: SnackPosition.BOTTOM,
    );
  }

  /// Gère un achat en attente
  void _handlePendingPurchase(Map<String, dynamic> purchaseData) {
    if (kDebugMode) {
      print('⏳ [PricelistController] Achat en attente: $purchaseData');
    }

    // Get.snackbar(
    //   'Achat en cours',
    //   'Votre achat est en cours de traitement...',
    //   backgroundColor: Colors.orange,
    //   colorText: Colors.white,
    //   snackPosition: SnackPosition.BOTTOM,
    // );
  }

  /// Gère un achat échoué
  void _handleFailedPurchase(Map<String, dynamic> purchaseData) {
    if (kDebugMode) {
      print('❌ [PricelistController] Achat échoué: $purchaseData');
    }

    final String reason = purchaseData['failureReason'] ?? 'Raison inconnue';

    Get.snackbar(
      'Achat échoué',
      'L\'achat a échoué: $reason',
      backgroundColor: Colors.red,
      colorText: Colors.white,
      snackPosition: SnackPosition.BOTTOM,
    );
  }

  Future<void> loadUserData() async {
    user.value = _tempStorage.getCurrentUser();
    if (user.value != null) {
      username.value = user.value!.username;
    } else {
      username.value = 'Guest';
    }
  }

  Future<void> initializeDefaultSection() async {
    // Initialiser la section par défaut dans le packageController
    final packageController = Get.find<PackageController>();
    packageController.selectCategory(defaultSection.value);

    // Si la section est premium, attendre que les produits soient chargés puis ouvrir le bottomsheet
    if (defaultSection.value == 'premium') {
      // Attendre un peu plus longtemps pour que les produits soient chargés
      Future.delayed(const Duration(milliseconds: 1000), () {
        if (userProducts.isNotEmpty) {
          showProductSelectionBottomSheet();
        } else {
          if (kDebugMode) {
            print('⚠️ Aucun produit disponible pour le boost');
          }
        }
      });
    }
  }

  Future<void> loadUserProducts() async {
    try {
      final profile = await _profileService.getUserProfile();
      if (profile != null) {
        userProducts.value = profile.gallery;
        if (kDebugMode) {
          print('📦 Loaded ${userProducts.length} user products for boost');
        }
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error loading user products: $e');
      }
    }
  }

  void showProductSelectionBottomSheet() {
    if (userProducts.isEmpty) {
      Get.snackbar(
        tr('product_boost.no_products_available'),
        tr('product_boost.must_publish_first'),
        backgroundColor: Colors.orange,
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM,
      );
      return;
    }

    Get.bottomSheet(
      ProductSelectionBottomSheet(
        products: userProducts,
        preselectedProductId:
            selectedProductId.value > 0 ? selectedProductId.value : null,
        onProductSelected: (productId) {
          selectedProductId.value = productId;
          if (kDebugMode) {
            print('🎯 Product selected for boost: $productId');
          }
          // Procéder au processus de paiement du boost
          _handleProductBoostPayment(productId);
        },
      ),
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
    );
  }

  void _handleProductBoostPayment(int productId) {
    final packageController = Get.find<PackageController>();
    final premiumPackages =
        packageController.packages.where((p) => p.isPremium).toList();

    if (premiumPackages.isEmpty) {
      Get.snackbar(
        tr('error'),
        'Aucun package premium disponible pour le boost.',
        backgroundColor: Colors.red,
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM,
      );
      return;
    }

    final package = premiumPackages.first;

    if (kDebugMode) {
      print('🚀 [PricelistController] Démarrage du processus de boost');
      print('📦 [PricelistController] Package: ${package.name}');
      print('🎯 [PricelistController] Product ID: $productId');
    }

    selectedProductId.value = productId;

    if (Platform.isIOS) {
      // Sur iOS : Utiliser le produit Apple StoreKit stocké précédemment
      if (_selectedAppleProduct != null) {
        if (kDebugMode) {
          print(
              '🍎 [PricelistController] Utilisation du produit Apple stocké: ${_selectedAppleProduct!['productID']}');
        }
        // Démarrer l'achat avec le produit Apple et l'ID du produit utilisateur
        startIosPurchaseWithProduct(_selectedAppleProduct!,
            productId: productId);

        // Nettoyer le produit stocké
        _selectedAppleProduct = null;
      } else {
        if (kDebugMode) {
          print(
              '❌ [PricelistController] Aucun produit Apple stocké trouvé - fallback vers méthode classique');
        }
        // Fallback vers l'ancienne méthode
        startIosPurchase(package, productId: productId);
      }
    } else {
      // Sur Android : Système de coupons
      Get.toNamed('/coupon-activation', arguments: {
        'packageType': 'premium',
        'packageName': package.name,
        'productId': productId,
      });
    }
  }

  /// Lance un achat iOS pour un package donné
  Future<void> startIosPurchase(Package package,
      {int? productId, String? storageLabel}) async {
    if (!Platform.isIOS) {
      if (kDebugMode) {
        print(
            '⚠️ [PricelistController] Tentative d\'achat iOS sur une autre plateforme');
      }
      return;
    }

    try {
      if (kDebugMode) {
        print(
            '🛒 [PricelistController] Démarrage de l\'achat iOS pour: ${package.name}');
      }

      // Déterminer le type de package
      String packageType = 'premium';
      if (package.isStorage) {
        packageType = 'storage';
      } else if (package.isCertifEco ||
          package.isCertifClassic ||
          package.isCertifVip) packageType = 'certification';

      // Mapper vers l'ID produit iOS
      final iosProductId = _iapService.mapPackageToProductId(packageType,
          packageName: package.name);

      if (kDebugMode) {
        print('🛒 [PricelistController] ID produit iOS mappé: $iosProductId');
      }

      // Préparer les métadonnées pour le backend
      final metadata = <String, dynamic>{
        'backend_package_id': package.packageId,
        'package_type': packageType,
        'package_name': package.name,
        'user_id': user.value?.id,
      };

      if (productId != null) {
        metadata['boost_product_id'] = productId;
      }

      if (storageLabel != null && storageLabel.isNotEmpty) {
        metadata['storage_label'] = storageLabel;
      }

      if (kDebugMode) {
        print('🛒 [PricelistController] Métadonnées d\'achat: $metadata');
      }

      // Lancer l'achat
      final success =
          await _iapService.purchaseProduct(iosProductId, metadata: metadata);

      if (!success) {
        if (kDebugMode) {
          print('❌ [PricelistController] Échec du lancement de l\'achat');
        }
        _showPurchaseErrorDialog('Impossible de lancer l\'achat');
      }
    } catch (e) {
      if (kDebugMode) {
        print(
            '❌ [PricelistController] Erreur lors du lancement de l\'achat iOS: $e');
      }
      _showPurchaseErrorDialog('Erreur lors du lancement de l\'achat');
    }
  }

  /// Synchronise un achat iOS avec le backend
  Future<bool> _syncPurchaseWithBackend(String productId, String transactionId,
      Map<String, dynamic> validationResult,
      {Map<String, dynamic>? metadata}) async {
    try {
      if (kDebugMode) {
        print(
            '🔄 [PricelistController] Synchronisation backend pour: $productId');
        print('🔄 [PricelistController] Transaction ID: $transactionId');
      }

      final userId = user.value?.id;
      if (userId == null) {
        if (kDebugMode) {
          print('❌ [PricelistController] Utilisateur non connecté');
        }
        return false;
      }

      final url = Uri.parse('${ApiConstants.baseUrl}/iap/ios/verify/');

      final body = {
        'user_id': userId,
        'product_id': productId,
        'transaction_id': transactionId,
        'validation_result': validationResult,
        'platform': 'ios',
      };

      // Ajouter les métadonnées si présentes
      if (metadata != null) {
        body['metadata'] = metadata;
      }

      if (kDebugMode) {
        print('🔄 [PricelistController] Envoi au backend: $body');
      }

      final response = await http.post(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer ${_tempStorage.getAuthToken()}',
        },
        body: jsonEncode(body),
      );

      if (kDebugMode) {
        print(
            '🔄 [PricelistController] Réponse backend: ${response.statusCode}');
        print('🔄 [PricelistController] Corps de réponse: ${response.body}');
      }

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success'] == true) {
          if (kDebugMode) {
            print('✅ [PricelistController] Synchronisation backend réussie');
          }
          return true;
        }
      }

      if (kDebugMode) {
        print('❌ [PricelistController] Échec de la synchronisation backend');
      }
      return false;
    } catch (e) {
      if (kDebugMode) {
        print('❌ [PricelistController] Erreur lors de la synchronisation: $e');
      }
      return false;
    }
  }

  /// Affiche le dialogue de succès d'achat
  void _showPurchaseSuccessDialog(String productId) {
    if (kDebugMode) {
      print(
          '🎉 [PricelistController] Affichage du dialogue de succès pour: $productId');
    }

    Get.dialog(
      AlertDialog(
        backgroundColor: const Color(0xFF1E1E1E),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(
            color: Colors.green.withValues(alpha: 0.3),
            width: 1,
          ),
        ),
        title: Row(
          children: [
            Icon(
              Icons.check_circle,
              color: Colors.green,
              size: 28,
            ),
            const SizedBox(width: 10),
            Text(
              'Achat réussi !',
              style: TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Votre achat a été traité avec succès.',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.8),
                fontSize: 16,
              ),
            ),
          ],
        ),
        actions: [
          ElevatedButton(
            onPressed: () {
              Get.back();
              Get.offAllNamed('/main');
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: Text(
              'Continuer',
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  /// Affiche le dialogue d'erreur d'achat
  void _showPurchaseErrorDialog(String message) {
    if (kDebugMode) {
      print(
          '❌ [PricelistController] Affichage du dialogue d\'erreur: $message');
    }

    Get.dialog(
      AlertDialog(
        backgroundColor: const Color(0xFF1E1E1E),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(
            color: Colors.red.withValues(alpha: 0.3),
            width: 1,
          ),
        ),
        title: Row(
          children: [
            Icon(
              Icons.error,
              color: Colors.red,
              size: 28,
            ),
            const SizedBox(width: 10),
            Text(
              'Erreur d\'achat',
              style: TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        content: Text(
          message,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.8),
            fontSize: 16,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: Text(
              'OK',
              style: TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> fetchPackages() async {
    try {
      isLoading.value = true;

      final groupedPackages = await _packageService.getPackagesByType();

      // Create main package sections
      final List<Map<String, dynamic>> packages = [];

      // Add storage packages ONLY - we don't show certifications in pricelist anymore
      if (groupedPackages['storage']!.isNotEmpty) {
        final storagePackages = groupedPackages['storage']!;

        final storagePackageMap = {
          'title': 'pricelist_storage_space'.tr(),
          'description': 'pricelist_storage_desc'.tr(),
          'icon': '💾',
          'basePrice': storagePackages.first.price.toStringAsFixed(0),
          'subPackages': storagePackages
              .map((package) => _convertPackageToSubPackage(package, 'storage'))
              .toList(),
        };

        packages.add(storagePackageMap);
      }

      mainPackages.value = packages;
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error fetching packages: $e');
      }
    } finally {
      isLoading.value = false;
    }
  }

  Map<String, dynamic> _convertPackageToSubPackage(
      Package package, String type) {
    if (type == 'storage') {
      return {
        'storage': '${package.storage} MB',
        'price': package.price.toStringAsFixed(0),
        'duration': '${package.nbrDay} jours',
        'features': _extractFeatures(package.description),
        'marketingPoints': _extractMarketingPoints(package.description),
        'originalPackage': package, // Store the original package for later use
      };
    } else {
      // certification
      String level = 'STANDARD';
      if (package.isCertifEco) level = 'ECO';
      if (package.isCertifVip) level = 'VIP';
      if (package.isCertifClassic) level = 'CLASSIQUE';

      return {
        'level': level,
        'price': package.price.toStringAsFixed(0),
        'duration': '${package.nbrDay} jours',
        'features': _extractFeatures(package.description),
        'marketingPoints': _extractMarketingPoints(package.description),
        'originalPackage': package, // Store the original package for later use
      };
    }
  }

  List<String> _extractFeatures(String description) {
    // Split description by commas or newlines and filter out empty strings
    final features = description
        .split(RegExp(r',|\r?\n'))
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();

    // For simplicity, limit to first 5 features for now
    if (features.length > 5) {
      return features.sublist(0, 5);
    }
    return features;
  }

  List<String> _extractMarketingPoints(String description) {
    // Extract last 3 points as marketing points
    final points = description
        .split(RegExp(r',|\r?\n'))
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();

    if (points.length > 3) {
      return points.sublist(points.length - 3);
    }
    return points;
  }

  void subscribe(
      Map<String, dynamic> package, Map<String, dynamic> subPackage) async {
    Get.back();

    try {
      bool isLoggedIn = await checkUserLogin();
      if (!isLoggedIn) {
        _showLoginRequired();
        return;
      }

      // Pour les espaces de stockage, demander un label
      String? storageLabel;
      if (package['title'] == 'pricelist_storage_space'.tr()) {
        storageLabel = await showStorageLabelDialog(subPackage);
        if (storageLabel == null || storageLabel.isEmpty) {
          return; // L'utilisateur a annulé
        }
      }

      // Note: Pas de popup de chargement pour iOS StoreKit
      // Le dialogue natif iOS gère déjà l'interface utilisateur

      bool paymentSuccess =
          await processPayment(package, subPackage, storageLabel: storageLabel);
      if (paymentSuccess) {
        _showSuccessDialog(package, subPackage);
      } else {
        _showErrorDialog('pricelist_payment_failed'.tr());
      }
    } catch (e) {
      Get.back();
      _showErrorDialog('pricelist_error_occurred'.tr());
    }
  }

  Future<bool> checkUserLogin() async {
    return true; // Simuler que l'utilisateur est connecté
  }

  Future<bool> processPayment(
      Map<String, dynamic> package, Map<String, dynamic> subPackage,
      {String? storageLabel}) async {
    try {
      // Ici on devrait appeler l'API de paiement avec le label
      // Pour l'instant, c'est une simulation
      if (kDebugMode) {
        print('Processing payment with label: $storageLabel');
      }
      await Future.delayed(const Duration(seconds: 1));
      return true;
    } catch (e) {
      return false;
    }
  }

  void _showLoginRequired() {
    Get.dialog(
      AlertDialog(
        title: Text('pricelist_login_required'.tr()),
        content: Text('pricelist_login_to_subscribe'.tr()),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: Text('cancel'.tr()),
          ),
          ElevatedButton(
            onPressed: () {
              Get.back();
              Get.toNamed('/login');
            },
            child: Text('pricelist_login'.tr()),
          ),
        ],
      ),
    );
  }

  void _showSuccessDialog(
      Map<String, dynamic> package, Map<String, dynamic> subPackage) {
    Get.dialog(
      AlertDialog(
        backgroundColor: const Color(0xFF1E1E1E),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(
            color: ngoma.primaryColor.withValues(alpha: 0.2),
            width: 1,
          ),
        ),
        title: Row(
          children: [
            Text(
              package['icon'],
              style: const TextStyle(fontSize: 28),
            ),
            const SizedBox(width: 10),
            Text(
              'pricelist_congratulations'.tr(),
              style: TextStyle(
                color: ngoma.tertiaryColor,
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        content: Container(
          width: double.maxFinite,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: ngoma.primaryColor.withValues(alpha: 0.05),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: ngoma.primaryColor.withValues(alpha: 0.1),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'pricelist_subscription_success'.tr(),
                style: TextStyle(
                  color: ngoma.tertiaryColor.withValues(alpha: 0.7),
                  fontSize: 16,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Icon(
                    Icons.check_circle,
                    color: ngoma.primaryColor,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    package['title'],
                    style: TextStyle(
                      color: ngoma.tertiaryColor,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: ngoma.primaryColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'pricelist_duration'.tr(),
                          style: TextStyle(
                            color: ngoma.tertiaryColor.withValues(alpha: 0.6),
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          subPackage['duration'] ?? subPackage['storage'] ?? '',
                          style: TextStyle(
                            color: ngoma.tertiaryColor,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    Container(
                      width: 1,
                      height: 30,
                      color: ngoma.primaryColor.withValues(alpha: 0.2),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'pricelist_price'.tr(),
                          style: TextStyle(
                            color: ngoma.tertiaryColor.withValues(alpha: 0.6),
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${subPackage['price']} FCFA',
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
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: Text(
              'back'.tr(),
              style: TextStyle(
                color: ngoma.tertiaryColor.withValues(alpha: 0.7),
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              Get.back();
              Get.offAllNamed('/main');
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: ngoma.primaryColor,
              padding: const EdgeInsets.symmetric(
                horizontal: 24,
                vertical: 12,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'continue'.tr(),
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(width: 8),
                const Icon(
                  Icons.arrow_forward,
                  color: Colors.white,
                  size: 16,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showErrorDialog(String message) {
    Get.dialog(
      AlertDialog(
        title: Text('error'.tr()),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: Text('ok'.tr()),
          ),
        ],
      ),
    );
  }

  void contactSupport() {
    Get.bottomSheet(
      Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.grey[850],
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'pricelist_help_question'.tr(),
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 20),
            ListTile(
              leading: const Icon(Icons.message, color: Colors.white),
              title: Text('pricelist_whatsapp'.tr(),
                  style: TextStyle(color: Colors.white)),
              onTap: () {
                Get.back();
                // TODO: Implémenter l'ouverture de WhatsApp
              },
            ),
            ListTile(
              leading: const Icon(Icons.phone, color: Colors.white),
              title: Text('pricelist_phone_call'.tr(),
                  style: TextStyle(color: Colors.white)),
              onTap: () {
                Get.back();
                // TODO: Implémenter l'appel téléphonique
              },
            ),
            ListTile(
              leading: const Icon(Icons.email, color: Colors.white),
              title: Text('pricelist_email'.tr(),
                  style: TextStyle(color: Colors.white)),
              onTap: () {
                Get.back();
                // TODO: Implémenter l'envoi d'email
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<String?> showStorageLabelDialog(
      Map<String, dynamic> subPackage) async {
    final TextEditingController labelController = TextEditingController();

    return await Get.dialog<String>(
      Dialog(
        backgroundColor: AppThemeSystem.getSurfaceColor(Get.context!),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppThemeSystem.getBorderRadius(
              Get.context!, BorderRadiusType.large)),
        ),
        child: Padding(
          padding:
              EdgeInsets.all(AppThemeSystem.getSectionSpacing(Get.context!)),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.label_outline,
                      color: AppThemeSystem.primaryColor,
                      size: AppThemeSystem.getFontSize(
                          Get.context!, FontSizeType.h3)),
                  SizedBox(
                      width: AppThemeSystem.getElementSpacing(Get.context!)),
                  Flexible(
                    child: Text(
                      'pricelist_name_your_storage'.tr(),
                      style: AppThemeSystem.getTextStyle(
                        Get.context!,
                        FontSizeType.h4,
                        fontWeight: FontWeight.bold,
                        color: AppThemeSystem.getPrimaryTextColor(Get.context!),
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: AppThemeSystem.getElementSpacing(Get.context!)),
              Text(
                'pricelist_storage_label_desc'.tr(),
                style: AppThemeSystem.getTextStyle(
                  Get.context!,
                  FontSizeType.body2,
                  color: AppThemeSystem.getSecondaryTextColor(Get.context!),
                ),
              ),
              SizedBox(height: AppThemeSystem.getElementSpacing(Get.context!)),
              Container(
                padding: EdgeInsets.all(
                    AppThemeSystem.getElementSpacing(Get.context!)),
                decoration: BoxDecoration(
                  color: AppThemeSystem.primaryColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(
                      AppThemeSystem.getBorderRadius(
                          Get.context!, BorderRadiusType.medium)),
                  border: Border.all(
                    color: AppThemeSystem.primaryColor.withValues(alpha: 0.3),
                    width: 1,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(Icons.storage,
                        color: AppThemeSystem.primaryColor,
                        size: AppThemeSystem.getFontSize(
                            Get.context!, FontSizeType.body1)),
                    SizedBox(
                        width: AppThemeSystem.getAdaptiveSpacing(Get.context!,
                            baseSpacing: 8)),
                    Expanded(
                      child: Text(
                        subPackage['name'] ??
                            subPackage['storage'] ??
                            'Stockage',
                        style: AppThemeSystem.getTextStyle(
                          Get.context!,
                          FontSizeType.body1,
                          fontWeight: FontWeight.bold,
                          color:
                              AppThemeSystem.getPrimaryTextColor(Get.context!),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: AppThemeSystem.getSectionSpacing(Get.context!)),
              TextField(
                controller: labelController,
                style: AppThemeSystem.getTextStyle(
                  Get.context!,
                  FontSizeType.body1,
                  color: AppThemeSystem.getPrimaryTextColor(Get.context!),
                ),
                decoration: InputDecoration(
                  hintText: 'Ex: Mon entreprise, Photos famille...',
                  hintStyle: AppThemeSystem.getTextStyle(
                    Get.context!,
                    FontSizeType.body2,
                    color: AppThemeSystem.getSecondaryTextColor(Get.context!),
                  ),
                  filled: true,
                  fillColor: AppThemeSystem.getSurfaceColor(Get.context!),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(
                        AppThemeSystem.getBorderRadius(
                            Get.context!, BorderRadiusType.medium)),
                    borderSide: BorderSide(
                      color: AppThemeSystem.getBorderColor(Get.context!),
                    ),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(
                        AppThemeSystem.getBorderRadius(
                            Get.context!, BorderRadiusType.medium)),
                    borderSide: BorderSide(
                      color: AppThemeSystem.getBorderColor(Get.context!),
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(
                        AppThemeSystem.getBorderRadius(
                            Get.context!, BorderRadiusType.medium)),
                    borderSide: BorderSide(
                        color: AppThemeSystem.primaryColor, width: 2),
                  ),
                  prefixIcon: Icon(
                    Icons.edit,
                    color: AppThemeSystem.primaryColor,
                    size: AppThemeSystem.getFontSize(
                        Get.context!, FontSizeType.body1),
                  ),
                ),
                textCapitalization: TextCapitalization.words,
              ),
              SizedBox(height: AppThemeSystem.getSectionSpacing(Get.context!)),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Get.back(),
                    child: Text(
                      'cancel'.tr(),
                      style: AppThemeSystem.getTextStyle(
                        Get.context!,
                        FontSizeType.button,
                        color:
                            AppThemeSystem.getSecondaryTextColor(Get.context!),
                      ),
                    ),
                  ),
                  SizedBox(
                      width: AppThemeSystem.getAdaptiveSpacing(Get.context!,
                          baseSpacing: 8)),
                  Flexible(
                    child: ElevatedButton(
                      onPressed: () {
                        final label = labelController.text.trim();
                        if (label.isNotEmpty) {
                          Get.back(result: label);
                        } else {
                          Get.snackbar(
                            tr('error'),
                            tr('pricelist_label_required'),
                            backgroundColor: AppThemeSystem.errorColor,
                            colorText: AppThemeSystem.whiteColor,
                            snackPosition: SnackPosition.BOTTOM,
                          );
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppThemeSystem.primaryColor,
                        foregroundColor: AppThemeSystem.whiteColor,
                        minimumSize: Size(double.infinity,
                            AppThemeSystem.getButtonHeight(Get.context!)),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(
                              AppThemeSystem.getBorderRadius(
                                  Get.context!, BorderRadiusType.medium)),
                        ),
                      ),
                      child: Text(
                        'continue'.tr(),
                        style: AppThemeSystem.getTextStyle(
                          Get.context!,
                          FontSizeType.button,
                          fontWeight: FontWeight.w600,
                          color: AppThemeSystem.whiteColor,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Note: Apple IAP system completely removed - using coupon system only

  Future<bool> activateCoupon(String couponCode, String packageType) async {
    try {
      final userId = user.value?.id;
      if (userId == null) {
        throw Exception('User not logged in');
      }

      final response = await http.post(
        Uri.parse('${ApiConstants.baseUrl}/api/coupon/redeem'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer ${_tempStorage.getAuthToken()}',
        },
        body: jsonEncode({
          'user_id': userId,
          'coupon_code': couponCode,
          'package_type': packageType,
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success'] == true) {
          Get.snackbar(
            'Succès',
            data['message'] ?? 'Service activé avec succès',
            backgroundColor: Colors.green,
            colorText: Colors.white,
            snackPosition: SnackPosition.BOTTOM,
          );
          return true;
        }
      }

      throw Exception('Invalid coupon code');
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error activating coupon: $e');
      }
      rethrow;
    }
  }

  /// Lance un achat iOS pour un produit IAP spécifique
  Future<void> startIosPurchaseWithProduct(Map<String, dynamic> product,
      {String? storageLabel, int? productId}) async {
    if (!Platform.isIOS) {
      if (kDebugMode) {
        print(
            '⚠️ [PricelistController] Tentative d\'achat iOS sur une autre plateforme');
      }
      return;
    }

    try {
      final appleProductId = product['productID'];
      if (kDebugMode) {
        print(
            '🛒 [PricelistController] Démarrage de l\'achat iOS pour produit: $appleProductId');
        if (storageLabel != null) {
          print('🛒 [PricelistController] Label de stockage: $storageLabel');
        }
        if (productId != null) {
          print('🛒 [PricelistController] ID produit à booster: $productId');
        }
      }

      // Construire les métadonnées
      final metadata = <String, dynamic>{};
      if (storageLabel != null) {
        metadata['storage_label'] = storageLabel;
      }
      if (productId != null) {
        metadata['product_obj_id'] = productId;
      }

      await _iapService.purchaseProduct(appleProductId, metadata: metadata);
    } catch (e) {
      if (kDebugMode) {
        print('❌ [PricelistController] Erreur lors de l\'achat iOS: $e');
      }
      rethrow;
    }
  }

  /// Affiche une interface de sélection des produits IAP par type
  Future<Map<String, dynamic>?> showIAPProductSelection(
      String productType) async {
    if (kDebugMode) {
      print(
          '🛒 [PricelistController] Affichage sélection produits IAP pour: $productType');
    }

    // Filtrer les produits selon le type
    List<Map<String, dynamic>> filteredProducts = [];

    switch (productType.toLowerCase()) {
      case 'storage':
        filteredProducts = _iapService.availableProducts
            .where((product) =>
                product['productID'].toString().startsWith('STORAGE_'))
            .toList();
        break;
      case 'certification':
        filteredProducts = _iapService.availableProducts
            .where((product) =>
                product['productID'].toString().startsWith('CERTIFICATION_'))
            .toList();
        break;
      case 'boost':
      case 'premium':
        filteredProducts = _iapService.availableProducts
            .where((product) => product['productID'].toString() == 'PREMIUM')
            .toList();
        break;
    }

    if (filteredProducts.isEmpty) {
      Get.snackbar(
        'Erreur',
        'Aucun produit $productType disponible',
        backgroundColor: Colors.red,
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM,
      );
      return null;
    }

    return await Get.dialog<Map<String, dynamic>>(
      Dialog(
        backgroundColor: Colors.grey[900],
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(_getIconForProductType(productType),
                      color: ngoma.primaryColor, size: 28),
                  const SizedBox(width: 10),
                  Text(
                    'Choisir ${_getDisplayNameForProductType(productType)}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Liste des produits
              ...filteredProducts.map((product) => Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    child: Material(
                      color: Colors.grey[800],
                      borderRadius: BorderRadius.circular(8),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(8),
                        onTap: () => Get.back(result: product),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      product['displayName'] ??
                                          product['productID'],
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 16,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      product['description'] ?? '',
                                      style: TextStyle(
                                        color: Colors.grey[400],
                                        fontSize: 14,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Text(
                                product['priceFormatted'] ?? '',
                                style: TextStyle(
                                  color: ngoma.primaryColor,
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  )),

              const SizedBox(height: 20),

              // Bouton Annuler
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Get.back(),
                    child: Text(
                      'Annuler',
                      style: TextStyle(color: Colors.grey[400]),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  IconData _getIconForProductType(String productType) {
    switch (productType.toLowerCase()) {
      case 'storage':
        return Icons.storage;
      case 'certification':
        return Icons.verified;
      case 'boost':
      case 'premium':
        return Icons.rocket_launch;
      default:
        return Icons.shopping_cart;
    }
  }

  String _getDisplayNameForProductType(String productType) {
    switch (productType.toLowerCase()) {
      case 'storage':
        return 'un plan de stockage';
      case 'certification':
        return 'une certification';
      case 'boost':
      case 'premium':
        return 'un boost premium';
      default:
        return 'un produit';
    }
  }

  /// Récupère les produits StoreKit pour iOS selon le type (observable)
  List<Map<String, dynamic>> getStoreKitProductsForCategory(
      String productType) {
    if (!Platform.isIOS) return [];

    switch (productType.toLowerCase()) {
      case 'storage':
        // Afficher tous les produits de stockage disponibles
        return storeKitProducts
            .where((product) =>
                product['productID'].toString().startsWith('STORAGE_'))
            .toList()
          ..sort((a, b) {
            // Trier par ordre de prix/capacité : L, M, S, ELITE
            final orderMap = {
              'STORAGE_L': 0,
              'STORAGE_M': 1, 
              'STORAGE_S': 2,
              'STORAGE_ELITE': 3
            };
            final orderA = orderMap[a['productID']] ?? 99;
            final orderB = orderMap[b['productID']] ?? 99;
            return orderA.compareTo(orderB);
          });
      case 'certification':
        // Afficher toutes les certifications disponibles
        return storeKitProducts
            .where((product) =>
                product['productID'].toString().startsWith('CERTIFICATION_'))
            .toList()
          ..sort((a, b) {
            // Trier par ordre : ECO, CLASSIC, VIP
            final orderMap = {
              'CERTIFICATION_ECO': 0,
              'CERTIFICATION_CLASSIC': 1,
              'CERTIFICATION_VIP': 2
            };
            final orderA = orderMap[a['productID']] ?? 99;
            final orderB = orderMap[b['productID']] ?? 99;
            return orderA.compareTo(orderB);
          });
      case 'boost':
      case 'premium':
        // Pour le boost/premium, afficher uniquement le produit PREMIUM
        return storeKitProducts
            .where((product) => product['productID'].toString() == 'PREMIUM')
            .toList();
      default:
        return [];
    }
  }

  /// Gère la sélection d'un produit StoreKit pour iOS
  Future<void> onStoreKitProductSelected(Map<String, dynamic> product) async {
    if (kDebugMode) {
      print(
          '🎮 [PricelistController] Produit StoreKit sélectionné: ${product['productID']}');
    }

    try {
      final productId = product['productID'] as String;

      // Déterminer le type de produit
      if (productId.startsWith('STORAGE_')) {
        if (kDebugMode) {
          print(
              '🛒 [PricelistController] Produit de stockage détecté, demande de label');
        }
        // Pour le stockage, demander le label
        final storageLabel =
            await showStorageLabelDialog({'name': product['displayName']});
        if (kDebugMode) {
          print('🛒 [PricelistController] Label reçu: $storageLabel');
        }
        if (storageLabel != null && storageLabel.isNotEmpty) {
          await startIosPurchaseWithProduct(product,
              storageLabel: storageLabel);
        } else {
          if (kDebugMode) {
            print('⚠️ [PricelistController] Pas de label fourni, achat annulé');
          }
        }
      } else if (productId == 'PREMIUM') {
        if (kDebugMode) {
          print(
              '🎯 [PricelistController] Produit PREMIUM détecté, ouvrir sélection de produit d\'abord');
        }
        // Pour PREMIUM (boost), d'abord charger et ouvrir la sélection de produit
        await loadUserProducts();

        if (userProducts.isEmpty) {
          if (kDebugMode) {
            print(
                '⚠️ [PricelistController] Aucun produit disponible pour le boost');
          }
          Get.snackbar(
            tr('product_boost.no_products_available'),
            tr('product_boost.must_publish_first'),
            backgroundColor: Colors.orange,
            colorText: Colors.white,
          );
          return;
        }

        // Stocker le produit Apple sélectionné pour utilisation ultérieure
        _selectedAppleProduct = product;

        // Ouvrir la sélection de produit utilisateur
        showProductSelectionBottomSheet();
      } else if (productId.startsWith('CERTIFICATION_')) {
        if (kDebugMode) {
          print(
              '📋 [PricelistController] Produit CERTIFICATION détecté, démarrer flow documents');
        }

        // Pour les certifications iOS, utiliser le même flow qu'Android
        // Trouver le package backend correspondant
        final packageController = Get.find<PackageController>();
        Package? certificationPackage;

        if (productId == 'CERTIFICATION_ECO') {
          try {
            certificationPackage = packageController.packages.firstWhere(
              (p) => p.isCertifEco,
            );
          } catch (e) {
            certificationPackage = null;
          }
        } else if (productId == 'CERTIFICATION_CLASSIC') {
          try {
            certificationPackage = packageController.packages.firstWhere(
              (p) => p.isCertifClassic,
            );
          } catch (e) {
            certificationPackage = null;
          }
        } else if (productId == 'CERTIFICATION_VIP') {
          try {
            certificationPackage = packageController.packages.firstWhere(
              (p) => p.isCertifVip,
            );
          } catch (e) {
            certificationPackage = null;
          }
        }

        if (certificationPackage != null &&
            certificationPackage.packageId != 0) {
          if (kDebugMode) {
            print(
                '📦 [PricelistController] Package trouvé: ${certificationPackage.name}');
          }

          // Stocker le produit Apple pour plus tard
          _selectedAppleProduct = product;

          // Sauvegarder l'info pour la certification iOS
          final lifecycleService = Get.find<AppLifecycleService>();
          lifecycleService.saveState('certification_package_id',
              certificationPackage.packageId.toString());
          lifecycleService.saveState(
              'certification_package_name', certificationPackage.name);
          lifecycleService.saveState(
              'certification_package_data', certificationPackage.toJson());
          lifecycleService.saveState('certification_platform', 'ios');
          lifecycleService.saveState('certification_apple_product', product);

          // Aller vers le flow de documents (comme Android)
          Get.toNamed(Routes.DOCUMENT_TYPE_SELECTION);
        } else {
          if (kDebugMode) {
            print('❌ [PricelistController] Package certification non trouvé');
          }
          Get.snackbar(
            'Erreur',
            'Package certification non trouvé',
            backgroundColor: Colors.red,
            colorText: Colors.white,
          );
        }
      } else {
        // Pour les autres types (stockage), achat direct
        await startIosPurchaseWithProduct(product);
      }
    } catch (e) {
      if (kDebugMode) {
        print(
            '❌ [PricelistController] Erreur lors de la sélection du produit: $e');
      }
      Get.snackbar(
        'Erreur',
        'Erreur lors du lancement de l\'achat',
        backgroundColor: Colors.red,
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM,
      );
    }
  }
}
