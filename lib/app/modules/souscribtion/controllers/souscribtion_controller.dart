import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:eachat/app/data/models/ngoma_package.dart';
import 'package:eachat/app/data/models/ngoma_location.dart';
import 'package:eachat/app/data/models/ngoma_paymentrequest.dart';
import 'package:eachat/app/data/models/ngoma_user.dart';
import 'package:eachat/app/data/services/payment_polling_service.dart';
import 'package:eachat/app/data/services/payment_service.dart';
import 'package:eachat/app/data/storage/temp_storage_service.dart';
import 'package:eachat/app/modules/pricelist/controllers/pricelist_controller.dart';
import 'package:eachat/app/routes/app_pages.dart';
import 'package:eachat/app/utils/image_crop_page.dart';
import 'package:eachat/app/data/services/app_lifecycle_service.dart';

class SouscribtionController extends GetxController {
  final PaymentService _paymentService = Get.find<PaymentService>();
  final TempStorageService _storageService = Get.find<TempStorageService>();
  final PaymentPollingService _paymentPollingService =
      Get.put(PaymentPollingService());
  late final AppLifecycleService _lifecycleService;

  // Form controllers
  final phoneNumberController = TextEditingController();
  final cityController = TextEditingController();
  final labelController = TextEditingController();
  final RxBool hasPaymentTimedOut = false.obs;

  // State variables
  final RxBool isLoading = false.obs;
  final RxBool isUploadingCNI = false.obs;
  final RxBool isCertificationPackage = false.obs;

  // Selected package
  final Rxn<Package> selectedPackage = Rxn<Package>();

  // Location data
  final Rxn<Location> currentLocation = Rxn<Location>();

  // CNI image paths
  final Rx<File?> cniRectoFile = Rx<File?>(null);
  final Rx<File?> cniVersoFile = Rx<File?>(null);

  // Payment response
  final Rxn<PaymentResponse> paymentResponse = Rxn<PaymentResponse>();

  // Step tracking for certification flow
  final RxInt currentStep = 0.obs;

  // User information
  final Rxn<User> currentUser = Rxn<User>();

  // Propriétés pour le boost de produit
  final RxBool isBoost = false.obs;
  final RxInt productId = 0.obs;
  final RxString productName = ''.obs;

  bool get canCancelPayment => _paymentPollingService.canCancel.value;
  String get paymentStatusMessage => _paymentPollingService.statusMessage.value;
  double get paymentProgress => _paymentPollingService.pollingProgress.value;
  int get elapsedSeconds => _paymentPollingService.elapsedSeconds.value;
  Map<String, dynamic> get pollingStats => _paymentPollingService.pollingStats;
  PaymentPollingService get paymentPollingService => _paymentPollingService;

  @override
  void onInit() {
    super.onInit();
    _lifecycleService = Get.find<AppLifecycleService>();
    _loadCurrentUser();

    // Vérifier si on vient du boost de produit en récupérant le PricelistController
    try {
      final pricelistController = Get.find<PricelistController>();
      if (pricelistController.selectedProductId.value > 0) {
        isBoost.value = true;
        productId.value = pricelistController.selectedProductId.value;

        // Trouver le nom du produit sélectionné
        final selectedProduct =
            pricelistController.userProducts.firstWhereOrNull(
          (product) => product.id == productId.value,
        );
        productName.value = selectedProduct?.name ?? 'Produit sélectionné';

        // Réinitialiser le productId dans le PricelistController
        pricelistController.selectedProductId.value = 0;
        if (kDebugMode) {
          print(
              '🚀 SouscriptionController: Boost mode activated for product ${productId.value} - ${productName.value}');
        }
      }
    } catch (e) {
      // PricelistController n'existe pas ou erreur, mode normal
      if (kDebugMode) {
        print('ℹ️ SouscriptionController: Normal mode (no boost)');
      }
    }

    // Écouter les changements de statut du polling
    ever(_paymentPollingService.paymentStatus, _handlePaymentStatusChange);
  }

  @override
  void onClose() {
    // Forcer l'arrêt du polling quand on quitte le contrôleur
    _paymentPollingService.forceStop();
    phoneNumberController.dispose();
    cityController.dispose();
    labelController.dispose();
    super.onClose();
  }

  void selectPackage(Package package) {
    selectedPackage.value = package;

    // Determine if this is a certification package
    isCertificationPackage.value =
        package.isCertifEco || package.isCertifVip || package.isCertifClassic;

    // Réinitialiser le statut de paiement pour un nouveau paiement
    _paymentPollingService.paymentStatus.value = PaymentStatus.pending;
    _paymentPollingService.statusMessage.value = '';
    _paymentPollingService.pollingProgress.value = 0.0;
    _paymentPollingService.elapsedSeconds.value = 0;

    // Si on vient de la photo de certification, on est déjà à l'étape de paiement
    if (Get.previousRoute.contains('certification-photo')) {
      currentStep.value = 1;
      // Ne pas pré-remplir le numéro de téléphone - l'utilisateur doit le saisir
    } else {
      // Reset the flow
      currentStep.value = 0;
      cniRectoFile.value = null;
      cniVersoFile.value = null;
      paymentResponse.value = null;
    }

    if (kDebugMode) {
      print('📦 Selected package: ${package.name}');
      print('🔍 Is certification: ${isCertificationPackage.value}');
      print('📍 Previous route: ${Get.previousRoute}');
      print('📊 Current step: ${currentStep.value}');
    }
  }

  // Load current user from storage
  Future<void> _loadCurrentUser() async {
    try {
      final user = _storageService.getCurrentUser();
      if (user != null) {
        currentUser.value = user;
        if (kDebugMode) {
          print('👤 Current user loaded: ${user.firstname} ${user.lastname}');
        }
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error loading current user: $e');
      }
    }
  }

  Future<void> pickCNIImage(bool isRecto) async {
    try {
      final picker = ImagePicker();
      final pickedFile = await picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
      );

      if (pickedFile != null) {
        // Naviguer vers la page de recadrage avec ratio 3:2
        final croppedImage = await Get.to(() => ImageCropPage(
              imagePath: pickedFile.path,
              aspectRatio: 3 / 2, // Ratio CNI standard (3:2)
            ));

        if (croppedImage != null) {
          if (isRecto) {
            cniRectoFile.value = croppedImage;
            if (kDebugMode) {
              print(
                  '📷 CNI Recto sélectionné et recadré: ${croppedImage.path}');
            }
          } else {
            cniVersoFile.value = croppedImage;
            if (kDebugMode) {
              print(
                  '📷 CNI Verso sélectionné et recadré: ${croppedImage.path}');
            }
          }
        }
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error picking/cropping image: $e');
      }
      Get.snackbar(
        'Erreur',
        'Impossible de sélectionner ou recadrer l\'image: ${e.toString()}',
        snackPosition: SnackPosition.BOTTOM,
      );
    }
  }

  Future<bool> uploadCNI() async {
    if (cniRectoFile.value == null || cniVersoFile.value == null) {
      Get.snackbar(
        'Erreur',
        'Veuillez sélectionner les images recto et verso de votre CNI',
        snackPosition: SnackPosition.BOTTOM,
      );
      return false;
    }

    isUploadingCNI.value = true;

    try {
      final result = await _paymentService.uploadCNI(
        cniRectoFile.value!.path,
        cniVersoFile.value!.path,
      );

      isUploadingCNI.value = false;

      // Vérifier si l'upload a réussi en se basant sur le message, pas uniquement sur le champ success
      bool uploadReussi = result != null &&
          (result.success ||
              result.message.contains('téléchargées avec succès') ||
              result.message.contains('succès'));

      if (uploadReussi) {
        if (kDebugMode) {
          print('✅ Upload CNI réussi, passage à l\'étape de paiement');
        }

        Get.snackbar(
          'Succès',
          'CNI uploadée avec succès. Vous pouvez maintenant procéder au paiement.',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.green,
          colorText: Colors.white,
        );

        // Passer à l'étape de paiement
        currentStep.value = 1;

        // Ne pas pré-remplir le numéro de téléphone - l'utilisateur doit le saisir

        return true;
      } else {
        if (kDebugMode) {
          print('❌ Échec upload CNI: ${result?.message}');
        }

        Get.snackbar(
          'Erreur',
          'Échec de l\'upload CNI: ${result?.message ?? "Erreur inconnue"}',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.red,
          colorText: Colors.white,
        );

        return false;
      }
    } catch (e) {
      isUploadingCNI.value = false;

      if (kDebugMode) {
        print('❌ Erreur upload CNI: $e');
      }

      Get.snackbar(
        'Erreur',
        'Échec de l\'upload CNI: ${e.toString()}',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );

      return false;
    }
  }

  Future<bool> processPayment() async {
    if (selectedPackage.value == null) {
      Get.snackbar(
        'Erreur',
        'Aucun forfait sélectionné',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
      return false;
    }

    // Vérifier si on vient d'iOS certification
    final certificationPlatform =
        _lifecycleService.getState<String>('certification_platform');
    final isIosCertification = Platform.isIOS && certificationPlatform == 'ios';

    if (kDebugMode) {
      print('📱 [Paiement] Platform: ${Platform.isIOS ? 'iOS' : 'Android'}');
      print('📱 [Paiement] Certification platform: $certificationPlatform');
      print('📱 [Paiement] Is iOS certification: $isIosCertification');
    }

    // Sur iOS pour la certification, utiliser Apple Pay au lieu de FreeMoPay
    if (isIosCertification) {
      return await _handleIosCertificationPayment();
    }

    // Validate phone number
    if (phoneNumberController.text.isEmpty) {
      Get.snackbar(
        'Erreur',
        'Veuillez entrer votre numéro de téléphone',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
      return false;
    }

    isLoading.value = true;

    try {
      if (kDebugMode) {
        print('📱 [Paiement] Traitement pour: ${phoneNumberController.text}');
        print('📦 [Paiement] Package: ${selectedPackage.value!.name}');
        print('💰 [Paiement] Montant: ${selectedPackage.value!.price} FCFA');
      }

      final PaymentResponse? response;

      if (isBoost.value && productId.value > 0) {
        // Mode boost de produit
        if (kDebugMode) {
          print(
              '🚀 [Boost] Initialisation du paiement boost pour produit: ${productId.value}');
        }
        response = await _paymentService.initiateProductBoostPayment(
          mobileNumber: phoneNumberController.text,
          package: selectedPackage.value!,
          productId: productId.value,
          label: labelController.text.isNotEmpty ? labelController.text : null,
        );
      } else {
        // Mode normal
        response = await _paymentService.initiatePayment(
          mobileNumber: phoneNumberController.text,
          package: selectedPackage.value!,
          label: labelController.text.isNotEmpty ? labelController.text : null,
        );
      }

      if (response != null) {
        paymentResponse.value = response;

        // Démarrer le polling adaptatif
        final reference = response.reference;
        if (reference.isNotEmpty) {
          if (kDebugMode) {
            print(
                '🚀 [Paiement] Démarrage du polling pour référence: $reference');
          }
          await _paymentPollingService.startPolling(reference);
        } else {
          throw Exception('Référence de paiement invalide');
        }

        return true;
      } else {
        throw Exception('Échec de l\'initialisation du paiement');
      }
    } catch (e) {
      isLoading.value = false;

      if (kDebugMode) {
        print('❌ [Paiement] Erreur: $e');
      }

      String errorMessage = 'Échec du paiement';
      if (e.toString().contains('Network')) {
        errorMessage =
            'Erreur de connexion. Vérifiez votre connexion internet.';
      } else if (e.toString().contains('timeout')) {
        errorMessage = 'La connexion a pris trop de temps. Réessayez.';
      } else if (e.toString().contains('référence')) {
        errorMessage = 'Référence de paiement invalide. Contactez le support.';
      }

      Get.snackbar(
        'Erreur',
        errorMessage,
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red,
        colorText: Colors.white,
        duration: Duration(seconds: 4),
      );

      return false;
    }
  }

  void _handlePaymentStatusChange(PaymentStatus status) {
    if (kDebugMode) {
      print('🔄 [Paiement] Changement de statut: $status');
      print('📊 [Paiement] Stats: ${_paymentPollingService.pollingStats}');
    }

    switch (status) {
      case PaymentStatus.success:
        isLoading.value = false;
        Get.snackbar(
          'Succès',
          'Paiement complété avec succès!',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.green,
          colorText: Colors.white,
          duration: Duration(seconds: 3),
        );

        // Navigation vers la page vendor après un court délai
        Future.delayed(Duration(seconds: 2), () {
          Get.offAllNamed('/main',
              arguments: {'initialPage': 3}); // Page vendor
        });
        break;

      case PaymentStatus.error:
        isLoading.value = false;
        Get.snackbar(
          'Échec',
          _paymentPollingService.statusMessage.value,
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.red,
          colorText: Colors.white,
          duration: Duration(seconds: 5),
        );
        break;

      case PaymentStatus.cancelled:
        isLoading.value = false;
        Get.snackbar(
          'Annulé',
          _paymentPollingService.statusMessage.value,
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.orange,
          colorText: Colors.white,
        );
        break;

      case PaymentStatus.timeout:
        isLoading.value = false;
        Get.snackbar(
          'Délai dépassé',
          'La vérification a pris trop de temps. Si vous avez validé le paiement, il sera confirmé automatiquement.',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.amber,
          colorText: Colors.black,
          duration: Duration(seconds: 6),
          mainButton: TextButton(
            onPressed: () {
              Get.back();
              _paymentPollingService.checkManually();
            },
            child: Text(
              'VÉRIFIER',
              style:
                  TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
            ),
          ),
        );
        break;

      case PaymentStatus.networkError:
        isLoading.value = false;
        Get.snackbar(
          'Erreur réseau',
          _paymentPollingService.statusMessage.value,
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.red,
          colorText: Colors.white,
          duration: Duration(seconds: 5),
          mainButton: TextButton(
            onPressed: () {
              Get.back();
              isLoading.value = true;
              _paymentPollingService.checkManually();
            },
            child: Text(
              'RÉESSAYER',
              style:
                  TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
            ),
          ),
        );
        break;

      case PaymentStatus.pending:
        // Le paiement est toujours en cours, rien à faire
        break;
    }
  }

  Future<void> checkPaymentStatusManually() async {
    if (_paymentPollingService.currentReference != null) {
      await _paymentPollingService.checkManually();
    }
  }

  Future<void> manualCheckStatus() async {
    await _paymentPollingService.checkManually();
  }

  // Méthode pour annuler le paiement côté utilisateur
  void cancelPayment() {
    // Get.back();
    _paymentPollingService.cancelPayment();
  }

  void navigateToDocumentSelection() {
    Get.toNamed(Routes.DOCUMENT_TYPE_SELECTION);
  }

  void handleDocumentSubmissionResult(bool? result) {
    if (result == true) {
      // Documents soumis avec succès, continuer vers le paiement
      currentStep.value = 1; // Passer à l'étape de paiement
      processPayment();
    }
  }

  void startCertificationFlow() {
    if (isCertificationPackage.value) {
      // Pour les packages de certification, commencer par la sélection du document
      navigateToDocumentSelection();
    } else {
      // Pour les autres packages, aller directement au paiement
      processPayment();
    }
  }

  // Reset the payment flow
  void resetPaymentFlow() {
    // Arrêter le polling s'il est en cours
    _paymentPollingService.stopPolling();

    // Réinitialiser les états du polling
    _paymentPollingService.paymentStatus.value = PaymentStatus.pending;
    _paymentPollingService.statusMessage.value = '';
    _paymentPollingService.pollingProgress.value = 0.0;
    _paymentPollingService.elapsedSeconds.value = 0;

    // Réinitialiser les autres états
    currentStep.value = 0;
    cniRectoFile.value = null;
    cniVersoFile.value = null;
    paymentResponse.value = null;
    isLoading.value = false;
    phoneNumberController.clear();
    labelController.clear();
    // Don't clear city as it's loaded from saved location
  }

  void proceedToPayment() async {
    if (isCertificationPackage.value) {
      // Si on vient de la photo de certification, on est déjà passé par les documents
      // donc on va directement au paiement
      if (currentStep.value == 1 ||
          Get.previousRoute.contains('certification-photo')) {
        // Déjà à l'étape de paiement ou venant de la photo
        processPayment();
      } else if (currentStep.value == 0) {
        // Première fois, naviguer vers la sélection de document
        final result = await Get.toNamed('/document-type-selection');

        if (result == true) {
          // Documents uploadés avec succès
          currentStep.value = 1;

          // Ne pas pré-remplir le numéro de téléphone - l'utilisateur doit le saisir

          // Continuer vers le paiement après un court délai
          await Future.delayed(Duration(milliseconds: 500));
          processPayment();
        }
      }
    } else {
      // Package de stockage, directement au paiement
      processPayment();
    }
  }

  /// Gère le paiement iOS certification avec Apple Pay
  Future<bool> _handleIosCertificationPayment() async {
    try {
      if (kDebugMode) {
        print('🍎 [iOS Certification] Démarrage du paiement Apple Pay');
        print('📦 [iOS Certification] Package: ${selectedPackage.value!.name}');
      }

      // Récupérer le produit Apple stocké lors de la sélection initiale
      final storedAppleProduct = _lifecycleService
          .getState<Map<String, dynamic>>('certification_apple_product');

      Map<String, dynamic> appleProduct;

      if (storedAppleProduct == null || storedAppleProduct.isEmpty) {
        // Fallback : récupérer le produit depuis le controller
        final pricelistController = Get.find<PricelistController>();

        // Déterminer le type de certification
        String certificationProductId = '';
        if (selectedPackage.value!.isCertifEco) {
          certificationProductId = 'CERTIFICATION_ECO';
        } else if (selectedPackage.value!.isCertifClassic) {
          certificationProductId = 'CERTIFICATION_CLASSIC';
        } else if (selectedPackage.value!.isCertifVip) {
          certificationProductId = 'CERTIFICATION_VIP';
        }

        if (certificationProductId.isEmpty) {
          if (kDebugMode) {
            print('❌ [iOS Certification] Type de certification non reconnu');
          }
          Get.snackbar(
            'Erreur',
            'Type de certification non reconnu',
            backgroundColor: Colors.red,
            colorText: Colors.white,
          );
          return false;
        }

        // Trouver le produit Apple correspondant
        appleProduct = pricelistController.storeKitProducts.firstWhere(
          (product) => product['productID'] == certificationProductId,
          orElse: () => {},
        );

        if (appleProduct.isEmpty) {
          if (kDebugMode) {
            print(
                '❌ [iOS Certification] Produit Apple non trouvé: $certificationProductId');
          }
          Get.snackbar(
            'Erreur',
            'Produit Apple non disponible',
            backgroundColor: Colors.red,
            colorText: Colors.white,
          );
          return false;
        }
      } else {
        appleProduct = storedAppleProduct;
      }

      if (kDebugMode) {
        print(
            '✅ [iOS Certification] Produit Apple trouvé: ${appleProduct['displayName']}');
      }

      // Récupérer le PricelistController
      final pricelistController = Get.find<PricelistController>();

      // Lancer l'achat Apple
      isLoading.value = true;
      await pricelistController.startIosPurchaseWithProduct(appleProduct);

      // Le résultat sera géré par les callbacks du PricelistController
      return true;
    } catch (e) {
      isLoading.value = false;
      if (kDebugMode) {
        print('❌ [iOS Certification] Erreur paiement Apple: $e');
      }
      Get.snackbar(
        'Erreur',
        'Erreur lors du paiement Apple: $e',
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
      return false;
    }
  }
}
