import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:in_app_purchase_storekit/in_app_purchase_storekit.dart';
import 'package:in_app_purchase_storekit/store_kit_wrappers.dart';
import 'package:eachat/app/data/services/apple_iap_api_service.dart';

class AppleIAPService extends GetxService {
  static AppleIAPService get to => Get.find();

  final InAppPurchase _inAppPurchase = InAppPurchase.instance;
  late StreamSubscription<List<PurchaseDetails>> _subscription;
  late final AppleIAPApiService _apiService;

  // Product IDs from App Store Connect
  static const Set<String> _productIds = {
    'STORAGE_S',
    'STORAGE_M',
    'STORAGE_L',
    'CERTIFICATION_CLASSIC',
    'CERTIFICATION_ECO',
    'CERTIFICATION_VIP',
    'PREMIUM',
  };

  // Observable states
  final RxBool isAvailable = false.obs;
  final RxBool purchasePending = false.obs;
  final RxList<ProductDetails> products = <ProductDetails>[].obs;
  final RxList<PurchaseDetails> purchases = <PurchaseDetails>[].obs;
  final RxString errorMessage = ''.obs;

  // Callbacks
  Function(PurchaseDetails)? onPurchaseSuccess;
  Function(String)? onPurchaseError;

  @override
  void onInit() {
    super.onInit();
    _apiService = Get.put(AppleIAPApiService());
    initStoreInfo();

    // Listen to purchase updates
    final purchaseUpdated = _inAppPurchase.purchaseStream;
    _subscription = purchaseUpdated.listen(
      _onPurchaseUpdate,
      onDone: _updateStreamOnDone,
      onError: _updateStreamOnError,
    );
  }

  @override
  void onClose() {
    if (Platform.isIOS) {
      final InAppPurchaseStoreKitPlatformAddition iosPlatformAddition =
          _inAppPurchase
              .getPlatformAddition<InAppPurchaseStoreKitPlatformAddition>();
      iosPlatformAddition.setDelegate(null);
    }
    _subscription.cancel();
    super.onClose();
  }

  Future<void> initStoreInfo() async {
    try {
      if (kDebugMode) {
        print('🚀 Initializing Apple IAP Service...');
        print('🚀 Platform: ${Platform.operatingSystem}');
        print('🚀 iOS Version: ${Platform.operatingSystemVersion}');
      }

      final bool available = await _inAppPurchase.isAvailable();
      if (kDebugMode) {
        print('🚀 Store availability check: $available');
      }

      if (!available) {
        isAvailable.value = false;
        errorMessage.value = 'Store is not available';
        if (kDebugMode) {
          print('❌ Store is not available');
        }
        return;
      }

      isAvailable.value = true;

      if (Platform.isIOS) {
        if (kDebugMode) {
          print('🍎 Setting up iOS StoreKit platform addition...');
        }

        final InAppPurchaseStoreKitPlatformAddition iosPlatformAddition =
            _inAppPurchase
                .getPlatformAddition<InAppPurchaseStoreKitPlatformAddition>();
        await iosPlatformAddition.setDelegate(PaymentQueueDelegate());

        if (kDebugMode) {
          print('🍎 iOS StoreKit delegate set successfully');
        }
      }

      // Load products
      await loadProducts();

      // Restore purchases
      await restorePurchases();

      if (kDebugMode) {
        print('✅ Apple IAP Service initialized successfully');
        print('🍎 Available: ${isAvailable.value}');
        print('🍎 Products loaded: ${products.length}');
      }
    } catch (e) {
      if (kDebugMode) {
        print('Failed to initialize store: $e');
      }

      // Handle specific Apple errors
      if (e.toString().contains('ASDErrorDomain Code=509') ||
          e.toString().contains('No active account')) {
        errorMessage.value =
            'Aucun compte Apple connecté. Veuillez vous connecter dans Réglages > App Store > Compte Sandbox';
      } else {
        errorMessage.value = 'Failed to initialize store: $e';
      }
    }
  }

  Future<void> loadProducts() async {
    try {
      if (kDebugMode) {
        print('🔍 Querying products with IDs: $_productIds');
        print('🔍 Store available: ${isAvailable.value}');
      }

      final ProductDetailsResponse response =
          await _inAppPurchase.queryProductDetails(_productIds);

      if (kDebugMode) {
        print('📊 Raw StoreKit response details:');
        print('📊 Product details count: ${response.productDetails.length}');
        print('📊 Not found IDs count: ${response.notFoundIDs.length}');
        print('📊 Error present: ${response.error != null}');

        // Log each found product in detail
        for (int i = 0; i < response.productDetails.length; i++) {
          final product = response.productDetails[i];
          print('📊 Product $i details:');
          print('   ├─ ID: "${product.id}"');
          print('   ├─ Title: "${product.title}"');
          print('   ├─ Description: "${product.description}"');
          print('   ├─ Price String: "${product.price}"');
          print('   ├─ Raw Price: ${product.rawPrice}');
          print('   ├─ Currency Code: "${product.currencyCode}"');
          print('   └─ Currency Symbol: "${product.currencySymbol}"');
        }
      }

      if (kDebugMode) {
        print(
            '🔍 Query response - Found: ${response.productDetails.length} products');
        print('🔍 Query response - Not found: ${response.notFoundIDs}');
        print('🔍 Query response - Error: ${response.error}');
      }

      if (response.error != null) {
        if (kDebugMode) {
          print('❌ Product query error: ${response.error}');
        }
        errorMessage.value = 'Product query failed: ${response.error}';
        return;
      }

      if (response.notFoundIDs.isNotEmpty) {
        if (kDebugMode) {
          print('⚠️ Products not found: ${response.notFoundIDs}');
        }
      }

      products.value = response.productDetails;

      if (kDebugMode) {
        print('📦 Found products:');
        for (var product in response.productDetails) {
          print('   - ID: ${product.id}');
          print('   - Title: ${product.title}');
          print('   - Description: ${product.description}');
          print('   - Price: ${product.price}');
          print('   - Raw Price: ${product.rawPrice}');
          print('   - Currency Code: ${product.currencyCode}');
          print('   - Currency Symbol: ${product.currencySymbol}');
          print('   ---');
        }
      }

      // Sort products by price
      if (products.isNotEmpty) {
        products.sort((a, b) => a.rawPrice.compareTo(b.rawPrice));
      }

      if (kDebugMode) {
        print('✅ Loaded ${products.length} products successfully');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Failed to load products: $e');
        print('❌ Stack trace: ${StackTrace.current}');
      }
      errorMessage.value = 'Failed to load products: $e';
    }
  }

  Future<void> buyProduct(
    ProductDetails productDetails, {
    required int userId,
    int? packageId,
    int? productObjId,
    String? subscriptionLabel,
  }) async {
    try {
      purchasePending.value = true;

      // Store additional data for backend validation
      _storePurchaseContext(productDetails.id, {
        'user_id': userId,
        'package_id': packageId,
        'product_obj_id': productObjId,
        'subscription_label': subscriptionLabel,
      });

      final PurchaseParam purchaseParam = PurchaseParam(
        productDetails: productDetails,
      );

      // For non-consumable products (all your products)
      await _inAppPurchase.buyNonConsumable(purchaseParam: purchaseParam);
    } catch (e) {
      purchasePending.value = false;
      errorMessage.value = 'Purchase failed: $e';
      onPurchaseError?.call(errorMessage.value);
      if (kDebugMode) {
        print('Purchase error: $e');
      }
    }
  }

  Future<void> restorePurchases() async {
    try {
      await _inAppPurchase.restorePurchases();
      if (kDebugMode) {
        print('Restore purchases initiated');
      }
    } catch (e) {
      if (kDebugMode) {
        print('Failed to restore purchases: $e');
      }
    }
  }

  void _onPurchaseUpdate(List<PurchaseDetails> purchaseDetailsList) {
    for (final PurchaseDetails purchaseDetails in purchaseDetailsList) {
      if (kDebugMode) {
        print('Purchase status: ${purchaseDetails.status}');
      }

      switch (purchaseDetails.status) {
        case PurchaseStatus.pending:
          _handlePendingPurchase(purchaseDetails);
          break;
        case PurchaseStatus.purchased:
        case PurchaseStatus.restored:
          _handleSuccessfulPurchase(purchaseDetails);
          break;
        case PurchaseStatus.error:
          _handlePurchaseError(purchaseDetails);
          break;
        case PurchaseStatus.canceled:
          _handleCanceledPurchase(purchaseDetails);
          break;
      }

      // Complete the purchase
      if (purchaseDetails.pendingCompletePurchase) {
        _inAppPurchase.completePurchase(purchaseDetails);
      }
    }
  }

  void _handlePendingPurchase(PurchaseDetails purchaseDetails) {
    purchasePending.value = true;
    if (kDebugMode) {
      print('Purchase pending: ${purchaseDetails.productID}');
    }
  }

  Future<void> _handleSuccessfulPurchase(
      PurchaseDetails purchaseDetails) async {
    purchasePending.value = false;
    purchases.add(purchaseDetails);

    if (kDebugMode) {
      print('Purchase successful: ${purchaseDetails.productID}');
      print('Transaction ID: ${purchaseDetails.purchaseID}');
      print(
          'Verification data: ${purchaseDetails.verificationData.localVerificationData}');
    }

    // Send to backend for validation
    await _validateWithBackend(purchaseDetails);

    // Call success callback
    onPurchaseSuccess?.call(purchaseDetails);
  }

  void _handlePurchaseError(PurchaseDetails purchaseDetails) {
    purchasePending.value = false;
    final error = purchaseDetails.error;

    // Handle specific StoreKit error codes
    String userFriendlyMessage = '';
    if (error != null) {
      switch (error.code) {
        case 'SKErrorPaymentCancelled':
          userFriendlyMessage = 'Achat annulé';
          break;
        case 'SKErrorCloudServiceNetworkConnectionFailed':
          userFriendlyMessage =
              'Erreur de connexion réseau. Veuillez vérifier votre connexion internet';
          break;
        case 'SKErrorPaymentNotAllowed':
          userFriendlyMessage =
              'Les achats ne sont pas autorisés sur cet appareil';
          break;
        case 'SKErrorStoreProductNotAvailable':
          userFriendlyMessage = 'Ce produit n\'est pas disponible actuellement';
          break;
        case 'SKErrorClientInvalid':
          userFriendlyMessage = 'Client non autorisé à effectuer des achats';
          break;
        case 'SKErrorPaymentInvalid':
          userFriendlyMessage = 'Identifiant de paiement invalide';
          break;
        case 'SKErrorCloudServicePermissionDenied':
          userFriendlyMessage =
              'Permission refusée pour accéder aux services cloud';
          break;
        default:
          userFriendlyMessage = error.message.isNotEmpty
              ? error.message
              : 'Erreur lors de l\'achat. Code: ${error.code}';
      }

      if (kDebugMode) {
        print('Purchase error: ${error.code} - ${error.message}');
        print('User friendly message: $userFriendlyMessage');
      }
    } else {
      userFriendlyMessage = 'Erreur inconnue lors de l\'achat';
    }

    errorMessage.value = userFriendlyMessage;
    onPurchaseError?.call(userFriendlyMessage);
  }

  void _handleCanceledPurchase(PurchaseDetails purchaseDetails) {
    purchasePending.value = false;
    if (kDebugMode) {
      print('Purchase canceled: ${purchaseDetails.productID}');
    }
  }

  Future<void> _validateWithBackend(PurchaseDetails purchaseDetails) async {
    try {
      // Get stored context
      final context = _getPurchaseContext(purchaseDetails.productID);

      // Validate we have required data
      final userId = context['user_id'] as int?;
      if (userId == null || userId == 0) {
        if (kDebugMode) {
          print(
              '⚠️ User ID missing for validation, skipping backend validation');
        }
        return; // Don't block the purchase, just skip validation
      }

      // Determine if it's a premium (product boost) or subscription
      if (purchaseDetails.productID == 'PREMIUM' &&
          context['product_obj_id'] != null) {
        // Premium product boost
        final response = await _apiService.processPremiumPayment(
          receiptData: purchaseDetails.verificationData.localVerificationData,
          transactionId: purchaseDetails.purchaseID ?? '',
          productId: purchaseDetails.productID,
          userId: userId,
          productObjId: context['product_obj_id'] as int,
          packageId: context['package_id'] as int?,
        );

        final result = _apiService.parseAppleIAPResponse(response);
        if (result['success'] == true) {
          if (kDebugMode) {
            print('✅ Premium payment validated successfully');
          }
        } else {
          // Handle specific Apple validation errors
          final appleStatus = result['apple_status'];
          if (appleStatus == 21007 || appleStatus == 21008) {
            if (kDebugMode) {
              print('⚠️ Sandbox/Production environment mismatch - retrying...');
            }
            // The backend should handle the retry automatically
          } else {
            if (kDebugMode) {
              print('⚠️ Backend validation failed: ${result['error']}');
            }
            // Ne pas afficher d'erreur à l'utilisateur - traitement en arrière-plan
            if (kDebugMode) {
              print(
                  '⚠️ Backend validation will retry later. Purchase completed successfully.');
            }
          }
        }
      } else {
        // Subscription payment
        final packageId = context['package_id'] as int?;
        if (packageId == null) {
          if (kDebugMode) {
            print(
                '⚠️ Package ID missing for subscription, skipping backend validation');
          }
          return; // Don't block the purchase
        }

        final response = await _apiService.processSubscriptionPayment(
          receiptData: purchaseDetails.verificationData.localVerificationData,
          transactionId: purchaseDetails.purchaseID ?? '',
          productId: purchaseDetails.productID,
          userId: userId,
          packageId: packageId,
          subscriptionLabel: context['subscription_label'] as String?,
        );

        final result = _apiService.parseAppleIAPResponse(response);
        if (result['success'] == true) {
          if (kDebugMode) {
            print('✅ Subscription payment validated successfully');
            if (result['subscription_created'] != null) {
              print(
                  '📦 Subscription created: ${result['subscription_created']}');
            }
          }
        } else {
          // Handle specific Apple validation errors
          final appleStatus = result['apple_status'];
          if (appleStatus == 21007 || appleStatus == 21008) {
            if (kDebugMode) {
              print('⚠️ Sandbox/Production environment mismatch - retrying...');
            }
            // The backend should handle the retry automatically
          } else {
            if (kDebugMode) {
              print('⚠️ Backend validation failed: ${result['error']}');
            }
            // Ne pas afficher d'erreur à l'utilisateur - traitement en arrière-plan
            if (kDebugMode) {
              print(
                  '⚠️ Backend validation will retry later. Purchase completed successfully.');
            }
          }
        }
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Backend validation error: $e');
      }
      // Don't block the purchase completion - treat as success
      // Backend will handle validation retry automatically
      if (kDebugMode) {
        print(
            '⚠️ Backend validation error - purchase treated as successful, validation will retry');
      }
    }
  }

  void _updateStreamOnDone() {
    _subscription.cancel();
  }

  void _updateStreamOnError(dynamic error) {
    if (kDebugMode) {
      print('Purchase stream error: $error');
    }
  }

  // Helper methods for storing purchase context
  final Map<String, Map<String, dynamic>> _purchaseContexts = {};

  void _storePurchaseContext(String productId, Map<String, dynamic> context) {
    _purchaseContexts[productId] = context;
  }

  Map<String, dynamic> _getPurchaseContext(String productId) {
    return _purchaseContexts[productId] ?? {};
  }

  // Get product by ID
  ProductDetails? getProductById(String productId) {
    try {
      return products.firstWhere((p) => p.id == productId);
    } catch (e) {
      return null;
    }
  }

  // Map package to Apple product ID
  String getAppleProductId(String packageType, String level) {
    if (packageType == 'storage') {
      switch (level.toUpperCase()) {
        case 'S':
        case 'SMALL':
          return 'STORAGE_S';
        case 'M':
        case 'MEDIUM':
          return 'STORAGE_M';
        case 'L':
        case 'LARGE':
          return 'STORAGE_L';
        default:
          return 'STORAGE_S';
      }
    } else if (packageType == 'certification') {
      switch (level.toUpperCase()) {
        case 'ECO':
          return 'CERTIFICATION_ECO';
        case 'CLASSIC':
        case 'CLASSIQUE':
          return 'CERTIFICATION_CLASSIC';
        case 'VIP':
          return 'CERTIFICATION_VIP';
        default:
          return 'CERTIFICATION_ECO';
      }
    } else if (packageType == 'premium') {
      return 'PREMIUM';
    }
    return '';
  }
}

// Payment queue delegate for iOS
class PaymentQueueDelegate implements SKPaymentQueueDelegateWrapper {
  @override
  bool shouldContinueTransaction(
      SKPaymentTransactionWrapper transaction, SKStorefrontWrapper storefront) {
    return true;
  }

  @override
  bool shouldShowPriceConsent() {
    return false;
  }
}
