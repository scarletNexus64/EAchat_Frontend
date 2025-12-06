import 'dart:io';
import 'package:flutter/material.dart';
import 'package:get/get.dart' hide Trans;
import 'package:flutter/foundation.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:eachat/app/data/models/ngoma_package.dart';
import 'package:eachat/app/data/services/payment_service.dart';
import 'package:eachat/app/data/services/package_service.dart';
import 'package:eachat/app/data/services/user_preference_service.dart';
import 'package:eachat/app/data/services/app_lifecycle_service.dart';
import 'package:eachat/app/data/provider/package_provider.dart';
import 'package:eachat/app/modules/pricelist/controllers/pricelist_controller.dart';
import 'package:eachat/app/routes/app_pages.dart';

class PackageController extends GetxController {
  final PackageService packageService = Get.find<PackageService>();
  final PaymentService paymentService = Get.find<PaymentService>();
  final UserPreferenceService userPreferenceService =
      Get.find<UserPreferenceService>();
  late final AppLifecycleService _lifecycleService;

  final RxList<Package> packages = <Package>[].obs;
  final RxBool isLoading = false.obs;
  final RxString selectedCategory = 'all'.obs;

  @override
  void onInit() {
    super.onInit();

    // Initialiser AppLifecycleService
    _lifecycleService = Get.find<AppLifecycleService>();

    // Ajouter listeners pour la sauvegarde automatique
    ever(selectedCategory, (_) => _saveCurrentState());

    loadPackages();

    // Restaurer l'état si nécessaire
    _restoreStateIfNeeded();
  }

  Future<void> loadPackages() async {
    try {
      isLoading.value = true;
      // Get all packages from package service
      packages.value = await packageService.getAllPackages();

      // Also get premium packages which are filtered out in getAllPackages
      final response = await Get.find<PackageProvider>().getAllPackages();
      if (response.statusCode == 200 && response.body != null) {
        final List<dynamic> allPackagesData = response.body;
        final allPackages = allPackagesData
            .map((data) => Package.fromJson(data))
            .where((package) => package.active)
            .toList();
        packages.value = allPackages;
      }
    } catch (e) {
      // Get.snackbar('Erreur', 'Impossible de charger les forfaits');
    } finally {
      isLoading.value = false;
    }
  }

  List<Package> get filteredPackages {
    switch (selectedCategory.value) {
      case 'storage':
        return packages.where((p) => p.isStorage).toList();
      case 'premium':
        return packages.where((p) => p.isPremium).toList();
      case 'certification':
        return packages
            .where((p) => p.isCertifClassic || p.isCertifEco || p.isCertifVip)
            .toList();
      default:
        return packages;
    }
  }

  void selectCategory(String category) {
    selectedCategory.value = category;
    _saveCurrentState();
  }

  String getCategoryIcon(Package package) {
    if (package.isStorage) return 'Wallet';
    if (package.isPremium) return 'Star';
    if (package.isCertifClassic || package.isCertifEco || package.isCertifVip) {
      return 'Doublecheck';
    }
    return 'Gift';
  }

  String getCategoryColor(Package package) {
    if (package.isStorage) return '#4CAF50';
    if (package.isPremium) return '#FF9800';
    if (package.isCertifVip) return '#9C27B0';
    if (package.isCertifEco) return '#2196F3';
    if (package.isCertifClassic) return '#607D8B';
    return '#757575';
  }

  void onPackageSelected(Package package) {
    if (kDebugMode) {
      print('📦 [PackageController] Package sélectionné: ${package.name}');
      print('📦 [PackageController] Type: ${_getPackageType(package)}');
      print(
          '📦 [PackageController] Plateforme: ${Platform.isIOS ? 'iOS' : 'Android'}');
    }

    // Sauvegarder le package sélectionné
    _lifecycleService.saveState('package_selected_id', package.packageId);
    _lifecycleService.saveState('package_selected_name', package.name);
    _saveCurrentState();

    // Logique unifiée pour toutes les plateformes
    if (Platform.isIOS) {
      try {
        final pricelistController = Get.find<PricelistController>();

        if (kDebugMode) {
          print(
              '📦 [PackageController] Utilisation des IAP iOS pour: ${package.name}');
        }

        // Pour les packages de certification - même flow qu'Android (upload documents d'abord)
        if (package.isCertifClassic ||
            package.isCertifEco ||
            package.isCertifVip) {
          if (kDebugMode) {
            print(
                '📦 [PackageController] Démarrage processus certification iOS (upload documents d\'abord)');
          }
          // Sauvegarder le package pour les étapes suivantes (même logique qu'Android)
          _lifecycleService.saveState(
              'certification_package_id', package.packageId.toString());
          _lifecycleService.saveState(
              'certification_package_name', package.name);
          _lifecycleService.saveState(
              'certification_package_data', package.toJson());
          _lifecycleService.saveState(
              'certification_platform', 'ios'); // Marquer que c'est iOS

          // Aller directement à la sélection de documents (même flow qu'Android)
          Get.toNamed(Routes.DOCUMENT_TYPE_SELECTION);
        } else if (package.isPremium) {
          if (kDebugMode) {
            print('📦 [PackageController] Démarrage IAP pour premium (boost)');
          }
          // Pour les packages premium (boost), utiliser la nouvelle interface de sélection
          _handleIosBoostPurchase(package, pricelistController);
        } else if (package.isStorage) {
          if (kDebugMode) {
            print('📦 [PackageController] Démarrage IAP pour stockage');
          }
          _handleIosStoragePurchase(package, pricelistController);
        } else {
          if (kDebugMode) {
            print(
                '📦 [PackageController] Type de package non reconnu, utilisation du flux par défaut');
          }
          Get.toNamed(Routes.SOUSCRIBTION, arguments: package);
        }
      } catch (e) {
        // Fallback si pas de PricelistController
        if (kDebugMode) {
          print('❌ [PackageController] Erreur avec Apple IAP: $e');
        }
        Get.toNamed(Routes.SOUSCRIBTION, arguments: package);
      }
    } else {
      // Android/Web - flux existant
      if (package.isCertifClassic ||
          package.isCertifEco ||
          package.isCertifVip) {
        // Sauvegarder le package pour les étapes suivantes
        _lifecycleService.saveState(
            'certification_package_id', package.packageId.toString());
        _lifecycleService.saveState('certification_package_name', package.name);
        _lifecycleService.saveState(
            'certification_package_data', package.toJson());

        // Aller directement à la sélection de documents
        Get.toNamed(Routes.DOCUMENT_TYPE_SELECTION);
      } else if (package.isPremium) {
        // Pour les packages premium (boost), ouvrir le bottomsheet de sélection de produit
        try {
          final pricelistController = Get.find<PricelistController>();
          pricelistController.showProductSelectionBottomSheet();
        } catch (e) {
          // Fallback si pas de PricelistController
          Get.toNamed(Routes.SOUSCRIBTION, arguments: package);
        }
      } else {
        // Pour les autres packages, aller directement à la souscription
        Get.toNamed(Routes.SOUSCRIBTION, arguments: package);
      }
    }
  }

  /// Détermine le type d'un package
  String _getPackageType(Package package) {
    if (package.isStorage) return 'storage';
    if (package.isPremium) return 'premium';
    if (package.isCertifEco) return 'certification_eco';
    if (package.isCertifClassic) return 'certification_classic';
    if (package.isCertifVip) return 'certification_vip';
    return 'unknown';
  }

  /// Gère l'achat iOS pour les packages premium (boost)
  Future<void> _handleIosBoostPurchase(
      Package package, PricelistController pricelistController) async {
    try {
      if (kDebugMode) {
        print(
            '📦 [PackageController] Gestion achat boost iOS: ${package.name}');
      }

      // 1. D'abord charger les produits de l'utilisateur
      await pricelistController.loadUserProducts();

      // 2. Vérifier qu'il y a des produits à booster
      if (pricelistController.userProducts.isEmpty) {
        if (kDebugMode) {
          print(
              '📦 [PackageController] Aucun produit disponible pour le boost');
        }
        Get.snackbar(
          'product_boost.no_products_available'.tr(),
          'product_boost.must_publish_first'.tr(),
          backgroundColor: Colors.orange,
          colorText: Colors.white,
        );
        return;
      }

      // 3. Ouvrir le bottom sheet de sélection de produit
      pricelistController.showProductSelectionBottomSheet();

      // Note: Le reste du processus (achat Apple) se fait dans
      // PricelistController.onProductSelected() quand l'utilisateur
      // sélectionne un produit spécifique à booster
    } catch (e) {
      if (kDebugMode) {
        print('❌ [PackageController] Erreur achat boost iOS: $e');
      }
      // Fallback vers l'ancien système de sélection de produit
      pricelistController.showProductSelectionBottomSheet();
    }
  }

  /// Gère l'achat iOS pour le stockage
  Future<void> _handleIosStoragePurchase(
      Package package, PricelistController pricelistController) async {
    try {
      if (kDebugMode) {
        print(
            '📦 [PackageController] Gestion achat stockage iOS: ${package.name}');
      }

      // 1. D'abord afficher les options de stockage disponibles
      final selectedProduct =
          await pricelistController.showIAPProductSelection('storage');
      if (selectedProduct == null) {
        if (kDebugMode) {
          print(
              '📦 [PackageController] Achat annulé - aucun produit sélectionné');
        }
        return; // Utilisateur a annulé
      }

      if (kDebugMode) {
        print(
            '📦 [PackageController] Produit sélectionné: ${selectedProduct['productID']}');
      }

      // 2. Ensuite demander un label pour le stockage
      final storageLabel = await _showStorageLabelDialog(package);
      if (storageLabel == null || storageLabel.isEmpty) {
        if (kDebugMode) {
          print('📦 [PackageController] Achat annulé - pas de label');
        }
        return; // Utilisateur a annulé
      }

      if (kDebugMode) {
        print('📦 [PackageController] Label de stockage: $storageLabel');
      }

      // 3. Lancer l'achat IAP avec le produit sélectionné et le label
      await pricelistController.startIosPurchaseWithProduct(selectedProduct,
          storageLabel: storageLabel);
    } catch (e) {
      if (kDebugMode) {
        print('❌ [PackageController] Erreur achat stockage iOS: $e');
      }
      // Fallback vers le flux Android
      Get.toNamed(Routes.SOUSCRIBTION, arguments: package);
    }
  }

  /// Affiche le dialogue de saisie du label de stockage (même logique qu'Android)
  Future<String?> _showStorageLabelDialog(Package package) async {
    if (kDebugMode) {
      print(
          '📦 [PackageController] Affichage du dialogue de label pour: ${package.name}');
    }

    // Utiliser la même méthode que le PricelistController mais depuis ici
    try {
      final pricelistController = Get.find<PricelistController>();

      // Créer un subPackage temporaire pour la compatibilité
      final subPackage = {
        'storage': '${package.storage} MB',
        'price': package.price.toStringAsFixed(0),
      };

      return await pricelistController.showStorageLabelDialog(subPackage);
    } catch (e) {
      if (kDebugMode) {
        print(
            '❌ [PackageController] Erreur lors de l\'affichage du dialogue: $e');
      }
      return null;
    }
  }

  /// Restaure l'état si l'utilisateur revient d'un changement d'application récent
  void _restoreStateIfNeeded() {
    try {
      if (_lifecycleService.hasRecentlySwitchedApps) {
        // Restaurer la catégorie sélectionnée
        final savedCategory =
            _lifecycleService.getState<String>('package_selected_category');
        if (savedCategory != null && savedCategory.isNotEmpty) {
          selectedCategory.value = savedCategory;
        }

        if (kDebugMode) {
          print('✅ État des packages restauré depuis AppLifecycleService');
          print('   - Catégorie: ${selectedCategory.value}');
        }
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur lors de la restauration de l\'état des packages: $e');
      }
    }
  }

  /// Sauvegarde l'état actuel dans AppLifecycleService
  void _saveCurrentState() {
    try {
      // Sauvegarder la catégorie sélectionnée
      _lifecycleService.saveState(
          'package_selected_category', selectedCategory.value);

      if (kDebugMode) {
        print('💾 État des packages sauvegardé dans AppLifecycleService');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur lors de la sauvegarde de l\'état des packages: $e');
      }
    }
  }
}
