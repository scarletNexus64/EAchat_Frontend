import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart' hide Trans;
import 'package:eachat/app/data/core/ngoma_exception.dart';
import 'package:eachat/app/data/models/ngoma_location.dart';
import 'package:eachat/app/data/models/ngoma_product.dart';
import 'package:eachat/app/data/models/ngoma_profile.dart';
import 'package:eachat/app/data/models/ngoma_user.dart';
import 'package:eachat/app/data/provider/comment_provider.dart';
import 'package:eachat/app/data/provider/product_provider.dart';
import 'package:eachat/app/data/services/comment_service.dart';
import 'package:eachat/app/data/services/location_service.dart';
import 'package:eachat/app/data/services/profile_service.dart';
import 'package:eachat/app/data/services/subscription_service.dart';
import 'package:eachat/app/data/storage/temp_storage_service.dart';
import 'package:eachat/app/data/services/app_lifecycle_service.dart';
import 'package:eachat/app/modules/profile/views/add_comment.dart';
import 'package:eachat/app/modules/profile/views/package_selection_bottom_sheet.dart';
import 'package:eachat/app/modules/profile/views/product_options_bottom_sheet.dart';
import 'package:eachat/app/modules/profile/views/profile_gallery_view.dart';
import 'package:eachat/app/data/models/ngoma_comment.dart' as cm;
import 'package:eachat/app/routes/app_pages.dart';
import 'package:eachat/app/utils/theme/ngoma_theme.dart';
import 'package:eachat/app/utils/widgets/error_snackbar.dart';

class ProfileController extends GetxController
    with GetTickerProviderStateMixin {
  // Services
  final ProfileService _profileService = Get.find();
  final TempStorageService _tempStorage = Get.find();
  final CommentService _commentService = Get.find<CommentService>();
  final CommentProvider _commentProvider = Get.find<CommentProvider>();
  late final AppLifecycleService _lifecycleService;

  final location = ''.obs;
  final RxList<Location> userLocations = <Location>[].obs;

  final ProductProvider _productProvider = Get.find<ProductProvider>();

  // Getters
  bool get isUserLoggedIn => _tempStorage.isUserLoggedIn();
  // Getters
  CommentProvider get commentProvider => _commentProvider;

  final hasActiveCertification = false.obs;

  final hasCertification = false.obs;
  final certificationType = 'classic'.obs; // 'classic', 'eco', 'vip'

  // TabController
  TabController? tabController;

  final SubscriptionService _subscriptionService =
      Get.find<SubscriptionService>();

// Variables pour la sélection multiple
  final isSelectionMode = false.obs;
  final selectedProductIds = <int>[].obs;
  final selectedGalleryItems = <GalleryItem>[].obs;

  // Observable states
  final isLoading = true.obs;
  final hasError = false.obs;
  final errorMessage = ''.obs;

  // Profile data
  final profileImage = ''.obs;
  final username = ''.obs;
  final memberSince = ''.obs;
  final postsCount = 0.obs;
  final bio = ''.obs;
  final packages = <UserPackage>[].obs;

  // Nouveaux champs pour les souscriptions
  final subscriptions = <SubscriptionWithGallery>[].obs;

  // Gallery management
  final allGalleryItems = <GalleryItem>[].obs;
  final filteredGalleryItems = <GalleryItem>[].obs;
  final selectedPackageIndex = 0.obs;

  // Comments
  final commentsLoading = false.obs;
  final userComments = <cm.Comment>[].obs;

  @override
  void onInit() {
    super.onInit();
    _lifecycleService = Get.find<AppLifecycleService>();
    checkUserCertification();
    // Listen to changes in the CommentProvider's receivedComments
    ever(_commentProvider.receivedComments.obs, (comments) {
      print(
          '📣 CommentProvider updated, we now have ${comments.length} comments');
      userComments.value = List<cm.Comment>.from(comments);
    });

    if (isUserLoggedIn) {
      _initTabController();
      loadUserProfile();
      loadUserLocation();
      _restoreStateIfNeeded();
    }
  }

  // Méthode pour commencer le mode sélection
  void startSelectionMode(GalleryItem item) {
    isSelectionMode.value = true;
    toggleProductSelection(item);
  }

  Future<void> checkUserCertification() async {
    try {
      // Rechercher une souscription de certification active
      final response = await _profileService.getUserProfile();

      if (response != null && response.subscriptions.isNotEmpty) {
        // Parcourir les souscriptions pour trouver une certification active
        for (var sub in response.subscriptions) {
          final subInfo = sub.subscriptionInfo;

          // Ignorer les souscriptions expirées ou gelées
          if (subInfo.isExpired || subInfo.isFreezed) continue;

          // Vérifier si c'est une certification
          final package = subInfo.package;
          if (package != null) {
            // Vérifier les attributs de certification
            if (package.name.toLowerCase().contains('certif') ||
                (package is Map<String, dynamic> &&
                    (package.isCertifClassic == true ||
                        package.isCertifEco == true ||
                        package.isCertifVip == true))) {
              hasActiveCertification.value = true;

              if (kDebugMode) {
                print(
                    '✅ L\'utilisateur a une certification active: ${package.name}');
                if (subInfo.expiredDate != null) {
                  print(
                      '📅 Expire le: ${subInfo.expiredDate!.toIso8601String()}');
                }
              }

              return; // Une certification active a été trouvée
            }
          }
        }
      }

      // Si on arrive ici, aucune certification active n'a été trouvée
      hasActiveCertification.value = false;
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur lors de la vérification de certification: $e');
      }
      hasActiveCertification.value = false;
    }
  }

  // Méthode pour savoir si on doit afficher un badge de certification sur un produit
  bool shouldShowCertificationOnProduct(GalleryItem item) {
    return hasActiveCertification.value;
  }

  String getCertificationType() {
    return certificationType.value;
  }

  bool isItemFrozen(GalleryItem item) {
    // Trouver la souscription correspondante
    if (item.subscriptionId != null) {
      final subscription = subscriptions.firstWhereOrNull(
          (sub) => sub.subscriptionInfo.id == item.subscriptionId);

      if (subscription != null) {
        return subscription.subscriptionInfo.isFreezed ||
            subscription.subscriptionInfo.isExpired;
      }
    }

    return false;
  }

  String getFrozenBadgeText(GalleryItem item) {
    if (item.subscriptionId != null) {
      final subscription = subscriptions.firstWhereOrNull(
          (sub) => sub.subscriptionInfo.id == item.subscriptionId);

      if (subscription != null) {
        if (subscription.subscriptionInfo.isFreezed) {
          return 'Gelé';
        } else if (subscription.subscriptionInfo.isExpired) {
          return 'Expiré';
        }
      }
    }

    return '';
  }

  bool isSubscriptionFrozen(int subscriptionId) {
    final subscription = subscriptions
        .firstWhereOrNull((sub) => sub.subscriptionInfo.id == subscriptionId);

    if (subscription != null) {
      return subscription.subscriptionInfo.isFreezed ||
          subscription.subscriptionInfo.isExpired;
    }

    return false;
  }

// Méthode pour basculer la sélection d'un produit
  void toggleProductSelection(GalleryItem item) {
    if (selectedGalleryItems.contains(item)) {
      selectedGalleryItems.remove(item);
      selectedProductIds.remove(item.id); // Utiliser directement item.id
    } else {
      selectedGalleryItems.add(item);
      selectedProductIds.add(item.id); // Utiliser directement item.id
    }

    // Si on n'a plus d'éléments sélectionnés, on quitte le mode sélection
    if (selectedGalleryItems.isEmpty) {
      cancelSelectionMode();
    }
  }

// Méthode pour annuler le mode sélection
  void cancelSelectionMode() {
    isSelectionMode.value = false;
    selectedGalleryItems.clear();
    selectedProductIds.clear();
  }

// Méthode pour sélectionner tous les produits visibles
  void selectAllVisibleProducts() {
    for (var item in filteredGalleryItems) {
      if (!selectedGalleryItems.contains(item)) {
        selectedGalleryItems.add(item);
        selectedProductIds.add(item.id);
      }
    }
  }

  void _handleDeleteProducts() async {
    // Montrer un indicateur de chargement
    final loadingDialog = Get.dialog(
      Center(
        child: Container(
          padding: EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.grey[900],
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(ngoma.primaryColor),
              ),
              SizedBox(height: 5),
            ],
          ),
        ),
      ),
      barrierDismissible: false,
    );

    try {
      int successCount = 0;
      int failCount = 0;

      // Parcourir tous les produits sélectionnés et les supprimer un par un
      for (int productId in selectedProductIds) {
        try {
          final response = await _productProvider.deleteProduct(productId);

          if (response.statusCode == 200 || response.statusCode == 204) {
            successCount++;
          } else {
            failCount++;
          }
        } catch (e) {
          failCount++;
          if (kDebugMode) {
            print('❌ Erreur lors de la suppression du produit $productId: $e');
          }
        }
      }

      // Fermer le dialogue de chargement
      Get.back();

      // Afficher le résultat
      if (successCount > 0 && failCount == 0) {
        // Tous les produits ont été supprimés avec succès
        String message = successCount == 1
            ? 'profile_management.delete_success_single'.tr()
            : 'profile_management.delete_success_multiple'
                .tr(namedArgs: {'count': successCount.toString()});

        Get.snackbar(
          'profile_management.delete_success_title'.tr(),
          message,
          backgroundColor: Colors.green[700],
          colorText: Colors.white,
          snackPosition: SnackPosition.BOTTOM,
        );

        // Rafraîchir la galerie
        refreshProfile();
      } else if (successCount > 0 && failCount > 0) {
        // Certains produits ont été supprimés, d'autres non
        Get.snackbar(
          'profile_management.delete_partial_title'.tr(),
          'profile_management.delete_partial_success'.tr(namedArgs: {
            'successCount': successCount.toString(),
            'failCount': failCount.toString()
          }),
          backgroundColor: Colors.orange[700],
          colorText: Colors.white,
          snackPosition: SnackPosition.BOTTOM,
        );

        // Rafraîchir la galerie
        refreshProfile();
      } else {
        // Aucun produit n'a été supprimé
        Get.snackbar(
          'profile_management.delete_failed_title'.tr(),
          'profile_management.delete_failed'.tr(),
          backgroundColor: Colors.red[700],
          colorText: Colors.white,
          snackPosition: SnackPosition.BOTTOM,
        );
      }
    } catch (e) {
      // Fermer le dialogue de chargement
      Get.back();

      Get.snackbar(
        'common.error_title'.tr(),
        'Une erreur est survenue: ${e.toString()}',
        backgroundColor: Colors.red[700],
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM,
      );
    } finally {
      // Réinitialiser la sélection
      cancelSelectionMode();
    }
  }

  void showProductOptions(BuildContext context) {
    if (selectedGalleryItems.isEmpty) return;

    // Vérifier si on est dans l'onglet "Tous" (index 0)
    final bool isMoveEnabled = selectedPackageIndex.value != 0;

    Get.bottomSheet(
      ProductOptionsBottomSheet(
        onModify: () {
          // Vérifier qu'il y a bien des éléments sélectionnés avant de modifier
          if (selectedGalleryItems.isNotEmpty &&
              selectedProductIds.isNotEmpty) {
            Get.back(); // Fermer la bottom sheet
            _handleEditProduct(); // Méthode pour rediriger vers l'écran de modification
          }
        },
        onDelete: () {
          // Vérifier qu'il y a bien des éléments sélectionnés avant de supprimer
          if (selectedGalleryItems.isNotEmpty &&
              selectedProductIds.isNotEmpty) {
            Get.back(); // Fermer la bottom sheet
            _showDeleteConfirmation(context);
          }
        },
        onMove: () {
          // Vérifier qu'il y a bien des éléments sélectionnés avant de déplacer
          if (selectedGalleryItems.isNotEmpty &&
              selectedProductIds.isNotEmpty) {
            Get.back(); // Fermer la bottom sheet d'options
            _showPackageSelectionSheet(context);
          }
        },
        onBoost: () {
          // Vérifier qu'il y a bien un seul élément sélectionné avant de booster
          if (selectedGalleryItems.length == 1 &&
              selectedProductIds.isNotEmpty) {
            Get.back(); // Fermer la bottom sheet
            _handleBoostProduct(); // Méthode pour rediriger vers pricelist premium
          }
        },
        selectionCount: selectedGalleryItems.length,
        isMoveEnabled: isMoveEnabled, // Passer le paramètre
      ),
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
    );
  }

  /// Nettoie les données JSON du produit avant de créer le modèle Product
  /// Inspiré de la méthode dans post_controller.dart
  Map<String, dynamic> _cleanProductDataForEdit(Map<String, dynamic> rawData) {
    final cleanedData = Map<String, dynamic>.from(rawData);

    try {
      // Nettoyer les translations si elles existent
      if (cleanedData.containsKey('category') &&
          cleanedData['category'] != null) {
        final categoryData = cleanedData['category'] as Map<String, dynamic>;
        if (categoryData.containsKey('translations') &&
            categoryData['translations'] != null) {
          // S'assurer que les traductions sont au bon format
          final translations = categoryData['translations'];
          if (translations is Map<String, dynamic>) {
            try {
              categoryData['translations'] =
                  Map<String, String>.from(translations);
            } catch (e) {
              if (kDebugMode) {
                print(
                    '⚠️ Impossible de convertir les traductions de catégorie: $e');
              }
              categoryData['translations'] = null;
            }
          }
        }

        // Nettoyer les sous-catégories
        if (categoryData.containsKey('subcategories') &&
            categoryData['subcategories'] != null) {
          final subcategories = categoryData['subcategories'] as List;
          for (var subcat in subcategories) {
            if (subcat is Map<String, dynamic>) {
              if (subcat.containsKey('translations') &&
                  subcat['translations'] != null) {
                final translations = subcat['translations'];
                if (translations is Map<String, dynamic>) {
                  try {
                    subcat['translations'] =
                        Map<String, String>.from(translations);
                  } catch (e) {
                    if (kDebugMode) {
                      print(
                          '⚠️ Impossible de convertir les traductions de sous-catégorie: $e');
                    }
                    subcat['translations'] = null;
                  }
                }
              }
            }
          }
        }
      }

      // Nettoyer les données utilisateur
      if (cleanedData.containsKey('user') && cleanedData['user'] != null) {
        final userData = cleanedData['user'] as Map<String, dynamic>;
        // Gérer le cas où location est un objet au lieu d'une string
        if (userData.containsKey('location') && userData['location'] is Map) {
          final locationData = userData['location'] as Map<String, dynamic>;
          userData['location'] = locationData['name'] ?? '';
        }
      }

      // S'assurer que les champs requis existent avec des valeurs par défaut
      cleanedData['id'] = cleanedData['id'] ?? 0;
      cleanedData['name'] = cleanedData['name'] ?? '';
      cleanedData['price'] = cleanedData['price'] ?? '0';
      cleanedData['active'] = cleanedData['active'] ?? true;
      cleanedData['status'] = cleanedData['status'] ?? 'available';
      cleanedData['images'] = cleanedData['images'] ?? [];
      cleanedData['packages'] = cleanedData['packages'] ?? [];
      cleanedData['is_certified_eco'] =
          cleanedData['is_certified_eco'] ?? false;
      cleanedData['is_certified_vip'] =
          cleanedData['is_certified_vip'] ?? false;
      cleanedData['is_certified_classic'] =
          cleanedData['is_certified_classic'] ?? false;
      cleanedData['is_premium'] = cleanedData['is_premium'] ?? false;
      cleanedData['price_type'] = cleanedData['price_type'] ?? 'fixed';

      // Gérer les dates
      cleanedData['date_id'] =
          cleanedData['date_id'] ?? DateTime.now().toIso8601String();
      cleanedData['created_at'] =
          cleanedData['created_at'] ?? DateTime.now().toIso8601String();
      cleanedData['updated_at'] =
          cleanedData['updated_at'] ?? DateTime.now().toIso8601String();

      if (kDebugMode) {
        print('✅ Données produit nettoyées avec succès pour l\'édition');
      }

      return cleanedData;
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur lors du nettoyage des données: $e');
      }
      return rawData; // Retourner les données brutes en cas d'erreur
    }
  }

  void _showDeleteConfirmation(BuildContext context) {
    Get.back(); // Fermer la bottom sheet d'options

    final count = selectedGalleryItems.length;
    final message = count == 1
        ? 'profile_management.delete_single_product'.tr()
        : 'profile_management.delete_multiple_products'
            .tr(namedArgs: {'count': count.toString()});

    Get.dialog(
      AlertDialog(
        backgroundColor: Colors.grey[900],
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        title: Text(
          'Confirmation de suppression',
          style: TextStyle(color: Colors.white),
        ),
        content: Text(
          message,
          style: TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: Text(
              'profile_management.cancel'.tr(),
              style: TextStyle(color: Colors.grey[400]),
            ),
          ),
          TextButton(
            onPressed: () {
              // Logique de suppression
              Get.back();
              _handleDeleteProducts();
            },
            child: Text(
              'Supprimer',
              style: TextStyle(color: Colors.red[400]),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _handleEditProduct() async {
    try {
      print('🔧 ProfileController._handleEditProduct() - Début');

      if (selectedProductIds.isEmpty) {
        Get.snackbar(
          'common.error_title'.tr(),
          'Aucun produit sélectionné',
          backgroundColor: Colors.red[700],
          colorText: Colors.white,
        );
        return;
      }

      final productId = selectedProductIds.first;
      print('🔧 ID du produit à éditer: $productId');

      // Montrer le dialogue de chargement
      Get.dialog(
        Center(
          child: Container(
            padding: EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.grey[900],
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(
                  valueColor: AlwaysStoppedAnimation<Color>(ngoma.primaryColor),
                ),
              ],
            ),
          ),
        ),
        barrierDismissible: false,
      );

      // Récupérer les détails du produit
      final response = await _productProvider.getProductById(productId);

      // Fermer le dialogue
      Get.back();

      if (response.statusCode == 200 && response.body != null) {
        print('📦 Response body: ${json.encode(response.body)}');

        // Vérifier et corriger les données manquantes
        final responseData = response.body as Map<String, dynamic>;

        // Si la location est null, utiliser la location par défaut de l'utilisateur
        if (responseData['location'] == null) {
          print(
              '⚠️ Produit sans location, utilisation de la location par défaut');

          // Récupérer la location par défaut depuis les settings de l'utilisateur
          if (responseData['user'] != null &&
              responseData['user']['settings'] != null &&
              responseData['user']['settings'].isNotEmpty) {
            final settings = responseData['user']['settings'][0];
            final defaultLocation = settings['default_location'];

            if (defaultLocation != null) {
              responseData['location'] = defaultLocation;
              print(
                  '✅ Location par défaut appliquée: ${defaultLocation['name']}');
            } else {
              // Si pas de location par défaut, créer une location temporaire
              responseData['location'] = {
                'id': 0,
                'name': 'Non définie',
                'latitude': 0.0,
                'longitude': 0.0,
                'user': responseData['user']['id'],
                'default': false,
                'active': true,
              };
              print('⚠️ Location temporaire créée');
            }
          }
        }

        try {
          // Nettoyer les données comme dans post_controller.dart
          final cleanedData = _cleanProductDataForEdit(responseData);

          // Convertir en Product
          final product = Product.fromJson(cleanedData);
          print('✅ Product créé avec succès');

          // Réinitialiser la sélection
          cancelSelectionMode();

          // Naviguer vers la page de modification
          print('🚀 Navigation vers EDIT_PRODUCT avec ID: $productId');
          final result = await Get.toNamed(
            Routes.EDIT_PRODUCT,
            arguments: product,
          );

          if (result == "success") {
            refreshProfile();
          }
        } catch (e, stackTrace) {
          print('❌ Erreur lors de Product.fromJson: $e');
          print('📍 Stack trace: $stackTrace');

          Get.snackbar(
            'Erreur',
            'Impossible de charger les détails du produit',
            backgroundColor: Colors.red[700],
            colorText: Colors.white,
          );
        }
      } else {
        print('❌ Erreur API: ${response.statusCode}');
        Get.snackbar(
          'Erreur',
          'Impossible de récupérer le produit',
          backgroundColor: Colors.red[700],
          colorText: Colors.white,
        );
      }
    } catch (e, stackTrace) {
      print('❌ Exception dans _handleEditProduct: $e');
      print('📍 Stack trace: $stackTrace');

      // Fermer le dialogue si encore ouvert
      if (Get.isDialogOpen ?? false) {
        Get.back();
      }

      Get.snackbar(
        'Erreur',
        'Une erreur est survenue: ${e.toString()}',
        backgroundColor: Colors.red[700],
        colorText: Colors.white,
      );
    }
  }

// Méthode pour afficher la bottom sheet de sélection de package
  void _showPackageSelectionSheet(BuildContext context) {
    // Obtenir le subscriptionId du package actuellement sélectionné
    int? currentSubscriptionId;

    if (selectedPackageIndex.value > 0) {
      // Un package spécifique est sélectionné
      currentSubscriptionId =
          packages[selectedPackageIndex.value - 1].subscriptionId;
    } else if (selectedGalleryItems.isNotEmpty) {
      // Si on est dans l'onglet "Tous", utiliser le subscriptionId du premier item sélectionné
      currentSubscriptionId = selectedGalleryItems.first.subscriptionId;
    }

    // Filtrer pour ne pas inclure le package/souscription actuel
    final availablePackages = packages.where((p) {
      // Exclure la souscription actuelle
      return p.subscriptionId != currentSubscriptionId;
    }).toList();

    if (availablePackages.isEmpty) {
      Get.snackbar(
        'profile_management.modify_info'.tr(),
        'profile_management.no_other_package'.tr(),
        backgroundColor: Colors.grey[800],
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM,
      );
      return;
    }

    Get.bottomSheet(
      PackageSelectionBottomSheet(
        packages: availablePackages,
        selectedCount: selectedGalleryItems.length,
        onPackageSelected: (package) {
          // Fermer la bottom sheet
          Get.back();

          // Confirmer le déplacement
          _confirmMove(package);
        },
      ),
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
    );
  }

// Méthode pour confirmer le déplacement
  void _confirmMove(UserPackage destinationPackage) {
    final count = selectedGalleryItems.length;
    final message = count == 1
        ? 'profile_management.move_single_product'
            .tr(namedArgs: {'packageName': destinationPackage.name})
        : 'profile_management.move_multiple_products'.tr(namedArgs: {
            'count': count.toString(),
            'packageName': destinationPackage.name
          });

    Get.dialog(
      AlertDialog(
        backgroundColor: Colors.grey[900],
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        title: Text(
          'profile_management.confirmation'.tr(),
          style: TextStyle(color: Colors.white),
        ),
        content: Text(
          message,
          style: TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: Text(
              'profile_management.cancel'.tr(),
              style: TextStyle(color: Colors.grey[400]),
            ),
          ),
          TextButton(
            onPressed: () {
              // Fermer la boîte de dialogue
              Get.back();

              // Déplacer les produits
              _moveProducts(destinationPackage);
            },
            child: Text(
              'profile_management.move'.tr(),
              style: TextStyle(color: ngoma.primaryColor),
            ),
          ),
        ],
      ),
    );
  }

// Méthode pour déplacer les produits
  Future<void> _moveProducts(UserPackage destinationPackage) async {
    // Montrer un indicateur de chargement
    Get.dialog(
      Center(
        child: Container(
          padding: EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.grey[900],
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(ngoma.primaryColor),
              ),
              SizedBox(height: 5),
              // Text(
              //   'Déplacement en cours...',
              //   style: TextStyle(color: Colors.white),
              // ),
            ],
          ),
        ),
      ),
      barrierDismissible: false,
    );

    try {
      // Récupérer directement la souscription source depuis le produit
      int sourceSubscriptionId = 0;

      // Utiliser la subscription du premier produit sélectionné
      if (selectedGalleryItems.isNotEmpty) {
        final firstItem = selectedGalleryItems.first;
        if (firstItem.subscriptionId != null) {
          sourceSubscriptionId = firstItem.subscriptionId!;
        }
      }

      // Si on n'a pas pu obtenir l'ID depuis l'item, utiliser l'index de paquet sélectionné
      if (sourceSubscriptionId == 0 && selectedPackageIndex.value > 0) {
        sourceSubscriptionId =
            packages[selectedPackageIndex.value - 1].subscriptionId;
      }

      if (sourceSubscriptionId == 0) {
        // Si on est toujours à 0, c'est qu'on n'a pas pu déterminer la source
        Get.back(); // Fermer le dialogue de chargement
        Get.snackbar(
          'Erreur',
          'profile_management.unable_determine_subscription'.tr(),
          backgroundColor: Colors.red[700],
          colorText: Colors.white,
          snackPosition: SnackPosition.BOTTOM,
        );
        return;
      }

      // Vérifier que source et destination sont différentes
      if (sourceSubscriptionId == destinationPackage.subscriptionId) {
        Get.back(); // Fermer le dialogue de chargement
        Get.snackbar(
          'profile_management.modify_info'.tr(),
          'profile_management.products_already_in_package'.tr(),
          backgroundColor: Colors.blue[700],
          colorText: Colors.white,
          snackPosition: SnackPosition.BOTTOM,
        );
        return;
      }

      // Appel au service pour déplacer les produits
      final response = await _subscriptionService.moveProducts(
        sourceSubscriptionId: sourceSubscriptionId,
        destinationSubscriptionId: destinationPackage.subscriptionId,
        productIds: selectedProductIds,
      );

      // Fermer le dialogue de chargement
      Get.back();

      if (response.statusCode == 200) {
        Get.snackbar(
          'profile_management.move_success_title'.tr(),
          'profile_management.move_success'.tr(),
          backgroundColor: Colors.green[700],
          colorText: Colors.white,
          snackPosition: SnackPosition.BOTTOM,
        );

        // Rafraîchir la galerie
        refreshProfile();
      } else {
        final errorMsg = response.body != null && response.body['error'] != null
            ? response.body['error']
            : 'Une erreur est survenue';

        Get.snackbar(
          'Erreur',
          errorMsg,
          backgroundColor: Colors.red[700],
          colorText: Colors.white,
          snackPosition: SnackPosition.BOTTOM,
        );
      }
    } catch (e) {
      // Fermer le dialogue de chargement
      Get.back();

      Get.snackbar(
        'common.error_title'.tr(),
        'Une erreur est survenue: ${e.toString()}',
        backgroundColor: Colors.red[700],
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM,
      );
    } finally {
      // Réinitialiser la sélection
      cancelSelectionMode();
    }
  }

  Future<void> loadUserLocation() async {
    try {
      // Vérifier si le profil contient déjà une localisation
      final currentUser = _tempStorage.getCurrentUser();
      if (currentUser?.location != null && currentUser!.location!.isNotEmpty) {
        location.value = currentUser.location!;
        return;
      }

      // Get the LocationService
      final locationService = Get.find<LocationService>();

      // Fetch user locations
      final locations = await locationService.getUserLocations();

      if (locations != null && locations.isNotEmpty) {
        userLocations.value = locations;

        // Find default location or use the first one
        final defaultLocation = locations.firstWhere(
          (loc) => loc.isDefault,
          orElse: () => locations.first,
        );

        // Update the location
        location.value = defaultLocation.name;
      } else {
        location.value = 'Emplacement inconnu';
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur lors du chargement de la localisation: $e');
      }
      location.value = 'Emplacement non disponible';
    }
  }

  String getUserGender() {
    final currentUser = _tempStorage.getCurrentUser();
    return currentUser?.gender.toLowerCase() ?? 'male';
  }

  Future<void> loadUserProfile() async {
    try {
      isLoading.value = true;
      hasError.value = false;
      errorMessage.value = '';

      if (kDebugMode) {
        print('👤 Début du chargement du profil utilisateur');
      }

      final response = await _profileService.getUserProfile().timeout(
            const Duration(seconds: 30),
            onTimeout: () => throw NgomaException(
              message: 'profile_management.profile_loading_timeout'.tr(),
              code: ErrorCodes.timeout,
            ),
          );

      if (response != null) {
        _updateProfileData(response);

        if (kDebugMode) {
          print('✅ Profil chargé avec succès');
        }
      }
    } on SocketException {
      hasError.value = true;
      errorMessage.value = 'profile_management.connection_problem_retry'.tr();

      ErrorSnackbar.show(
        error: NgomaException(
          message: 'profile_management.connection_problem_retry'.tr(),
          code: ErrorCodes.networkError,
        ),
        title: 'Erreur de connexion',
        onRetry: () => loadUserProfile(),
      );
    } on TimeoutException {
      hasError.value = true;
      errorMessage.value = 'profile_management.loading_taking_long'.tr();

      ErrorSnackbar.show(
        error: NgomaException(
          message: 'profile_management.profile_loading_timeout'.tr(),
          code: ErrorCodes.timeout,
        ),
        title: 'profile_management.timeout_exceeded'.tr(),
        onRetry: () => loadUserProfile(),
      );
    } on NgomaException catch (e) {
      hasError.value = true;
      errorMessage.value = e.message;

      if (kDebugMode) {
        print('❌ Erreur profil (NgomaException): ${e.message}');
      }

      ErrorSnackbar.show(
        error: e,
        title: 'Erreur de chargement',
        onRetry: () => loadUserProfile(),
      );
    } catch (e) {
      hasError.value = true;
      errorMessage.value = 'Une erreur inattendue s\'est produite.';

      if (kDebugMode) {
        print('❌ Erreur chargement profil inattendue: $e');
      }

      ErrorSnackbar.show(
        error: NgomaException(
          message:
              'Une erreur inattendue s\'est produite lors du chargement du profil.',
          code: ErrorCodes.unknownError,
          technicalMessage: e.toString(),
        ),
        title: 'Erreur de profil',
        onRetry: () => loadUserProfile(),
      );
    } finally {
      isLoading.value = false;
    }
  }

// Dans profile_controller.dart

// Modifier la méthode _updateProfileData pour filtrer les packages
  void _updateProfileData(ProfileResponse profile) {
    print('📦 Mise à jour du profil');

    // Mettre à jour les données de base du profil
    username.value = profile.username;
    memberSince.value = profile.memberSince;
    postsCount.value = profile.postCount;
    bio.value = profile.bio;
    profileImage.value = profile.profileImage;

    // Enregistrer les souscriptions si présentes
    if (profile.subscriptions.isNotEmpty) {
      subscriptions.value = profile.subscriptions;
      print('📦 ${subscriptions.length} souscriptions trouvées');
    }

    // MODIFICATION: Créer des packages à partir des souscriptions pour avoir les labels personnalisés
    List<UserPackage> allPackages = [];

    // Ajouter les packages d'essai gratuit depuis profile.packages
    allPackages
        .addAll(profile.packages.where((pkg) => pkg.name == "Espace FREE"));

    // Créer des packages à partir des souscriptions actives (qui ont les labels personnalisés)
    for (var subscription in profile.subscriptions) {
      if (subscription.subscriptionInfo.package != null &&
          subscription.subscriptionInfo.isActive &&
          subscription.subscriptionInfo.package!.storage > 0) {
        allPackages.add(UserPackage.fromSubscription(
            subscription.subscriptionInfo,
            subscription.subscriptionInfo.package!));
      }
    }

    // Filtrer pour n'afficher que les packages de stockage et les essais gratuits
    packages.value = allPackages.where((pkg) {
      // Toujours inclure les packages d'essai gratuit
      if (pkg.name == "Espace FREE") return true;

      // Vérifier si c'est un package de stockage en examinant le nom ou les propriétés
      bool isStoragePackage = pkg.name.toLowerCase().contains("storage");
      bool hasStorageCapacity = pkg.storage > 0;

      return isStoragePackage || hasStorageCapacity;
    }).toList();

    print('📦 ${packages.length} packages filtrés pour l\'affichage');

    // Nous gardons les certifications dans le profil pour pouvoir les afficher différemment
    hasCertification.value = profile.packages.any((pkg) =>
        pkg.name.toLowerCase().contains("certification") ||
        pkg.name.toLowerCase().contains("certif"));

    certificationType.value = _determineCertificationType(profile.packages);

    // Si localisation est fournie dans le profil
    if (profile.location != null) {
      location.value = profile.location!['name'] ?? 'Emplacement inconnu';
    }

    // Mise à jour des tabs et de la galerie
    _initTabController();
    _updateGallery(profile);
  }

// Ajouter cette méthode pour déterminer le type de certification
  String _determineCertificationType(List<UserPackage> packages) {
    for (var pkg in packages) {
      String name = pkg.name.toLowerCase();
      if (name.contains("classic")) return 'classic';
      if (name.contains("eco")) return 'eco';
      if (name.contains("vip")) return 'vip';
    }
    return 'classic'; // Par défaut
  }

  void _initTabController() {
    if (!isUserLoggedIn) return;

    // +1 pour l'onglet "Tous"
    final newLength = packages.length + 1;
    print('📦 Création de $newLength onglets');

    // Nettoyer l'ancien controller si existant
    if (tabController != null) {
      try {
        tabController?.dispose();
      } catch (e) {
        print('Erreur lors de la disposition du TabController: $e');
      }
    }

    // Créer le nouveau TabController
    tabController = TabController(
      length: newLength,
      vsync: this,
      initialIndex: selectedPackageIndex.value,
    );

    // Écouter les changements de tab
    tabController?.addListener(_handleTabSelection);
  }

  void _handleTabSelection() {
    if (tabController != null && !tabController!.indexIsChanging) {
      setSelectedPackage(tabController!.index);
    }
  }

  void _updateGallery(ProfileResponse profile) {
    allGalleryItems.clear();

    // Ajouter tous les éléments de galerie
    allGalleryItems.addAll(profile.gallery);

    if (kDebugMode) {
      print('🖼️ Galerie chargée: ${allGalleryItems.length} items');
    }

    // Filtrer la galerie selon l'onglet sélectionné
    filterGallery();
  }

  // void filterGallery() {
  //   if (selectedPackageIndex.value == 0) {
  //     // Onglet "Tous" - afficher tous les items
  //     filteredGalleryItems.value = allGalleryItems;
  //     if (kDebugMode) {
  //       print('🔍 Affichage de tous les items: ${filteredGalleryItems.length}');
  //     }
  //     return;
  //   }

  //   // Récupérer le package sélectionné
  //   final selectedPackage = packages[selectedPackageIndex.value - 1];
  //   final selectedSubscriptionId = selectedPackage.subscriptionId;

  //   if (kDebugMode) {
  //     print(
  //         '🔍 Filtrage par package: ${selectedPackage.name}, ID: ${selectedPackage.packageId}, SubscriptionID: $selectedSubscriptionId');
  //   }

  //   // Filtrer selon le package ou la souscription sélectionnée
  //   filteredGalleryItems.value = allGalleryItems.where((item) {
  //     // D'abord vérifier par ID de souscription si disponible
  //     if (item.subscriptionId != null && selectedSubscriptionId > 0) {
  //       return item.subscriptionId == selectedSubscriptionId;
  //     }
  //     // Sinon, utiliser l'ancienne méthode de filtrage par package
  //     return item.hasPackage(selectedPackage.packageId);
  //   }).toList();

  //   if (kDebugMode) {
  //     print(
  //         '🔍 Items filtrés pour ${selectedPackage.name}: ${filteredGalleryItems.length}');
  //   }
  // }

// Dans profile_controller.dart

  void filterGallery() {
    if (selectedPackageIndex.value == 0) {
      // Onglet "Tous" - afficher tous les items
      filteredGalleryItems.value = allGalleryItems;
      if (kDebugMode) {
        print('🔍 Affichage de tous les items: ${filteredGalleryItems.length}');
      }
      return;
    }

    // Récupérer le package sélectionné
    final selectedPackage = packages[selectedPackageIndex.value - 1];
    final selectedSubscriptionId = selectedPackage.subscriptionId;

    if (kDebugMode) {
      print(
          '🔍 Filtrage par package: ${selectedPackage.name}, ID: ${selectedPackage.packageId}, SubscriptionID: $selectedSubscriptionId');
    }

    // Filtrer selon le package ou la souscription sélectionnée
    filteredGalleryItems.value = allGalleryItems.where((item) {
      // D'abord vérifier par ID de souscription si disponible
      if (item.subscriptionId != null && selectedSubscriptionId > 0) {
        return item.subscriptionId == selectedSubscriptionId;
      }
      // Sinon, utiliser l'ancienne méthode de filtrage par package
      return item.hasPackage(selectedPackage.packageId);
    }).toList();

    if (kDebugMode) {
      print(
          '🔍 Items filtrés pour ${selectedPackage.name}: ${filteredGalleryItems.length}');
    }
  }

  void setSelectedPackage(int index) {
    if (kDebugMode) {
      print('📦 Sélection du package index: $index');
    }
    if (index != selectedPackageIndex.value) {
      selectedPackageIndex.value = index;
      tabController?.animateTo(index);
      filterGallery();
      // Save state when tab changes
      _saveCurrentState();
    }
  }

  void openGalleryView(List<GalleryItem> galleryItems, int initialIndex) {
    Get.to(
      () => PostGalleryView(
        posts: galleryItems,
        initialPostIndex: initialIndex,
      ),
      transition: Transition.fadeIn,
      duration: const Duration(milliseconds: 300),
    );
  }

  void refreshProfile() async {
    await loadUserProfile();
  }

  void _restoreStateIfNeeded() {
    try {
      if (_lifecycleService.hasRecentlySwitchedApps) {
        // Restore scroll position
        final savedScrollOffset =
            _lifecycleService.getState<double>('profile_scroll_offset');
        if (savedScrollOffset != null) {
          // We'll need to scroll after the gallery is loaded
          Future.delayed(Duration(milliseconds: 500), () {
            // Find the first ScrollController in the widget tree and apply offset
            // This would be handled in the view layer, but we save the state here
          });
        }

        // Restore selected package index
        final savedPackageIndex =
            _lifecycleService.getState<int>('profile_selected_package_index');
        if (savedPackageIndex != null &&
            savedPackageIndex < packages.length + 1) {
          selectedPackageIndex.value = savedPackageIndex;
          if (tabController != null) {
            tabController!.animateTo(savedPackageIndex);
          }
          filterGallery();
        }

        // Restore comment text if any
        final savedCommentText =
            _lifecycleService.getState<String>('profile_comment_text');
        if (savedCommentText != null && savedCommentText.isNotEmpty) {
          // This would be applied to the comment form when it's shown
          print('📝 Restored comment text: $savedCommentText');
        }

        print('✅ Profile state restored successfully');
      }
    } catch (e) {
      print('❌ Error restoring profile state: $e');
    }
  }

  void _saveCurrentState() {
    try {
      // Save selected package index
      _lifecycleService.saveState(
          'profile_selected_package_index', selectedPackageIndex.value);

      // Save current timestamp for state expiration
      _lifecycleService.saveState(
          'profile_state_timestamp', DateTime.now().millisecondsSinceEpoch);

      print('💾 Profile state saved');
    } catch (e) {
      print('❌ Error saving profile state: $e');
    }
  }

  // Save scroll position (to be called from the view)
  void saveScrollPosition(double offset) {
    _lifecycleService.saveState('profile_scroll_offset', offset);
  }

  // Save comment text during typing
  void saveCommentText(String text) {
    _lifecycleService.saveState('profile_comment_text', text);
  }

  // Get saved comment text
  String? getSavedCommentText() {
    return _lifecycleService.getState<String>('profile_comment_text');
  }

  // Clear comment text when comment is submitted
  void clearSavedCommentText() {
    _lifecycleService.saveState('profile_comment_text', null);
  }

  @override
  void onClose() {
    _saveCurrentState();
    try {
      if (tabController != null && !Get.isRegistered<ProfileController>()) {
        tabController!.dispose();
      }
    } catch (e) {
      print('Erreur lors de la fermeture du ProfileController: $e');
    }
    super.onClose();
  }

  // Reste du code pour les commentaires...
  // [le code existant pour les méthodes de commentaires est maintenu tel quel]

  Future<List<cm.Comment>> loadComments(int userId) async {
    commentsLoading.value = true;
    try {
      print('🔄 Loading comments for user $userId');

      // Reset pagination to start from page 1
      await _commentProvider.refreshComments(userId, type: 'received');

      // This is important: we need to create a new list to ensure GetX reactivity
      final receivedComments =
          List<cm.Comment>.from(_commentProvider.receivedComments);
      userComments.value = receivedComments;

      print('✅ Loaded ${userComments.length} comments');
      return userComments;
    } catch (e) {
      print('❌ Error loading comments: $e');
      return [];
    } finally {
      commentsLoading.value = false;
    }
  }

  Widget likeComment(String id) {
    return Icon(Icons.thumb_up);
  }

  Color getCertificationColor(String certificationType) {
    switch (certificationType) {
      case 'eco':
        return Colors.blue;
      case 'vip':
        return Colors.amber;
      case 'classic':
      default:
        return Colors.green;
    }
  }

  void showAddCommentBottomSheet(User receiver) {
    // Vérifier que l'utilisateur ne se commente pas lui-même
    final currentUserId = _tempStorage.getUserId();
    if (currentUserId != null && currentUserId.toString() == receiver.id) {
      _showSelfCommentError();
      return;
    }

    Get.bottomSheet(
      ImprovedAddCommentBottomSheet(
        receiver: receiver,
        onCommentAdded: () {
          // Rafraîchir les commentaires après ajout
          if (receiver.id != null) {
            loadComments(int.parse(receiver.id!));
          }
        },
      ),
      isScrollControlled: true,
      ignoreSafeArea: false,
      enableDrag: true,
    );
  }

  void _showSelfCommentError() {
    Get.dialog(
      AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        backgroundColor: Colors.grey[900],
        title: Text(
          'profile_management.action_not_authorized'.tr(),
          style: TextStyle(color: Colors.white, fontSize: 18),
        ),
        content: Text(
          'profile_management.cannot_comment_yourself'.tr(),
          style: TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: Text(
              'Compris',
              style: TextStyle(color: Colors.amber),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> addComment(int receiverId, String content, int rating) async {
    try {
      // Vérifier que l'utilisateur ne se commente pas lui-même
      final currentUserId = _tempStorage.getUserId();
      if (currentUserId != null && currentUserId == receiverId) {
        _showSelfCommentError();
        return;
      }

      if (kDebugMode) {
        print('📤 Envoi d\'un commentaire à l\'utilisateur $receiverId');
        print('📤 Contenu: $content');
        print('📤 Note: $rating');
      }

      // Envoyer le commentaire
      final comment = await _commentService.submitComment(
        receiverId: receiverId,
        content: content,
        rating: rating,
      );

      if (kDebugMode) {
        print('✅ Commentaire envoyé avec succès: ${comment.id}');
      }

      // Ajouter le commentaire à la liste locale pour mise à jour immédiate de l'UI
      userComments.add(comment);

      // Rafraîchir les commentaires
      await loadComments(receiverId);

      // Clear saved comment text after successful submission
      clearSavedCommentText();

      // Afficher un message de confirmation
      Get.snackbar(
        'profile_management.comment_posted'.tr(),
        'profile_management.comment_posted_success'.tr(),
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.green[700],
        colorText: Colors.white,
        margin: const EdgeInsets.all(16),
        borderRadius: 12,
        duration: const Duration(seconds: 3),
        icon: const Icon(Icons.check_circle, color: Colors.white),
      );
    } catch (e) {
      // Gérer les erreurs
      if (kDebugMode) {
        print('❌ Erreur lors de l\'envoi du commentaire: $e');
      }

      Get.snackbar(
        'Erreur',
        'Impossible de publier votre commentaire: ${e.toString().replaceAll('Exception: ', '')}',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red[700],
        colorText: Colors.white,
        margin: const EdgeInsets.all(16),
        borderRadius: 12,
        duration: const Duration(seconds: 3),
        icon: const Icon(Icons.error, color: Colors.white),
      );
    }
  }

  // Méthode pour booster un produit
  void _handleBoostProduct() {
    try {
      if (selectedProductIds.isEmpty) {
        Get.snackbar(
          'common.error_title'.tr(),
          'Aucun produit sélectionné',
          backgroundColor: Colors.red[700],
          colorText: Colors.white,
        );
        return;
      }

      final selectedProductId = selectedProductIds.first;

      // Réinitialiser la sélection
      cancelSelectionMode();

      // Rediriger vers pricelist avec la section premium et le productId
      Get.toNamed(Routes.PRICELIST, arguments: {
        'section': 'premium',
        'productId': selectedProductId,
        'fromBoost': true
      });
    } catch (e) {
      Get.snackbar(
        'Erreur',
        'Impossible de booster le produit: ${e.toString()}',
        backgroundColor: Colors.red[700],
        colorText: Colors.white,
      );
    }
  }
}
