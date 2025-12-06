import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart' hide Trans;
import 'package:easy_localization/easy_localization.dart';
import 'package:http/http.dart' as http;
import 'package:eachat/app/data/core/api_constants.dart';
import 'package:eachat/app/data/models/ngoma_location.dart';
import 'package:eachat/app/data/models/ngoma_profilepayment.dart';
import 'package:eachat/app/data/models/ngoma_subscription.dart';
import 'package:eachat/app/data/services/payment_polling_service.dart';
import 'package:eachat/app/data/services/payment_service.dart';
import 'package:eachat/app/data/storage/temp_storage_service.dart';
import 'package:eachat/app/modules/profilvendor/views/payment_overlay_widget.dart';
import 'package:eachat/app/routes/app_pages.dart';
import 'package:eachat/app/utils/theme/ngoma_theme.dart';
import 'package:share_plus/share_plus.dart';
import 'package:eachat/app/data/services/profile_payment_service.dart';
import 'package:eachat/app/data/services/product_audience_service.dart';
import 'package:eachat/app/data/models/product_audience.dart';
import 'package:eachat/app/utils/format_utils.dart';
import 'package:crypto/crypto.dart';
import 'dart:convert';

class ProfilvendorController extends GetxController {
  final ProfilePaymentService _profilePaymentService =
      Get.find<ProfilePaymentService>();
  final ProductAudienceService _audienceService =
      Get.find<ProductAudienceService>();
  final tempStorage = Get.find<TempStorageService>();

  // Constante pour le deep link
  static const String appScheme = 'ngoma://shop/';

  // Account Info
  final accountName = 'Chargement...'.obs;
  final primarySector = 'Chargement...'.obs;
  final accountType = 'Chargement...'.obs;
  final creationDate = 'Chargement...'.obs;
  final location = 'Chargement...'.obs;

  final hasCertification = false.obs;
  final certificationType =
      'classic'.obs; // Valeurs possibles: 'classic', 'eco', 'vip'
  final certificationExpiryDate = Rxn<DateTime>();

  // Subscription Info
  final subscriptionEndDate = 'N/A'.obs;
  final daysUntilSubscriptionEnds = 0.obs;

  // Localisations
  final localisationsCount = 0.obs;
  final localisationsList = RxList<Location>([]);
  final currentLocalisationIndex = 0.obs;
  late PageController localisationPageController;

  // Statistics
  final postCount = 0.obs;
  final storageUsed = 0.0.obs;
  final storageAvailable = 0.0.obs;

  // Product Audiences
  final productAudiences = <ProductAudience>[].obs;
  final isAudiencesLoading = false.obs;
  final audienceSummary = Rxn<ProductAudienceSummary>();

  // Account settings
  final isVisible = true.obs;
  final deepLink = 'ngoma://shop/'.obs;
  final shopToken = ''.obs; // Token sécurisé au lieu de l'ID

  // Profile data
  final isLoading = true.obs;
  final isFreeTrial = true.obs;
  final profilePayment = Rx<ProfilePayment?>(null);
  final subscriptions = RxList<Subscription>([]);

  // Active non-free trial subscriptions for horizontal scrolling
  final activeStorageSubscriptions = RxList<Subscription>([]);
  final currentStorageIndex = 0.obs;
  final showStorageSelector = false.obs;

  // Selected subscription
  final selectedSubscription = Rx<Subscription?>(null);

  // PageController for subscription cards
  late PageController storagePageController;

  // Ajouter ces propriétés dans ProfilvendorController
  final PaymentService _paymentService = Get.find<PaymentService>();
  final isRenewing = false.obs;
  final renewingSubscriptionId = Rxn<int>();

  // Créer une instance locale du polling service pour éviter les conflits
  PaymentPollingService? _renewalPollingService;

  // Timer pour mettre à jour l'overlay
  Timer? _overlayTimer;
  final overlayElapsedSeconds = 0.obs;

  // Timeout de sécurité pour le renouvellement
  Timer? _renewalTimeoutTimer;
  static const int _maxRenewalDuration = 180; // 3 minutes max

  @override
  void onInit() {
    super.onInit();
    storagePageController = PageController(initialPage: 0);
    localisationPageController = PageController(initialPage: 0);
    // Load profile payment data and audiences
    fetchProfilePayment();
    loadProductAudiences();
  }

  Future<void> renewSubscription(
      Subscription subscription, String phoneNumber) async {
    try {
      if (kDebugMode) {
        print('🔄 Début du renouvellement pour: ${subscription.label}');
        print('📞 Numéro: $phoneNumber');
      }

      // Nettoyer d'abord tous les états précédents
      _cleanupRenewal();

      isRenewing.value = true;
      renewingSubscriptionId.value = subscription.id;
      overlayElapsedSeconds.value = 0;

      // Créer une nouvelle instance du polling service pour ce renouvellement
      _renewalPollingService = PaymentPollingService();

      // Nettoyer le numéro de téléphone
      String cleanedNumber = phoneNumber;
      if (cleanedNumber.startsWith('+237')) {
        cleanedNumber = cleanedNumber.substring(4);
      }

      // Afficher l'overlay immédiatement
      _showPaymentOverlay();

      // Démarrer le timer pour l'overlay
      _overlayTimer = Timer.periodic(Duration(seconds: 1), (timer) {
        overlayElapsedSeconds.value++;
      });

      // Écouter le statut du paiement AVANT de démarrer le polling
      StreamSubscription? pollingSubscription;
      pollingSubscription =
          _renewalPollingService!.paymentStatus.listen((status) {
        _handleRenewalPaymentStatus(status, subscription, pollingSubscription!);
      });

      // Démarrer le timeout de sécurité global APRES la configuration du polling
      _renewalTimeoutTimer = Timer(Duration(seconds: _maxRenewalDuration), () {
        if (kDebugMode) {
          print('⏱️ Timeout de sécurité atteint pour le renouvellement');
        }
        pollingSubscription?.cancel();
        _cleanupRenewal();
        if (Get.isDialogOpen == true) {
          Get.back();
        }

        Get.snackbar(
          'Timeout',
          'Le renouvellement a pris trop de temps. Si vous avez validé le paiement, il sera confirmé automatiquement.',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.amber,
          colorText: Colors.black,
          duration: Duration(seconds: 6),
        );
      });

      // Appeler l'API de renouvellement
      final response = await _paymentService.renewSubscription(
        subscriptionId: subscription.id,
        payer: cleanedNumber,
      );

      if (response != null) {
        if (kDebugMode) {
          print('✅ Réponse de renouvellement reçue');
          print('📝 Référence: ${response.reference}');
        }

        // Démarrer le polling
        await _renewalPollingService!.startPolling(response.reference);
      } else {
        pollingSubscription.cancel();
        _renewalTimeoutTimer?.cancel();
        throw Exception('Impossible d\'initier le renouvellement');
      }
    } catch (e) {
      _cleanupRenewal();
      if (Get.isDialogOpen == true) {
        Get.back(); // Fermer l'overlay seulement s'il est ouvert
      }

      if (kDebugMode) {
        print('❌ Erreur renouvellement: $e');
      }

      String errorMessage = 'Échec du renouvellement';
      if (e.toString().contains('Network')) {
        errorMessage =
            'Erreur de connexion. Vérifiez votre connexion internet.';
      } else if (e.toString().contains('introuvable')) {
        errorMessage = 'Souscription introuvable.';
      } else if (e.toString().contains('stockage')) {
        errorMessage = 'Cette souscription n\'est pas de type stockage.';
      }

      Get.snackbar(
        'Erreur',
        errorMessage,
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red,
        colorText: Colors.white,
        duration: Duration(seconds: 5),
      );
    }
  }

// Afficher l'overlay de paiement
  void _showPaymentOverlay() {
    Get.dialog(
      Obx(() => PaymentOverlayWidget(
            message: 'Renouvellement en cours...',
            subMessage: 'Veuillez valider le paiement sur votre téléphone',
            elapsedSeconds: overlayElapsedSeconds.value,
            onCancel: _canCancelPayment() ? _cancelRenewal : null,
          )),
      barrierDismissible: false,
      barrierColor: Colors.transparent,
    );
  }

// Vérifier si on peut annuler
  bool _canCancelPayment() {
    return _renewalPollingService?.canCancel.value ?? false;
  }

// Annuler le renouvellement
  void _cancelRenewal() {
    if (kDebugMode) {
      print('❌ Annulation du renouvellement demandée');
    }

    if (_renewalPollingService != null) {
      _renewalPollingService!.cancelPayment();
    }
    _cleanupRenewal();
    if (Get.isDialogOpen == true) {
      Get.back(); // Fermer l'overlay
    }

    Get.snackbar(
      'Annulé',
      'Le renouvellement a été annulé',
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: Colors.orange,
      colorText: Colors.white,
    );
  }

  Future<void> renewSubscriptionSimpleWithOverlay(
    Subscription subscription,
    String phoneNumber,
  ) async {
    try {
      // Nettoyer le numéro
      String cleanedNumber = phoneNumber;
      if (cleanedNumber.startsWith('+237')) {
        cleanedNumber = cleanedNumber.substring(4);
      }

      // Afficher un overlay simple immédiatement
      Get.dialog(
        WillPopScope(
          onWillPop: () async => false, // Empêcher la fermeture
          child: Container(
            color: Colors.black54,
            child: Center(
              child: Container(
                padding: EdgeInsets.all(24),
                margin: EdgeInsets.symmetric(horizontal: 40),
                decoration: BoxDecoration(
                  color: Colors.grey[900],
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: ngoma.primaryColor.withOpacity(0.3),
                      blurRadius: 20,
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(
                      color: ngoma.primaryColor,
                    ),
                    SizedBox(height: 20),
                    Text(
                      'Renouvellement en cours...',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 8),
                    Text(
                      'Veuillez valider sur votre téléphone',
                      style: TextStyle(
                        color: Colors.grey[400],
                        fontSize: 14,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    SizedBox(height: 8),
                    Text(
                      'Cela peut prendre jusqu\'à 2 minutes',
                      style: TextStyle(
                        color: Colors.grey[500],
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        barrierDismissible: false,
      );

      // Appeler l'API qui gère tout
      final token = Get.find<TempStorageService>().getAuthToken();

      if (token == null) {
        throw Exception('Token non trouvé');
      }

      final payload = <String, dynamic>{};
      if (cleanedNumber.isNotEmpty) {
        payload['payer'] = cleanedNumber;
      }

      final response = await http
          .post(
        Uri.parse(
            '${ApiConstants.baseUrl}/subscriptions/${subscription.id}/renew/'),
        headers: {
          'Authorization': token,
          'Content-Type': 'application/json',
        },
        body: json.encode(payload),
      )
          .timeout(
        Duration(minutes: 3),
        onTimeout: () {
          throw TimeoutException('Le paiement prend trop de temps');
        },
      );

      Get.back(); // Fermer l'overlay

      if (response.statusCode == 200) {
        final responseData = json.decode(response.body);
        final paymentStatus = responseData['payment']?['status'];

        if (paymentStatus == 'success') {
          // Succès
          fetchProfilePayment();

          Get.snackbar(
            'Succès',
            responseData['message'] ?? 'Souscription renouvelée!',
            snackPosition: SnackPosition.TOP,
            backgroundColor: Colors.green,
            colorText: Colors.white,
            icon: Icon(Icons.check_circle, color: Colors.white),
          );
        } else {
          throw Exception(responseData['error'] ?? 'Échec du paiement');
        }
      } else {
        final error = json.decode(response.body);
        throw Exception(error['error'] ?? 'Erreur');
      }
    } catch (e) {
      Get.back(); // Fermer l'overlay en cas d'erreur

      String errorMessage = 'Échec du renouvellement';
      if (e is TimeoutException) {
        errorMessage = 'Le paiement a pris trop de temps';
      } else if (e.toString().contains('Network')) {
        errorMessage = 'Erreur de connexion';
      }

      Get.snackbar(
        'Erreur',
        errorMessage,
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    }
  }

// Gérer le statut du paiement
  void _handleRenewalPaymentStatus(PaymentStatus status,
      Subscription subscription, StreamSubscription pollingSubscription) {
    switch (status) {
      case PaymentStatus.success:
        pollingSubscription.cancel();
        _renewalTimeoutTimer?.cancel();
        _cleanupRenewal();
        if (Get.isDialogOpen == true) {
          Get.back(); // Fermer l'overlay
        }

        // Rafraîchir les données du profil
        fetchProfilePayment();

        Get.snackbar(
          'Succès',
          'Souscription renouvelée avec succès!',
          snackPosition: SnackPosition.TOP,
          backgroundColor: Colors.green,
          colorText: Colors.white,
          duration: Duration(seconds: 5),
          icon: Icon(Icons.check_circle, color: Colors.white),
        );
        break;

      case PaymentStatus.error:
      case PaymentStatus.cancelled:
      case PaymentStatus.timeout:
        pollingSubscription.cancel();
        _renewalTimeoutTimer?.cancel();
        _cleanupRenewal();
        if (Get.isDialogOpen == true) {
          Get.back(); // Fermer l'overlay
        }

        String message = 'Le renouvellement a échoué';
        Color bgColor = Colors.red;

        if (status == PaymentStatus.cancelled) {
          message = 'Renouvellement annulé';
          bgColor = Colors.orange;
        } else if (status == PaymentStatus.timeout) {
          message = 'Le paiement a expiré. Veuillez réessayer.';
        }

        Get.snackbar(
          'Échec',
          message,
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: bgColor,
          colorText: Colors.white,
          duration: Duration(seconds: 5),
        );
        break;

      case PaymentStatus.pending:
        // Le paiement est toujours en cours
        break;

      case PaymentStatus.networkError:
        // Mettre à jour le message de l'overlay sans fermer complètement
        if (kDebugMode) {
          print('⚠️ Erreur réseau, continuer le polling');
        }
        break;
    }
  }

// Nettoyer après le renouvellement
  void _cleanupRenewal() {
    if (kDebugMode) {
      print('🧽 Nettoyage du renouvellement...');
    }

    // Arrêter le polling en premier
    _renewalPollingService?.stopPolling();
    _renewalPollingService = null;

    // Nettoyer les timers
    _overlayTimer?.cancel();
    _overlayTimer = null;

    _renewalTimeoutTimer?.cancel();
    _renewalTimeoutTimer = null;

    // Réinitialiser les états
    isRenewing.value = false;
    renewingSubscriptionId.value = null;
    overlayElapsedSeconds.value = 0;

    if (kDebugMode) {
      print('✅ Nettoyage terminé');
    }
  }

  @override
  void onClose() {
    // Nettoyage complet avant fermeture
    _cleanupRenewal();
    storagePageController.dispose();
    localisationPageController.dispose();
    super.onClose();
  }

  Future<void> fetchProfilePayment() async {
    try {
      isLoading.value = true;

      if (kDebugMode) {
        print('🔄 Fetching profile payment data...');
      }

      final profileResponse = await _profilePaymentService.getProfilePayment();

      if (profileResponse != null) {
        // Store profile payment data
        profilePayment.value = profileResponse.profile;

        // Generate secure shop token
        _generateSecureShopToken(profileResponse.profile.user.id.toString());

        // Store subscriptions
        subscriptions.value = profileResponse.subscriptions;

        // Process active storage subscriptions for horizontal scrolling
        _processStorageSubscriptions();

        // Find the primary subscription to use (prioritize non-free-trial active)
        _selectPrimarySubscription();

        // Update observables with real data
        _updateFromProfileData(profileResponse);

        if (kDebugMode) {
          print('✅ Profile payment data loaded successfully');
          print('📊 Subscriptions loaded: ${subscriptions.length}');
          print(
              '📊 Active storage subscriptions: ${activeStorageSubscriptions.length}');
          print('🔗 Deep link generated: ${deepLink.value}');
        }
      } else {
        if (kDebugMode) {
          print('❌ Failed to load profile payment data');
        }

        Get.snackbar(
          'vendor_dashboard.error_title'.tr(),
          'vendor_dashboard.error_load_profile'.tr(),
          backgroundColor: Colors.red,
          colorText: Colors.white,
        );
      }
    } catch (e, stackTrace) {
      if (kDebugMode) {
        print('❌ Error fetching profile payment: $e');
        print('📍 Stack trace: $stackTrace');
      }

      Get.snackbar(
        'vendor_dashboard.error_title'.tr(),
        '${'vendor_dashboard.error_load_profile'.tr()}: ${e.toString()}',
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    } finally {
      isLoading.value = false;
    }
  }

  void _generateSecureShopToken(String userId) {
    try {
      // Utiliser un sel constant qui peut être partagé entre le serveur et l'app
      // Dans une vraie app, ce sel devrait être stocké de manière sécurisée
      const String salt = "ngoma_shop_salt_2025";

      // Combiner l'ID utilisateur avec le sel et un timestamp
      final String timestamp = DateTime.now().millisecondsSinceEpoch.toString();
      final String dataToHash = "$userId$salt$timestamp";

      // Générer un hash SHA-256
      final bytes = utf8.encode(dataToHash);
      final digest = sha256.convert(bytes);

      // Utiliser une partie du hash (premiers 16 caractères) comme token
      shopToken.value = digest.toString().substring(0, 16);

      // Construire le deep link
      deepLink.value = "$appScheme${shopToken.value}";

      if (kDebugMode) {
        print('🔑 Secure shop token generated: ${shopToken.value}');
        print('🔗 Deep link: ${deepLink.value}');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error generating shop token: $e');
      }
      // Fallback à un token simple en cas d'erreur
      shopToken.value = 'shop_${DateTime.now().millisecondsSinceEpoch}';
      deepLink.value = "$appScheme${shopToken.value}";
    }
  }

  void _processStorageSubscriptions() {
    // Inclure TOUTES les souscriptions de stockage (même expirées/gelées)
    final storageSubscriptions = subscriptions
        .where((sub) =>
            !sub.isFreeTrial && sub.package != null && sub.package!.isStorage)
        .toList();

    // Trier par statut puis par capacité de stockage
    storageSubscriptions.sort((a, b) {
      // D'abord, prioriser les souscriptions actives
      final aActive = !a.isExpired && !a.isFreezed;
      final bActive = !b.isExpired && !b.isFreezed;

      if (aActive != bActive) {
        return aActive ? -1 : 1; // Les actives d'abord
      }

      // Ensuite, trier par capacité de stockage (plus grand d'abord)
      return (b.storageAvailable).compareTo(a.storageAvailable);
    });

    activeStorageSubscriptions.value = storageSubscriptions;

    // Afficher le sélecteur de stockage s'il y a plusieurs souscriptions de stockage
    showStorageSelector.value = storageSubscriptions.length > 1;

    // Initialiser avec la première souscription de stockage si disponible
    if (storageSubscriptions.isNotEmpty) {
      currentStorageIndex.value = 0;
    }
  }

  bool isSubscriptionActive(Subscription subscription) {
    return !subscription.isExpired && !subscription.isFreezed;
  }

  void _selectPrimarySubscription() {
    // First try to find an active non-free subscription
    final activeNonFree = subscriptions
        .firstWhereOrNull((sub) => !sub.isFreeTrial && sub.isActive);

    if (activeNonFree != null) {
      selectedSubscription.value = activeNonFree;
      isFreeTrial.value = false;
      return;
    }

    // If not found, use the free trial if available
    final freeTrial = subscriptions.firstWhereOrNull((sub) => sub.isFreeTrial);

    if (freeTrial != null) {
      selectedSubscription.value = freeTrial;
      isFreeTrial.value = true;
      return;
    }

    // Fallback to the first subscription if any
    if (subscriptions.isNotEmpty) {
      selectedSubscription.value = subscriptions.first;
      isFreeTrial.value = selectedSubscription.value?.isFreeTrial ?? true;
    } else {
      selectedSubscription.value = null;
      isFreeTrial.value = true;
    }
  }

  void changeStorageSubscription(int index) {
    if (index >= 0 && index < activeStorageSubscriptions.length) {
      currentStorageIndex.value = index;
      storagePageController.animateToPage(
        index,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );

      // Update storage stats for the UI
      final selectedStorage = activeStorageSubscriptions[index];
      if (selectedStorage.storageAvailable > 0) {
        storageUsed.value =
            (selectedStorage.storageUsed / selectedStorage.storageAvailable)
                .clamp(0.0, 1.0);
      } else {
        storageUsed.value = 0.0;
      }
      storageAvailable.value = selectedStorage.storageAvailable;

      // NOUVEAU: Mettre à jour la bannière d'abonnement avec les données du stockage sélectionné
      if (selectedStorage.expiredDate != null) {
        final formatter = DateFormat('dd/MM/yyyy');
        subscriptionEndDate.value =
            formatter.format(selectedStorage.expiredDate!);

        // Calculer les jours restants jusqu'à l'expiration
        final today = DateTime.now();
        final difference =
            selectedStorage.expiredDate!.difference(today).inDays;
        daysUntilSubscriptionEnds.value = difference > 0 ? difference : 0;
      }
    }
  }

  // Ajouter ces méthodes dans ProfilvendorController :

// Obtenir les informations de stockage formatées
  String getStorageInfo(Subscription subscription) {
    if (subscription.storageAvailable <= 0) {
      return 'vendor_dashboard.unlimited_storage'.tr();
    }

    final usedMB = subscription.storageUsed.toStringAsFixed(1);
    final totalMB = subscription.storageAvailable.toStringAsFixed(0);
    final percentage =
        ((subscription.storageUsed / subscription.storageAvailable) * 100)
            .toStringAsFixed(0);

    return '$usedMB MB / $totalMB MB ($percentage%)';
  }

// Calculer les jours restants
  int getDaysRemaining(Subscription subscription) {
    if (subscription.expiredDate == null) return 999; // Pas d'expiration

    final now = DateTime.now();
    final difference = subscription.expiredDate!.difference(now).inDays;
    return difference > 0 ? difference : 0;
  }

  Future<void> renameSubscription(Subscription subscription) async {
    final TextEditingController labelController = TextEditingController(
      text: subscription.label ?? subscription.package?.name ?? '',
    );

    Get.dialog(
      Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Colors.grey[850]!,
                Colors.grey[900]!,
              ],
            ),
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.3),
                blurRadius: 20,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header avec icône
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'vendor_dashboard.rename_storage'.tr(),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 24),

              // TextField stylisé
              Container(
                decoration: BoxDecoration(
                  color: Colors.grey[800],
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: Colors.grey[700]!,
                    width: 1,
                  ),
                ),
                child: TextField(
                  controller: labelController,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                  ),
                  autofocus: true,
                  decoration: InputDecoration(
                    hintText: 'vendor_dashboard.storage_name_hint'.tr(),
                    hintStyle: TextStyle(
                      color: Colors.grey[500],
                      fontSize: 14,
                    ),
                    prefixIcon: Icon(
                      Icons.label_outline,
                      color: Colors.grey[400],
                      size: 20,
                    ),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                  ),
                  onSubmitted: (_) =>
                      _handleRename(subscription, labelController),
                ),
              ),

              const SizedBox(height: 24),

              // Boutons d'action
              Row(
                children: [
                  Expanded(
                    child: TextButton(
                      onPressed: () => Get.back(),
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: Text(
                        'vendor_dashboard.cancel'.tr(),
                        style: TextStyle(
                          color: Colors.grey[400],
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            Get.theme.primaryColor,
                            Get.theme.primaryColor.withOpacity(0.8),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(10),
                        boxShadow: [
                          BoxShadow(
                            color: Get.theme.primaryColor.withOpacity(0.3),
                            blurRadius: 8,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: TextButton(
                        onPressed: () =>
                            _handleRename(subscription, labelController),
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                          backgroundColor: ngoma.primaryColor,
                        ),
                        child: Text(
                          'vendor_dashboard.save'.tr(),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                          ),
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
      barrierDismissible: true,
      barrierColor: Colors.black.withOpacity(0.7),
    );
  }

  Future<void> _handleRename(
      Subscription subscription, TextEditingController controller) async {
    final newLabel = controller.text.trim();
    if (newLabel.isEmpty) {
      Get.snackbar(
        'vendor_dashboard.error_title'.tr(),
        'vendor_dashboard.name_required'.tr(),
        backgroundColor: Colors.red,
        colorText: Colors.white,
        snackPosition: SnackPosition.TOP,
        margin: const EdgeInsets.all(10),
        borderRadius: 10,
        icon: const Icon(Icons.error_outline, color: Colors.white),
      );
      return;
    }

    Get.back();

    // Afficher un loader pendant l'opération
    Get.dialog(
      WillPopScope(
        onWillPop: () async => false,
        child: Center(
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.grey[850],
              borderRadius: BorderRadius.circular(10),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(
                  valueColor:
                      AlwaysStoppedAnimation<Color>(Get.theme.primaryColor),
                ),
                const SizedBox(height: 16),
                Text(
                  'vendor_dashboard.renaming'.tr(),
                  style: TextStyle(
                    color: Colors.grey[300],
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      barrierDismissible: false,
    );

    // Appeler l'API pour renommer
    final success = await _profilePaymentService.renameSubscription(
      subscription.id,
      newLabel,
    );

    Get.back(); // Fermer le loader

    if (success) {
      // Mettre à jour la liste locale
      final index = activeStorageSubscriptions.indexWhere(
        (sub) => sub.id == subscription.id,
      );

      if (index != -1) {
        activeStorageSubscriptions[index] = Subscription(
          id: subscription.id,
          label: newLabel,
          isFreeTrial: subscription.isFreeTrial,
          isFreezed: subscription.isFreezed,
          isExpired: subscription.isExpired,
          expiredDate: subscription.expiredDate,
          storageUsed: subscription.storageUsed,
          storageAvailable: subscription.storageAvailable,
          productsCount: subscription.productsCount,
          createdAt: subscription.createdAt,
          updatedAt: subscription.updatedAt,
          package: subscription.package,
        );
      }

      Get.snackbar(
        'vendor_dashboard.success'.tr(),
        'vendor_dashboard.rename_success'.tr(),
        backgroundColor: Colors.green,
        colorText: Colors.white,
        snackPosition: SnackPosition.TOP,
        margin: const EdgeInsets.all(10),
        borderRadius: 10,
        icon: const Icon(Icons.check_circle_outline, color: Colors.white),
        duration: const Duration(seconds: 2),
      );
    } else {
      Get.snackbar(
        'vendor_dashboard.error_title'.tr(),
        'vendor_dashboard.rename_error'.tr(),
        backgroundColor: Colors.red,
        colorText: Colors.white,
        snackPosition: SnackPosition.TOP,
        margin: const EdgeInsets.all(10),
        borderRadius: 10,
        icon: const Icon(Icons.error_outline, color: Colors.white),
      );
    }
  }

  // Get the current storage subscription
  Subscription? get currentStorageSubscription {
    if (activeStorageSubscriptions.isEmpty) return null;
    if (currentStorageIndex.value >= activeStorageSubscriptions.length) {
      return activeStorageSubscriptions.first;
    }
    return activeStorageSubscriptions[currentStorageIndex.value];
  }

  void _updateFromProfileData(ProfilePaymentResponse data) {
    try {
      final profile = data.profile;

      // Update account info with user's full name
      accountName.value = '${profile.user.firstname} ${profile.user.lastname}';

      // Get primary sector from categories with proper extraction
      if (profile.categories.isNotEmpty) {
        // Get categories properly formatted with translated names
        final currentLanguage =
            EasyLocalization.of(Get.context!)!.locale.languageCode;
        final categoryNames = profile.categories.map((c) {
          // Use translated name if available, fallback to default name
          if (c.translations != null &&
              c.translations!.containsKey(currentLanguage)) {
            return c.translations![currentLanguage]!;
          }
          return c.translatedName ?? c.name;
        }).join(', ');

        primarySector.value = categoryNames;
        if (kDebugMode) {
          print('✅ Categories loaded: $categoryNames');
        }
      } else {
        primarySector.value = 'vendor_dashboard.not_specified'.tr();
      }

      // Set account type based on isFreeTrial
      accountType.value = isFreeTrial.value
          ? 'vendor_dashboard.account_type_classic'.tr()
          : 'vendor_dashboard.account_type_pro'.tr();

      // Format creation date
      final formatter = DateFormat('dd/MM/yyyy');
      creationDate.value = formatter.format(profile.user.createdAt);

      // Get location from settings
      try {
        if (profile.localisations.isNotEmpty) {
          // Use the first location, prioritizing default if possible
          final defaultLocation = profile.localisations.firstWhere(
              (loc) => loc.isDefault,
              orElse: () => profile.localisations.first);
          location.value = defaultLocation.name;
        } else {
          location.value = 'vendor_dashboard.not_specified'.tr();
        }
      } catch (locError) {
        if (kDebugMode) {
          print('❌ Error accessing location: $locError');
        }
        location.value = 'vendor_dashboard.not_specified'.tr();
      }

      try {
        if (profile.localisations.isNotEmpty) {
          localisationsCount.value = profile.localisations.length;
          localisationsList.value = profile.localisations;

          // Reset to first page if needed
          if (currentLocalisationIndex.value >= localisationsList.length) {
            currentLocalisationIndex.value = 0;
          }
        } else {
          localisationsCount.value = 0;
          localisationsList.clear();
        }
      } catch (e) {
        if (kDebugMode) {
          print('❌ Error updating localisations: $e');
        }
        localisationsCount.value = 0;
        localisationsList.clear();
      }

      // Set subscription info from the selected subscription
      if (selectedSubscription.value != null) {
        final sub = selectedSubscription.value!;

        isFreeTrial.value = sub.isFreeTrial;

        if (!sub.isFreeTrial && sub.expiredDate != null) {
          subscriptionEndDate.value = formatter.format(sub.expiredDate!);

          // Calculate days until subscription ends
          final today = DateTime.now();
          final difference = sub.expiredDate!.difference(today).inDays;
          daysUntilSubscriptionEnds.value = difference > 0 ? difference : 0;
        } else {
          subscriptionEndDate.value = 'N/A';
          daysUntilSubscriptionEnds.value = 0;
        }
      } else {
        // Default values if no subscription is found
        subscriptionEndDate.value = 'N/A';
        daysUntilSubscriptionEnds.value = 0;
      }

      // Get the total number of products across all subscriptions
      final totalProducts = data.subscriptions
          .fold<int>(0, (sum, sub) => sum + sub.productsCount);

      // Update post count
      postCount.value = totalProducts;

      // Set storage metrics from the current storage subscription
      if (currentStorageSubscription != null) {
        final storageSub = currentStorageSubscription!;

        // Calculate storage ratio for the progress bar (ensure it's between 0-1)
        if (storageSub.storageAvailable > 0) {
          storageUsed.value =
              (storageSub.storageUsed / storageSub.storageAvailable)
                  .clamp(0.0, 1.0);
        } else {
          storageUsed.value = 0.0;
        }
        storageAvailable.value = storageSub.storageAvailable;
      } else if (isFreeTrial.value) {
        // For free trial, set generic values
        storageUsed.value = 0.1; // Just to show some progress
        storageAvailable.value = 0;
      } else {
        // Default values
        storageUsed.value = 0.0;
        storageAvailable.value = 0.0;
      }

      // Update visibility settings
      isVisible.value = profile.isVisible;

      // Vérifier la certification et son statut
      _checkCertificationStatus(data.subscriptions);

      // Check subscription status
      checkSubscriptionStatus();
    } catch (e, stackTrace) {
      if (kDebugMode) {
        print('❌ Error updating from profile payment: $e');
        print('📍 Stack trace: $stackTrace');
      }
    }
  }

  // Nouvelle méthode pour vérifier le statut de certification
  void _checkCertificationStatus(List<Subscription> subscriptions) {
    // Réinitialiser les valeurs par défaut
    hasCertification.value = false;
    certificationType.value = 'classic';
    certificationExpiryDate.value = null;

    // Parcourir toutes les souscriptions pour trouver une certification active
    for (var subscription in subscriptions) {
      if (subscription.isExpired || subscription.isFreezed) continue;

      // Vérifier si le package est un package de certification
      final package = subscription.package;
      if (package == null) continue;

      bool isCertification = false;
      String certType = 'classic';

      // Détecter les différents types de certifications
      if (package.isCertifClassic == true) {
        isCertification = true;
        certType = 'classic';
      } else if (package.isCertifEco == true) {
        isCertification = true;
        certType = 'eco';
      } else if (package.isCertifVip == true) {
        isCertification = true;
        certType = 'vip';
      } else if (package.name.toLowerCase().contains('certif')) {
        isCertification = true;

        // Essayer de déterminer le type à partir du nom
        if (package.name.toLowerCase().contains('eco')) {
          certType = 'eco';
        } else if (package.name.toLowerCase().contains('vip')) {
          certType = 'vip';
        } else if (package.name.toLowerCase().contains('classic')) {
          certType = 'classic';
        }
      }

      if (isCertification) {
        hasCertification.value = true;
        certificationType.value = certType;
        certificationExpiryDate.value = subscription.expiredDate;

        if (kDebugMode) {
          print('✅ Certification active trouvée: $certType');
          if (subscription.expiredDate != null) {
            print(
                '📅 Expire le: ${subscription.expiredDate!.toIso8601String()}');
          }
        }

        // Nous arrêtons à la première certification active trouvée
        break;
      }
    }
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

  // Get formatted storage values for display
  String get formattedStorageUsed {
    final sub = currentStorageSubscription;
    if (sub == null || isFreeTrial.value) {
      return '0 MB';
    }
    return FormatUtils.formatStorageSize(sub.storageUsed);
  }

  String get formattedStorageTotal {
    final sub = currentStorageSubscription;
    if (sub == null || isFreeTrial.value) {
      return '0 MB';
    }
    return FormatUtils.formatStorageSize(sub.storageAvailable);
  }

  String getStorageTitle(Subscription sub) {
    return sub.package?.name ?? 'Stockage';
  }

  String getStorageCapacity(Subscription sub) {
    return FormatUtils.formatStorageSize(sub.storageAvailable);
  }

  // Methods for refreshing data
  Future<void> refreshData() async {
    try {
      await Future.wait([
        fetchProfilePayment(),
        loadProductAudiences(),
      ]);

      Get.snackbar(
        'success'.tr(),
        'vendor_dashboard.refresh_data_success'.tr(),
        backgroundColor: Colors.green,
        colorText: Colors.white,
      );
    } catch (e) {
      Get.snackbar(
        'vendor_dashboard.error_title'.tr(),
        'vendor_dashboard.refresh_data_error'.tr(),
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    }
  }

  // Méthode pour charger les audiences des produits
  Future<void> loadProductAudiences() async {
    try {
      print('🔄 [ProductAudiences] Début du chargement des audiences');
      isAudiencesLoading.value = true;

      // On utilise l'ID de l'utilisateur connecté
      final currentUser = tempStorage.getCurrentUser();
      print('👤 [ProductAudiences] Utilisateur actuel: $currentUser');

      if (currentUser?.id == null) {
        print('❌ [ProductAudiences] Pas d\'utilisateur connecté');
        return;
      }

      final userId = currentUser!.id!;
      print(
          '🆔 [ProductAudiences] Chargement pour userId: $userId (type: ${userId.runtimeType})');

      // Convertir l'ID en int si c'est un String
      final userIdInt = int.parse(userId);
      print('🔢 [ProductAudiences] userId converti: $userIdInt');

      final response =
          await _audienceService.getProductAudiencesByUserId(userIdInt);

      if (response != null) {
        print(
            '✅ [ProductAudiences] ${response.audiences.length} audiences trouvées');
        productAudiences.value = response.audiences;
        audienceSummary.value = response.summary;
      } else {
        print('⚠️ [ProductAudiences] Aucune réponse du service');
        productAudiences.clear();
        audienceSummary.value = null;
      }
    } catch (e) {
      print('❌ [ProductAudiences] Erreur lors du chargement des audiences: $e');
      productAudiences.clear();
      audienceSummary.value = null;
    } finally {
      isAudiencesLoading.value = false;
      print(
          '🏁 [ProductAudiences] Fin du chargement - ${productAudiences.length} audiences');
    }
  }

  // Méthode pour rafraîchir uniquement les audiences
  Future<void> refreshAudiences() async {
    await loadProductAudiences();
  }

  // Visibility management
  void toggleVisibility(bool value) {
    isVisible.value = value;
    Get.snackbar(
      'vendor_dashboard.shop_visibility'.tr(),
      isVisible.value
          ? 'vendor_dashboard.shop_visible_status'.tr()
          : 'vendor_dashboard.shop_hidden'.tr(),
      backgroundColor: isVisible.value ? Colors.green : Colors.grey[850],
      colorText: Colors.white,
    );
    // TODO: Implement API call to update visibility
  }

  Future<void> shareAccountLink() async {
    try {
      // URL de votre page de redirection + le token
      final webLink = "https://ngoma.shop/";

      await Share.share(
        'vendor_dashboard.share_shop_message'.tr(namedArgs: {'link': webLink}),
        subject: 'vendor_dashboard.share_shop_subject'
            .tr(namedArgs: {'name': accountName.value}),
      );
    } catch (e) {
      Get.snackbar(
        'vendor_dashboard.error_title'.tr(),
        'vendor_dashboard.share_link_error'.tr(),
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    }
  }

  // Copy shop link to clipboard
  void copyShopLink() {
    try {
      // Copier le lien dans le presse-papier
      final webLink = "https://ngoma.shop/";
      Clipboard.setData(ClipboardData(text: webLink));

      Get.snackbar(
        'vendor_dashboard.copy_link'.tr(),
        'vendor_dashboard.copy_link_success'.tr(),
        backgroundColor: Colors.grey[800],
        colorText: Colors.white,
        duration: const Duration(seconds: 2),
      );
    } catch (e) {
      Get.snackbar(
        'vendor_dashboard.error_title'.tr(),
        'vendor_dashboard.copy_link_error'.tr(),
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    }
  }

  void navigateToHelpSupport() {
    Get.offAndToNamed(
      Routes.HELPSUPPORT,
    );
  }

  // Check subscription status
  bool get isSubscriptionExpiring =>
      !isFreeTrial.value && daysUntilSubscriptionEnds.value <= 3;

  void checkSubscriptionStatus() {
    if (isSubscriptionExpiring) {
      Get.snackbar(
        'vendor_dashboard.error_attention'.tr(),
        'vendor_dashboard.subscription_expiring_warning'.tr(),
        backgroundColor: Colors.orange,
        colorText: Colors.white,
        duration: const Duration(seconds: 5),
        mainButton: TextButton(
          onPressed: () =>
              Get.toNamed('/pricelist', arguments: {'section': 'storage'}),
          child: Text(
            'vendor_dashboard.renew'.tr(),
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
          ),
        ),
      );
    }
  }

  void selectSubscription(int index) {
    if (index >= 0 && index < subscriptions.length) {
      selectedSubscription.value = subscriptions[index];
    }
  }
}
