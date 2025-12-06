import 'dart:async';

import 'package:app_links/app_links.dart';
import 'package:eachat/app/services/websocket_service.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:eachat/app/data/provider/api_provider.dart';
import 'package:eachat/app/data/provider/comment_provider.dart';
import 'package:eachat/app/data/provider/notification_provider.dart';
import 'package:eachat/app/data/provider/package_provider.dart';
import 'package:eachat/app/data/provider/paymentProvider.dart';
import 'package:eachat/app/data/provider/profile_payment_provider.dart';
import 'package:eachat/app/data/provider/profile_provider.dart';
import 'package:eachat/app/data/provider/profile_setting_provider.dart';
import 'package:eachat/app/data/provider/shop_token_provider.dart';
import 'package:eachat/app/data/provider/wishlist_provider.dart';
import 'package:eachat/app/data/services/ProductByCatService.dart';
import 'package:eachat/app/data/services/cni_verification_service.dart';
import 'package:eachat/app/data/services/comment_service.dart';
import 'package:eachat/app/data/services/connectivity_service.dart';
import 'package:eachat/app/data/services/event_bus_service.dart';
import 'package:eachat/app/data/services/fcm_service.dart'; // Import FCM service
import 'package:eachat/app/data/services/google_auth_service.dart';
import 'package:eachat/app/data/services/image_search_service.dart';
import 'package:eachat/app/data/services/maintenance_service.dart';
import 'package:eachat/app/data/services/package_service.dart';
import 'package:eachat/app/data/services/payment_service.dart';
import 'package:eachat/app/data/services/profile_payment_service.dart';
import 'package:eachat/app/data/services/profile_service.dart';
import 'package:eachat/app/data/provider/auth_provider.dart';
import 'package:eachat/app/data/provider/category_provider.dart';
import 'package:eachat/app/data/provider/otp_provider.dart';
import 'package:eachat/app/data/provider/product_provider.dart';
import 'package:eachat/app/data/services/auth_service.dart';
import 'package:eachat/app/data/services/category_service.dart';
import 'package:eachat/app/data/services/otp_service.dart';
import 'package:eachat/app/data/services/profile_setting_service.dart';
import 'package:eachat/app/data/services/shop_token_service.dart';
import 'package:eachat/app/data/services/subscription_service.dart';
import 'package:eachat/app/data/services/user_preference_service.dart';
import 'package:eachat/app/data/services/app_lifecycle_service.dart';
import 'package:eachat/app/data/services/localization_service.dart';
import 'package:eachat/app/utils/theme/app_wrapper.dart';
import 'package:eachat/app/data/services/hive_service.dart';
import 'package:eachat/app/data/services/home_cache_service.dart';
import 'package:eachat/app/data/services/rejected_documents_service.dart';
import 'package:eachat/app/modules/offline/controllers/offline_controller.dart';
import 'package:eachat/firebase_options.dart';

import 'package:permission_handler/permission_handler.dart';
import 'package:eachat/app/data/services/notification_service.dart';
import 'package:eachat/app/data/storage/temp_storage_service.dart';
import 'package:eachat/app/data/services/location_service.dart';
import 'package:eachat/app/data/provider/location_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'app/data/provider/product_provider_paginated.dart';
import 'app/routes/app_pages.dart';

// import 'dart:async';

// Fonction pour vérifier s'il y a un état OTP persistant critique
Future<Map<String, dynamic>?> checkCriticalOtpState() async {
  try {
    final prefs = await SharedPreferences.getInstance();

    // Clés pour l'état OTP persistant
    const String persistentOtpKey = 'persistent_otp_values';
    const String persistentPhoneKey = 'persistent_otp_phone';
    const String persistentTimestampKey = 'persistent_otp_timestamp';

    final otpValues = prefs.getStringList(persistentOtpKey);
    final phoneNumber = prefs.getString(persistentPhoneKey);
    final timestamp = prefs.getInt(persistentTimestampKey);

    if (otpValues != null && phoneNumber != null && timestamp != null) {
      // Vérifier que l'état n'est pas trop ancien (15 minutes max pour la récupération d'urgence)
      final age = DateTime.now().millisecondsSinceEpoch - timestamp;
      const maxRecoveryAge = 900000; // 15 minutes

      if (age <= maxRecoveryAge) {
        if (kDebugMode) {
          print('🚨 Critical OTP state found - redirecting to OTP');
        }

        return {
          'phone_number': phoneNumber,
          'otpValues': otpValues,
          'fromCrash':
              true, // Flag pour indiquer que c'est une récupération de crash
        };
      } else {
        // État trop ancien, nettoyer
        await Future.wait([
          prefs.remove(persistentOtpKey),
          prefs.remove(persistentPhoneKey),
          prefs.remove(persistentTimestampKey),
        ]);

        if (kDebugMode) {
          print('🧹 Expired OTP state cleaned');
        }
      }
    }

    return null;
  } catch (e) {
    if (kDebugMode) {
      print('❌ Error checking critical OTP state: $e');
    }
    return null;
  }
}

class DeepLinkHandler {
  // Instance unique (singleton)
  static final DeepLinkHandler _instance = DeepLinkHandler._internal();
  factory DeepLinkHandler() => _instance;
  DeepLinkHandler._internal();

  // AppLinks instance
  late AppLinks _appLinks;

  // Stream pour écouter les deep links entrants
  StreamSubscription<Uri>? _linkSubscription;
  bool _isInitialized = false;

  // Initialisation du gestionnaire de deep links
  Future<void> initDeepLinks() async {
    if (_isInitialized) return;
    _isInitialized = true;

    // Initialiser AppLinks
    _appLinks = AppLinks();

    // Vérifier si l'application a été ouverte via un deep link
    try {
      final initialLink = await _appLinks.getInitialLink();
      if (initialLink != null) {
        _handleLink(initialLink.toString()); // Convertir Uri en String
      }
    } on PlatformException catch (e) {
      debugPrint('Error getting initial deep link: $e');
    }

    // Configuration de l'écouteur pour les liens entrants lorsque l'app est déjà ouverte
    _linkSubscription = _appLinks.uriLinkStream.listen((Uri uri) {
      _handleLink(uri.toString()); // Convertir Uri en String
    }, onError: (error) {
      debugPrint('Error listening to deep links: $error');
    });

    debugPrint('✅ Deep link handler initialized');
  }

  // Gérer le lien entrant
  void _handleLink(String link) {
    debugPrint('🔗 Received deep link: $link');

    // Vérifier si c'est un lien de boutique
    if (_isShopLink(link)) {
      _handleShopLink(link);
    }
    // Ajouter d'autres types de liens au besoin
  }

  // Vérifier si c'est un lien de boutique
  bool _isShopLink(String link) {
    return link.contains('eachat://shop/');
  }

  void _handleShopLink(String link) async {
    try {
      // Extraire le token sécurisé du lien
      final shopToken = link.split('eachat://shop/').last.split('/').first;

      debugPrint('🔑 Extracted shop token: $shopToken');

      // Résoudre le token en ID utilisateur via le service
      final shopTokenService = Get.find<ShopTokenService>();
      final userId = await shopTokenService.resolveToken(shopToken);

      if (userId != null) {
        debugPrint('🔍 Resolved token to user ID: $userId');

        // Naviguer vers le profil OtherProfile au lieu de Profile
        Get.toNamed(Routes.OTHERPROFILE, arguments: {'user_id': userId});
      } else {
        debugPrint('❌ Could not resolve shop token');
        _showInvalidLinkError();
      }
    } catch (e) {
      debugPrint('❌ Error processing shop deep link: $e');
      _showInvalidLinkError();
    }
  }

  // Afficher une erreur en cas de lien invalide
  void _showInvalidLinkError() {
    Get.snackbar(
      'Lien invalide',
      'Ce lien de boutique n\'est plus valide ou a expiré.',
      backgroundColor: Colors.red,
      colorText: Colors.white,
      duration: const Duration(seconds: 3),
    );
  }

  // Alternative : Obtenir le dernier lien reçu
  Future<String?> getLatestLink() async {
    try {
      final uri = await _appLinks.getLatestLink();
      return uri?.toString(); // Convertir Uri? en String?
    } catch (e) {
      debugPrint('Error getting latest link: $e');
      return null;
    }
  }

  // Ne pas oublier de disposer l'abonnement
  void dispose() {
    _linkSubscription?.cancel();
    _linkSubscription = null;
    _isInitialized = false;
  }
}

class InitialBindings extends Bindings {
  @override
  void dependencies() {
    if (kDebugMode) {
      print('🚀 InitialBindings: Démarrage de l\'initialisation des services');
    }

    // 🔥 ÉTAPE 1: Services critiques uniquement
    Get.put(TempStorageService(), permanent: true);
    Get.put(EventBusService(), permanent: true);
    Get.put(AppLifecycleService(), permanent: true);

    Get.put(OfflineController(), permanent: true);
    Get.put(MaintenanceService(), permanent: true);

    Get.put(WebSocketService(), permanent: true);

    // Services d'authentification (critiques)
    Get.put(AuthProvider(), permanent: true);
    Get.put(AuthService(), permanent: true);

    // Service de gestion des produits (critique)
    Get.put(ProductProviderPaginated(), permanent: true);

    // Services de localisation en lazy loading
    Get.lazyPut(() => LocationProvider(), fenix: true);
    Get.lazyPut(() => LocationService(), fenix: true);

    if (kDebugMode) {
      print('✅ InitialBindings: Services critiques initialisés');
    }

    if (kDebugMode) {
      print('✅ InitialBindings: MessageService initialisé (WebSocket prêt)');
    }
    if (kDebugMode) {
      print(
          '✅ InitialBindings: Services de messagerie intelligente initialisés');
    }

    if (kDebugMode) {
      print('✅ InitialBindings: MessageProvider initialisé');
    }

    // 🔥 ÉTAPE 2: Providers en lazy loading
    Get.lazyPut(() => ProfileProvider(), fenix: true);
    Get.lazyPut(() => CategoryProvider(), fenix: true);
    Get.lazyPut(() => OtpProvider(), fenix: true);
    Get.lazyPut(() => ProductProvider(), fenix: true);
    Get.lazyPut(() => WishlistProvider(), fenix: true);
    Get.lazyPut(() => ProfilePaymentProvider(), fenix: true);
    Get.lazyPut(() => PaymentProvider(), fenix: true);
    Get.lazyPut(() => NotificationProvider(), fenix: true);
    Get.lazyPut(() => ProfileSettingProvider(), fenix: true);
    Get.lazyPut(() => ShopTokenProvider(), fenix: true);
    Get.lazyPut(() => PackageProvider(), fenix: true);

    if (kDebugMode) {
      print('✅ InitialBindings: Providers initialisés');
    }

    // 🔥 ÉTAPE 3: Services en lazy loading
    Get.lazyPut(() => ProfileService(), fenix: true);
    Get.lazyPut(() => CategoryService(), fenix: true);
    Get.lazyPut(() => OtpService(), fenix: true);
    Get.lazyPut(() => NotificationService(), fenix: true);
    Get.lazyPut(() => ProfileSettingService(), fenix: true);
    Get.lazyPut(() => UserPreferenceService(), fenix: true);
    Get.lazyPut(() => CNIVerificationService(), fenix: true);
    Get.lazyPut(() => RejectedDocumentsService(), fenix: true);

    // Google Auth Service (critique si utilisé au login)
    Get.put(GoogleAuthService(), permanent: true);

    // Initialiser ConnectivityService de manière synchrone d'abord
    final connectivityService = ConnectivityService();
    Get.put(connectivityService, permanent: true);

    // Puis l'initialiser de manière asynchrone
    Get.putAsync<ConnectivityService>(
      () async {
        await connectivityService.init();
        return connectivityService;
      },
      permanent: true,
    );

    Get.lazyPut(() => ProductByCatService(), fenix: true);
    Get.lazyPut(() => ProfilePaymentService(), fenix: true);
    Get.lazyPut(() => PaymentService(), fenix: true);
    Get.lazyPut(() => SubscriptionService(), fenix: true);

    if (kDebugMode) {
      print('✅ InitialBindings: Services métiers initialisés');
    }

    // 🔥 ÉTAPE 4: FCM Service (critique pour les notifications)
    Get.putAsync<FCMService>(
      () async {
        if (kDebugMode) {
          print('🔔 InitialBindings: Initialisation FCM service...');
        }
        final fcmService = FCMService();
        return await fcmService.init();
      },
      permanent: true,
    ).then((service) {
      if (kDebugMode) {
        print(
            '✅ InitialBindings: FCM service initialized. Token available: ${service.fcmToken != null}');
      }

      // If user is logged in, try to register token
      if (Get.find<TempStorageService>().isUserLoggedIn()) {
        service.registerUserToken().then((success) {
          if (kDebugMode) {
            print(
                '🔔 InitialBindings: Auto FCM token registration attempt: ${success ? "succeeded" : "failed"}');
          }
        });
      }
    });

    // 🔥 ÉTAPE 5: Services optionnels en lazy loading
    Get.lazyPut(() => CommentService(), fenix: true);
    Get.lazyPut(() => CommentProvider(commentService: Get.find()), fenix: true);
    Get.lazyPut(() => ImageSearchService(), fenix: true);
    Get.lazyPut(() => ShopTokenService(), fenix: true);
    Get.lazyPut(() => PackageService(), fenix: true);

    // Service de localisation
    Get.put(LocalizationService(), permanent: true);

    // 🔥 ÉTAPE 6: Services de cache pour optimisation de performance
    Get.put(HiveService(), permanent: true);
    Get.put(HomeCacheService(), permanent: true);

    if (kDebugMode) {
      print('✅ InitialBindings: Services de cache initialisés');
      print('✅ InitialBindings: Tous les services initialisés avec succès');
      print(
          '🔌 InitialBindings: WebSocket global sera géré par MainController');
    }

    // ⚡️ Ajoute ici ton ApiProvider ⚡️
    Get.put(ApiProvider(), permanent: true);
  }
}

void main() async {
  try {
    WidgetsFlutterBinding.ensureInitialized();

    // Initialiser EasyLocalization
    await EasyLocalization.ensureInitialized();

    // Initialiser Firebase avant tout
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );

    await GetStorage.init();

    // Initialize Hive for caching
    await HiveService.initHive();

    // Request notification permissions
    await Permission.notification.request();

    // Initialize TempStorageService before anything else
    final storageService = Get.put(TempStorageService(), permanent: true);

    // Load saved language preference
    final savedLanguage = storageService.getLanguagePreference();
    Locale startLocale = const Locale('fr'); // default
    if (savedLanguage == 'English') {
      startLocale = const Locale('en');
    }

    // 🚨 PRIORITÉ 1: Vérifier s'il y a un état OTP critique à récupérer
    final criticalOtpState = await checkCriticalOtpState();
    String initialRoute;
    Map<String, dynamic>? initialArguments;

    if (criticalOtpState != null) {
      // État OTP critique trouvé → redirection directe vers OTP
      initialRoute = Routes.OTP;
      initialArguments = criticalOtpState;

      if (kDebugMode) {
        print('🚨 Critical OTP recovery: redirecting directly to OTP page');
      }
    } else if (storageService.hasIncompleteRegistration()) {
      // Vérifier s'il y a une inscription incomplète
      final currentStep = storageService.getRegistrationStep();
      switch (currentStep) {
        case 'register':
          initialRoute = Routes.REGISTER;
          break;
        case 'step1':
          initialRoute = Routes.REGISTERSTEP1;
          break;
        case 'step2':
          initialRoute = Routes.REGISTERSTEP2;
          break;
        default:
          initialRoute = Routes.REGISTERSTEP1; // Par défaut, étape 1
      }
      if (kDebugMode) {
        print(
            '📍 Inscription incomplète détectée. Reprise à l\'étape: $currentStep');
      }
    } else {
      // Logique normale
      initialRoute =
          storageService.hasStoredData() ? AppPages.MAIN : AppPages.SPLASH;
    }

    if (kDebugMode) {
      print('Services initialized successfully');
      print('Initial route: $initialRoute');
    }

    // Stocker les arguments pour la récupération critique si nécessaire
    if (initialArguments != null) {
      Get.put(initialArguments, tag: 'initialOtpArgs');
    }

    runApp(
      EasyLocalization(
        supportedLocales: const [Locale('fr'), Locale('en')],
        path: 'assets/translations',
        fallbackLocale: const Locale('fr'),
        startLocale: startLocale,
        child: Builder(
          builder: (BuildContext context) => AppWrapper(
            initialRoute: initialRoute,
            getPages: AppPages.routes,
            initialBinding: InitialBindings(),
            localizationsDelegates: context.localizationDelegates,
            supportedLocales: context.supportedLocales,
            locale: context.locale,
          ),
        ),
      ),
    );
  } catch (e) {
    if (kDebugMode) {
      print('Error during initialization: $e');
    }
    runApp(
      EasyLocalization(
        supportedLocales: const [Locale('fr', 'FR'), Locale('en', 'US')],
        path: 'assets/translations',
        fallbackLocale: const Locale('fr'),
        startLocale: const Locale('fr', 'FR'),
        child: Builder(
          builder: (BuildContext context) => GetMaterialApp(
            debugShowCheckedModeBanner: false,
            title: "eachat",
            initialRoute: AppPages.SPLASH,
            getPages: AppPages.routes,
            initialBinding: InitialBindings(),
            localizationsDelegates: context.localizationDelegates,
            supportedLocales: context.supportedLocales,
            locale: context.locale,
          ),
        ),
      ),
    );
  }
}
