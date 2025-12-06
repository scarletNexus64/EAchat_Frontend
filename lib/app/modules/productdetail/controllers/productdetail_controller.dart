import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:eachat/app/data/models/ngoma_product.dart';
import 'package:eachat/app/data/provider/product_provider.dart';
import 'package:eachat/app/data/provider/wishlist_provider.dart';
import 'package:eachat/app/data/storage/temp_storage_service.dart';
import 'package:eachat/app/data/services/app_lifecycle_service.dart';
import 'package:eachat/app/routes/app_pages.dart';
import 'package:eachat/app/utils/theme/ngoma_theme.dart';
import 'package:url_launcher/url_launcher.dart';

class ProductdetailController extends GetxController {
  late final AppLifecycleService _lifecycleService;
  final isLoading = true.obs;
  late PageController pageController;
  final currentImageIndex = 0.obs;
  final relatedProducts = <Product>[].obs;
  final ProductProvider _productProvider = Get.find();
  final Rx<Product?> product = Rx<Product?>(null);

  final WishlistProvider _wishlistProvider = Get.find();
  final isInWishlist = false.obs;
  final isLoadingSimilarProducts = true.obs;

  // Nouvelles variables pour la pagination
  final hasMoreRelatedProducts = true.obs;
  final currentPage = 1.obs;
  final itemsPerPage = 4;
  List<Product> allRelatedProducts = [];

  // Variables pour l'état de l'interface
  late ScrollController scrollController;
  late TextEditingController commentController;
  final scrollPosition = 0.0.obs;

  @override
  void onInit() {
    super.onInit();

    // Initialiser AppLifecycleService
    _lifecycleService = Get.find<AppLifecycleService>();

    // Initialiser les controllers
    pageController = PageController();
    scrollController = ScrollController();
    commentController = TextEditingController();

    // Ajouter listeners pour la sauvegarde automatique
    ever(currentImageIndex, (_) => _saveCurrentState());
    scrollController.addListener(() {
      scrollPosition.value = scrollController.offset;
      _saveCurrentState();
    });
    commentController.addListener(_saveCurrentState);

    loadProduct();
  }

  Future<void> loadProduct() async {
    try {
      isLoading.value = true;
      product.value = Get.arguments as Product;

      if (product.value != null) {
        // Log the category structure for debugging
        if (kDebugMode) {
          print('🔍 PRODUIT OUVERT: ${product.value!.name}');
          print(
              '📊 Catégorie: ${product.value!.category.name} (ID: ${product.value!.category.id})');
        }

        // First check if product is in wishlist
        await checkIfInWishlist();

        // Then load similar products using our new method
        await loadSimilarProducts();

        // Restaurer l'état si nécessaire
        _restoreStateIfNeeded();
      }
    } catch (e, stackTrace) {
      if (kDebugMode) {
        print('❌ Erreur loadProduct: $e');
        print('📍 Stack trace: $stackTrace');
      }
      Get.back();
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> loadSimilarProducts() async {
    try {
      if (product.value == null) return;

      isLoadingSimilarProducts.value = true;
      currentPage.value = 1;

      // Récupérer l'ID de la catégorie PRINCIPALE du produit
      final mainCategoryId = product.value!.category.id;

      if (kDebugMode) {
        print(
            '🔍 Chargement des produits de la famille: ${product.value!.category.name} (ID: $mainCategoryId)');
      }

      // Récupérer tous les produits de la catégorie principale
      final response =
          await _productProvider.getProductsByMainCategory(mainCategoryId);

      if (response.statusCode == 200 && response.body != null) {
        final data = response.body as Map<String, dynamic>;

        if (data.containsKey('products')) {
          final productsData = data['products'] as List<dynamic>;

          // Convertir en objets Product
          List<Product> fetchedProducts = productsData
              .map((data) => Product.fromJson(data as Map<String, dynamic>))
              .where(
                  (p) => p.id != product.value!.id) // Exclure le produit actuel
              .toList();

          // Trier par date (plus récent d'abord)
          fetchedProducts.sort((a, b) => b.createdAt.compareTo(a.createdAt));

          // Stocker tous les produits
          allRelatedProducts = fetchedProducts;

          if (kDebugMode) {
            print(
                '✅ Trouvé ${allRelatedProducts.length} produits dans la même famille');
          }

          // Charger la première page
          loadNextPage();
        } else {
          allRelatedProducts = [];
          relatedProducts.clear();
          hasMoreRelatedProducts.value = false;

          if (kDebugMode) {
            print('⚠️ Aucun produit trouvé dans la réponse');
          }
        }
      } else {
        if (kDebugMode) {
          print('⚠️ Échec du chargement des produits: ${response.statusText}');
        }
        allRelatedProducts = [];
        relatedProducts.clear();
        hasMoreRelatedProducts.value = false;
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur dans loadSimilarProducts: $e');
      }
      allRelatedProducts = [];
      relatedProducts.clear();
      hasMoreRelatedProducts.value = false;
    } finally {
      isLoadingSimilarProducts.value = false;
    }
  }

  // Nouvelle méthode pour charger la page suivante
  void loadNextPage() {
    if (allRelatedProducts.isEmpty) {
      hasMoreRelatedProducts.value = false;
      return;
    }

    // Calculer l'indice de début pour la page actuelle
    final startIndex = (currentPage.value - 1) * itemsPerPage;

    // Vérifier s'il reste des produits à charger
    if (startIndex >= allRelatedProducts.length) {
      hasMoreRelatedProducts.value = false;
      return;
    }

    // Calculer l'indice de fin (limité par le nombre total de produits)
    final endIndex = (startIndex + itemsPerPage <= allRelatedProducts.length)
        ? startIndex + itemsPerPage
        : allRelatedProducts.length;

    // Extraire les produits pour cette page
    final pageItems = allRelatedProducts.sublist(startIndex, endIndex);

    // Si c'est la première page, remplacer la liste
    if (currentPage.value == 1) {
      relatedProducts.value = pageItems;
    } else {
      // Sinon, ajouter à la liste existante
      relatedProducts.addAll(pageItems);
    }

    // Mettre à jour la page courante
    currentPage.value++;

    // Vérifier s'il reste des produits pour les pages suivantes
    hasMoreRelatedProducts.value = endIndex < allRelatedProducts.length;

    if (kDebugMode) {
      print(
          '📄 Page ${currentPage.value - 1} chargée: ${pageItems.length} produits (${relatedProducts.length}/${allRelatedProducts.length} au total)');
    }
  }

  @override
  void onClose() {
    pageController.dispose();
    scrollController.dispose();
    commentController.dispose();
    super.onClose();
  }

  String formatPrice(double price) {
    final formatter = NumberFormat('#,##0', 'fr_FR');
    return '${formatter.format(price)} FCFA';
  }

  String formatDistance(double distance) {
    return '${distance.toStringAsFixed(1)}km';
  }

  void navigateToProductDetail(Product product) {
    if (Get.isRegistered<ProductdetailController>()) {
      Get.delete<ProductdetailController>();
    }

    Get.offAndToNamed(
      Routes.PRODUCTDETAIL,
      arguments: product,
    );
  }

  Future<void> contactSellerWhatsApp() async {
    if (product.value == null) return;

    try {
      final user = product.value!.user;
      String phoneNumber = user.mobileNumber;

      // Formater le numéro pour WhatsApp
      phoneNumber = phoneNumber
          .replaceAll(RegExp(r'\s+'), '')
          .replaceAll(RegExp(r'[()-]'), '');

      // Assurer que le numéro commence par + ou le code pays
      if (!phoneNumber.startsWith('+')) {
        if (phoneNumber.startsWith('0')) {
          phoneNumber = '+237${phoneNumber.substring(1)}';
        } else if (!phoneNumber.startsWith('237')) {
          phoneNumber = '+237$phoneNumber';
        } else if (phoneNumber.startsWith('237')) {
          phoneNumber = '+$phoneNumber';
        }
      }

      // Récupérer les informations du produit
      final productName = product.value!.name;
      final priceType = product.value!.priceType;

      String message;

      // Récupérer la langue actuelle de l'utilisateur
      final currentLocale = Get.locale?.languageCode ?? 'fr';

      // Messages hardcodés selon la langue (sans deeplink)
      switch (priceType) {
        case 'unspecified':
          if (currentLocale == 'en') {
            message =
                "Hi, I saw the article *$productName* but the price is not specified. Could you tell me more?";
          } else {
            message =
                "Salut, je viens de voir l'article *$productName* mais le prix n'est pas précisé. Pourriez-vous m'en dire plus ?";
          }
          break;
        case 'discover':
          if (currentLocale == 'en') {
            message =
                "Hi, I discovered *$productName* on Ngoma with the mention \"Discover\". I would like to have more information.";
          } else {
            message =
                "Salut, j'ai découvert *$productName* sur Ngoma avec la mention \"Découvrez\". Je souhaiterais avoir plus d'informations.";
          }
          break;
        case 'visit':
          if (currentLocale == 'en') {
            message =
                "Hello, I saw the ad *$productName* with the indication \"Visit\". Could you tell me the price or details?";
          } else {
            message =
                "Bonjour, j'ai vu l'annonce *$productName* avec l'indication \"Visiter\". Pourriez-vous me communiquer le prix ou les détails ?";
          }
          break;
        default:
          // Pour les prix fixes
          final price = formatPrice(product.value!.price);
          if (currentLocale == 'en') {
            message =
                "Hi, is the article *$productName* at the price of *$price* available?";
          } else {
            message =
                "Salut, l'article *$productName* au prix de *$price* est-il disponible ?";
          }
      }

      // URL encodée pour WhatsApp
      final encodedMessage = Uri.encodeComponent(message);
      final whatsappUrl = "https://wa.me/$phoneNumber?text=$encodedMessage";

      if (kDebugMode) {
        print('📱 Ouverture WhatsApp avec numéro: $phoneNumber');
      }

      // Vérifier si l'URL peut être lancée
      if (await canLaunchUrl(Uri.parse(whatsappUrl))) {
        await launchUrl(Uri.parse(whatsappUrl));
      } else {
        // Fallback pour Android
        final alternativeUrl =
            "whatsapp://send?phone=$phoneNumber&text=$encodedMessage";
        if (await canLaunchUrl(Uri.parse(alternativeUrl))) {
          await launchUrl(Uri.parse(alternativeUrl));
        } else {
          Get.snackbar(
            'error'.tr,
            'product_detail.whatsapp_contact_error'.tr,
            backgroundColor: Colors.red,
            colorText: Colors.white,
            snackPosition: SnackPosition.BOTTOM,
            duration: const Duration(seconds: 3),
          );
        }
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur ouverture WhatsApp: $e');
      }
      Get.snackbar(
        'error'.tr,
        'product_detail.unable_to_contact_seller'.tr,
        backgroundColor: Colors.grey[850],
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM,
        margin: const EdgeInsets.all(16),
        duration: const Duration(seconds: 3),
      );
    }
  }

  Future<void> contactSellerCall() async {
    if (product.value == null) return;

    try {
      final user = product.value!.user;
      String phoneNumber = user.mobileNumber;

      // Formater le numéro pour l'appel téléphonique
      phoneNumber = phoneNumber
          .replaceAll(RegExp(r'\s+'), '')
          .replaceAll(RegExp(r'[()-]'), '');

      // Assurer que le numéro commence par + ou le code pays
      if (!phoneNumber.startsWith('+')) {
        if (phoneNumber.startsWith('0')) {
          phoneNumber = '+237${phoneNumber.substring(1)}';
        } else if (!phoneNumber.startsWith('237')) {
          phoneNumber = '+237$phoneNumber';
        } else if (phoneNumber.startsWith('237')) {
          phoneNumber = '+$phoneNumber';
        }
      }

      // URL pour l'appel téléphonique
      final telUrl = "tel:$phoneNumber";

      if (kDebugMode) {
        print('📞 Lancement appel avec numéro: $phoneNumber');
      }

      // Vérifier si l'URL peut être lancée
      if (await canLaunchUrl(Uri.parse(telUrl))) {
        await launchUrl(Uri.parse(telUrl));
      } else {
        Get.snackbar(
          'error'.tr,
          'product_detail.call_contact_error'.tr,
          backgroundColor: Colors.red,
          colorText: Colors.white,
          snackPosition: SnackPosition.BOTTOM,
          duration: const Duration(seconds: 3),
        );
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur lancement appel: $e');
      }
      Get.snackbar(
        'error'.tr,
        'product_detail.unable_to_call_seller'.tr,
        backgroundColor: Colors.grey[850],
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM,
        margin: const EdgeInsets.all(16),
        duration: const Duration(seconds: 3),
      );
    }
  }

  Future<void> checkIfInWishlist() async {
    try {
      final isInWishlist =
          await _wishlistProvider.isProductInWishlist(product.value!.id);
      this.isInWishlist.value = isInWishlist;
      if (kDebugMode) {
        print('Wishlist status: ${this.isInWishlist.value}');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur checkIfInWishlist: $e');
      }
    }
  }

  Future<void> contactSeller() async {
    if (product.value == null) return;

    try {
      final tempStorage = Get.find<TempStorageService>();

      // Vérifier si l'utilisateur est connecté
      if (!tempStorage.isUserLoggedIn()) {
        Get.snackbar(
          'connection_required'.tr,
          'login_required_to_contact_seller'.tr,
          backgroundColor: Colors.grey[850],
          colorText: Colors.white,
          snackPosition: SnackPosition.BOTTOM,
          margin: const EdgeInsets.all(16),
          duration: const Duration(seconds: 3),
          mainButton: TextButton(
            onPressed: () => Get.toNamed(Routes.LOGIN),
            child: Text(
              'sign_in'.tr,
              style: TextStyle(color: ngoma.primaryColor),
            ),
          ),
        );
        return;
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur contacter vendeur: $e');
      }
      Get.snackbar(
        'error'.tr,
        'product_detail.unable_to_contact_seller'.tr,
        backgroundColor: Colors.grey[850],
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM,
        margin: const EdgeInsets.all(16),
        duration: const Duration(seconds: 3),
      );
    }
  }

  void toggleWishlist() async {
    if (isInWishlist.value) {
      // Suppression instantanée de la wishlist dans l'UI
      isInWishlist.value = false;
      update();

      final response =
          await _wishlistProvider.removeFromWishlist(product.value!.id);
      if (response.statusCode != 200) {
        // En cas d'erreur, rétablir l'ancien état
        isInWishlist.value = true;
        update();
      }
    } else {
      // Ajout instantané dans l'UI
      isInWishlist.value = true;
      update();

      final response = await _wishlistProvider.addToWishlist(product.value!.id);
      if (response.statusCode == 200) {
        // En cas d'erreur, rétablir l'ancien état
        isInWishlist.value = true;
        update();
      }
    }
  }

  Widget buildCertificationBadge(Product product) {
    if (!product.showCertification) return const SizedBox.shrink();

    String tooltipMessage;
    IconData iconData;

    switch (product.accountType) {
      case AccountType.premium_gold:
        tooltipMessage = "product_detail.vendor_certified_premium".tr;
        iconData = Icons.verified;
        break;
      case AccountType.premium_silver:
        tooltipMessage = "product_detail.vendor_certified_silver".tr;
        iconData = Icons.verified_outlined;
        break;
      case AccountType.basic:
        tooltipMessage = "product_detail.vendor_verified".tr;
        iconData = Icons.check_circle_outline;
        break;
      default:
        return const SizedBox.shrink();
    }

    return Tooltip(
      message: tooltipMessage,
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: const BoxDecoration(
          color: Colors.black26,
          shape: BoxShape.circle,
        ),
        child: Icon(
          iconData,
          color: product.getCertificationColor(),
          size: 25,
        ),
      ),
    );
  }

  /// Restaure l'état si l'utilisateur revient d'un changement d'application récent
  void _restoreStateIfNeeded() {
    try {
      if (_lifecycleService.hasRecentlySwitchedApps && product.value != null) {
        // Restaurer l'index de l'image courante
        final savedImageIndex = _lifecycleService
            .getState<int>('product_detail_image_index_${product.value!.id}');
        if (savedImageIndex != null &&
            savedImageIndex >= 0 &&
            savedImageIndex < product.value!.images.length) {
          currentImageIndex.value = savedImageIndex;
          if (pageController.hasClients) {
            pageController.animateToPage(
              savedImageIndex,
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeInOut,
            );
          }
        }

        // Restaurer la position de scroll
        final savedScrollPosition = _lifecycleService
            .getState<double>('product_detail_scroll_${product.value!.id}');
        if (savedScrollPosition != null &&
            savedScrollPosition > 0 &&
            scrollController.hasClients) {
          Future.delayed(const Duration(milliseconds: 500), () {
            if (scrollController.hasClients) {
              scrollController.animateTo(
                savedScrollPosition,
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeInOut,
              );
            }
          });
        }

        // Restaurer le contenu du commentaire
        final savedComment = _lifecycleService
            .getState<String>('product_detail_comment_${product.value!.id}');
        if (savedComment != null && savedComment.isNotEmpty) {
          commentController.text = savedComment;
        }

        if (kDebugMode) {
          print('✅ État ProductDetail restauré depuis AppLifecycleService');
          print('   - Index image: $savedImageIndex');
          print('   - Position scroll: $savedScrollPosition');
          print('   - Commentaire: "${savedComment ?? ""}"');
        }
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur lors de la restauration de l\'état ProductDetail: $e');
      }
    }
  }

  /// Sauvegarde l'état actuel dans AppLifecycleService
  void _saveCurrentState() {
    try {
      if (product.value == null) return;

      final productId = product.value!.id;

      // Sauvegarder l'index de l'image courante
      _lifecycleService.saveState(
          'product_detail_image_index_$productId', currentImageIndex.value);

      // Sauvegarder la position de scroll
      if (scrollController.hasClients) {
        _lifecycleService.saveState(
            'product_detail_scroll_$productId', scrollController.offset);
      }

      // Sauvegarder le contenu du commentaire
      _lifecycleService.saveState(
          'product_detail_comment_$productId', commentController.text);

      if (kDebugMode) {
        print('💾 État ProductDetail sauvegardé dans AppLifecycleService');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur lors de la sauvegarde de l\'état ProductDetail: $e');
      }
    }
  }
}
