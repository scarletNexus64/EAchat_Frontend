// main_controller.dart
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart' hide Trans;
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:eachat/app/data/models/ngoma_user.dart';
import 'package:eachat/app/data/services/event_bus_service.dart'; // Importer le service d'événements
import 'package:eachat/app/data/services/maintenance_service.dart';
import 'package:eachat/app/data/services/profile_check_service.dart';
import 'package:eachat/app/data/services/connectivity_service.dart';
import 'package:eachat/app/data/services/rejected_documents_service.dart';
import 'package:eachat/app/data/models/rejected_documents_model.dart';
import 'package:eachat/app/modules/explorer/controllers/explorer_controller.dart';
import 'package:eachat/app/modules/index/controllers/home_controller.dart';
import 'package:eachat/app/modules/map/controllers/map_controller.dart';
import 'package:eachat/app/routes/app_pages.dart';

import '../../../data/storage/temp_storage_service.dart';

class MainController extends GetxController with GetTickerProviderStateMixin {
  final currentIndex = 0.obs;
  final isOffline = false.obs;

  late final MaintenanceService _maintenanceService;
  late final ProfileCheckService _profileCheckService;
  late final ConnectivityService _connectivityService;
  late final RejectedDocumentsService _rejectedDocumentsService;

  final _tempStorage = Get.find<TempStorageService>();

  // Variable pour éviter le rechargement à la première initialisation
  bool _isFirstLoad = true;

  @override
  void onInit() {
    super.onInit();

    // Vérifier si une page initiale a été spécifiée via les arguments
    final arguments = Get.arguments;
    if (arguments != null && arguments is Map<String, dynamic>) {
      // Support pour 'initialPage' et 'selectedIndex'
      final initialPage =
          arguments['initialPage'] ?? arguments['selectedIndex'];
      if (initialPage != null &&
          initialPage is int &&
          initialPage >= 0 &&
          initialPage <= 3) {
        currentIndex.value = initialPage;
        if (kDebugMode) {
          print('📱 MainController: Navigation vers l\'onglet $initialPage');
        }
      }
    }

    // Initialiser EventBusService s'il n'est pas déjà enregistré
    if (!Get.isRegistered<EventBusService>()) {
      Get.put(EventBusService(), permanent: true);
    }
    _maintenanceService = Get.find<MaintenanceService>();

    // Initialiser ProfileCheckService s'il n'est pas déjà enregistré
    if (!Get.isRegistered<ProfileCheckService>()) {
      Get.put(ProfileCheckService(), permanent: true);
    }
    _profileCheckService = Get.find<ProfileCheckService>();

    // Initialiser ConnectivityService s'il n'est pas déjà enregistré
    if (!Get.isRegistered<ConnectivityService>()) {
      Get.putAsync<ConnectivityService>(() async {
        final service = ConnectivityService();
        await service.init();
        return service;
      }, permanent: true);
    }
    _connectivityService = Get.find<ConnectivityService>();

    // Initialiser RejectedDocumentsService s'il n'est pas déjà enregistré
    if (!Get.isRegistered<RejectedDocumentsService>()) {
      Get.put(RejectedDocumentsService(), permanent: true);
    }
    _rejectedDocumentsService = Get.find<RejectedDocumentsService>();

    // Écouter les changements de connexion
    ever(_connectivityService.isConnected, (bool connected) {
      if (kDebugMode) {
        print('📡 MainController: Connexion changée - $connected');
      }
      isOffline.value = !connected;
    });

    // Initialiser l'état offline
    isOffline.value = !_connectivityService.isConnected.value;

    // Vérifier le mode maintenance au démarrage
    _checkMaintenanceOnStart();

    // Vérifier les documents rejetés au démarrage
    _checkRejectedDocumentsOnStart();
  }

  User? getCurentUser() {
    return _tempStorage.getCurrentUser();
  }

  Future<void> _checkMaintenanceOnStart() async {
    try {
      if (kDebugMode) {
        print('🔧 MainController: Vérification maintenance au démarrage...');
      }

      final isMaintenanceActive =
          await _maintenanceService.isMaintenanceModeActive(useCache: false);

      if (isMaintenanceActive) {
        if (kDebugMode) {
          print(
              '🔧 MainController: Maintenance active au démarrage - redirection');
        }

        // Récupérer les informations de maintenance
        final maintenanceInfo =
            await _maintenanceService.checkMaintenanceStatus();

        // Naviguer vers la page de maintenance avec les infos
        Get.offAllNamed(Routes.MAINTENANCE, arguments: maintenanceInfo);
      }
    } catch (e) {
      if (kDebugMode) {
        print(
            '❌ MainController: Erreur vérification maintenance au démarrage: $e');
      }
    }
  }

  Future<void> _checkRejectedDocumentsOnStart() async {
    try {
      final currentUser = getCurentUser();
      if (currentUser == null || currentUser.id == null) {
        if (kDebugMode) {
          print(
              '⚠️ MainController: Aucun utilisateur connecté pour vérifier les documents rejetés');
        }
        return;
      }

      if (kDebugMode) {
        print(
            '📄 MainController: Vérification des documents rejetés au démarrage...');
      }

      final rejectedDocs = await _rejectedDocumentsService
          .checkRejectedDocuments(currentUser.id!);

      if (rejectedDocs != null && rejectedDocs.totalRejected > 0) {
        if (kDebugMode) {
          print(
              '📄 MainController: ${rejectedDocs.totalRejected} documents rejetés trouvés - affichage popup');
        }

        // Afficher la popup avec les documents rejetés
        _showRejectedDocumentsDialog(rejectedDocs);
      } else {
        if (kDebugMode) {
          print('✅ MainController: Aucun document rejeté trouvé');
        }
      }
    } catch (e) {
      if (kDebugMode) {
        print(
            '❌ MainController: Erreur vérification documents rejetés au démarrage: $e');
      }
    }
  }

  // Method to change page with reload logic
  void changePage(int index) {
    // Si c'est le premier chargement, ne pas recharger les données
    bool shouldReload = !_isFirstLoad;

    // Si on revient sur la même page, forcer le rechargement
    if (currentIndex.value == index && !_isFirstLoad) {
      shouldReload = true;
    }

    // Mettre à jour l'index
    currentIndex.value = index;

    // Après le premier changement, désactiver le flag de premier chargement
    if (_isFirstLoad) {
      _isFirstLoad = false;
      return; // Ne pas recharger au premier chargement
    }

    // Si on doit recharger, procéder au rechargement des catégories
    if (shouldReload) {
      _reloadCurrentTabData(index);
    }
  }

  // Méthode spécifique pour naviguer vers le profil
  void navigateToProfile() {
    if (kDebugMode) {
      print('🚀 MainController: Navigation vers le profil (index 3)');
    }
    changePage(3);
  }

  // Méthode pour recharger les données de l'onglet actuel
  void _reloadCurrentTabData(int index) {
    if (kDebugMode) {
      print(
          '🔄 MainController: Rechargement des données pour l\'onglet $index');
    }

    switch (index) {
      case 0: // Home
        if (Get.isRegistered<HomeController>()) {
          final homeController = Get.find<HomeController>();
          homeController.loadUserCategories(isRefresh: true);
          if (kDebugMode) {
            print('🔄 Catégories rechargées pour Home');
          }
        }
        break;

      case 1: // Explorer
        if (Get.isRegistered<ExplorerController>()) {
          final explorerController = Get.find<ExplorerController>();
          explorerController.loadUserCategories();
          if (kDebugMode) {
            print('🔄 Catégories rechargées pour Explorer');
          }
        }
        break;

      case 2: // Map
        if (Get.isRegistered<NgomaMapController>()) {
          final mapController = Get.find<NgomaMapController>();
          mapController.loadCategories();
          if (kDebugMode) {
            print('🔄 Catégories rechargées pour Map');
          }
        }
        break;

      // Pour le cas du profil, probablement pas besoin de recharger les catégories
      case 3: // Profile
        // Pas besoin de recharger les catégories pour le profil
        break;
    }
  }

  Future<bool> checkMaintenanceBeforePost() async {
    try {
      if (kDebugMode) {
        print('🔧 MainController: Vérification maintenance avant POST...');
      }

      final isMaintenanceActive =
          await _maintenanceService.isMaintenanceModeActive(useCache: false);

      if (isMaintenanceActive) {
        if (kDebugMode) {
          print(
              '🔧 MainController: Maintenance active - redirection vers page maintenance');
        }

        // Récupérer les informations de maintenance
        final maintenanceInfo =
            await _maintenanceService.checkMaintenanceStatus();

        // Naviguer vers la page de maintenance avec les infos
        Get.toNamed(Routes.MAINTENANCE, arguments: maintenanceInfo);
        return false; // Bloquer la navigation vers POST
      }

      return true; // Autoriser la navigation vers POST
    } catch (e) {
      if (kDebugMode) {
        print('❌ MainController: Erreur vérification maintenance: $e');
      }
      // En cas d'erreur, autoriser la navigation (fail-safe)
      return true;
    }
  }

  Future<bool> checkPhoneNumberBeforePost() async {
    try {
      final tempStorage = Get.find<TempStorageService>();
      final currentUser = tempStorage.getCurrentUser();

      if (currentUser == null) {
        if (kDebugMode) {
          print('❌ MainController: Aucun utilisateur connecté');
        }
        Get.toNamed(Routes.LOGIN);
        return false;
      }

      final hasPhoneLocally = currentUser.mobileNumber.isNotEmpty;

      if (!hasPhoneLocally) {
        if (kDebugMode) {
          print('❌ MainController: Pas de numéro en local');
        }
        _showPhoneNumberRequiredDialog();
        return false;
      }

      return true;
    } catch (e) {
      if (kDebugMode) {
        print('❌ MainController: Erreur critique: $e');
      }
      _showPhoneNumberRequiredDialog();
      return false;
    }
  }

  void _showPhoneNumberRequiredDialog() {
    Get.dialog(
      Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Colors.grey[900],
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF25D366).withValues(alpha: 0.2),
                blurRadius: 15,
                spreadRadius: 5,
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Icône WhatsApp avec animation d'onde
              Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  color: const Color(0xFF25D366).withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    // Cercles animés pour effet d'onde
                    for (int i = 0; i < 3; i++)
                      TweenAnimationBuilder<double>(
                        tween: Tween(begin: 0.0, end: 1.0),
                        duration: Duration(milliseconds: 1500 + (i * 300)),
                        curve: Curves.easeOutQuart,
                        builder: (context, value, child) {
                          return Opacity(
                            opacity: (1.0 - value).clamp(0.0, 1.0),
                            child: Transform.scale(
                              scale: 0.5 + (value * 0.5),
                              child: Container(
                                width: 80,
                                height: 80,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: const Color(0xFF25D366)
                                        .withValues(alpha: 0.5),
                                    width: 2,
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    // Icône WhatsApp au centre
                    SvgPicture.asset(
                      'assets/icons/whatsapp.svg',
                      width: 36,
                      height: 36,
                      colorFilter: const ColorFilter.mode(
                        Color(0xFF25D366),
                        BlendMode.srcIn,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Message
              Text(
                'phone_number_required_message'.tr(),
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.grey[400],
                  fontSize: 16,
                ),
              ),
              const SizedBox(height: 24),

              // Bouton principal - Ajouter numéro
              ElevatedButton(
                onPressed: () {
                  Get.back();
                  Get.toNamed(Routes.PROFILESETTING);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF25D366),
                  foregroundColor: Colors.white,
                  minimumSize: const Size(double.infinity, 50),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 0,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SvgPicture.asset(
                      'assets/icons/whatsapp.svg',
                      width: 20,
                      height: 20,
                      colorFilter: const ColorFilter.mode(
                        Colors.white,
                        BlendMode.srcIn,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'add_phone_number'.tr(),
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // Bouton secondaire - Fermer
              OutlinedButton(
                onPressed: () => Get.back(),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.grey[400],
                  minimumSize: const Size(double.infinity, 50),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  side: BorderSide(
                    color: Colors.grey[700]!,
                    width: 1,
                  ),
                ),
                child: Text(
                  'close'.tr(),
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      barrierDismissible: false,
    );
  }

  void _showRejectedDocumentsDialog(RejectedDocumentsResponse rejectedDocs) {
    Get.dialog(
      Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
        child: Container(
          width: double.infinity,
          constraints: const BoxConstraints(
            maxWidth: 400,
            maxHeight: 600,
          ),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                const Color(0xFF0D1117),
                const Color(0xFF151B23).withValues(alpha: 0.95),
              ],
            ),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: const Color(0xFFAB13DA).withValues(alpha: 0.3),
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFFAB13DA).withValues(alpha: 0.15),
                blurRadius: 24,
                spreadRadius: 0,
                offset: const Offset(0, 8),
              ),
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.4),
                blurRadius: 32,
                spreadRadius: 0,
                offset: const Offset(0, 16),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Header avec dégradé
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        const Color(0xFFAB13DA).withValues(alpha: 0.1),
                        const Color(0xFFEF475E).withValues(alpha: 0.05),
                      ],
                    ),
                  ),
                  child: Column(
                    children: [
                      // Icône avec animation de pulsation
                      Container(
                        width: 80,
                        height: 80,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              const Color(0xFFAB13DA).withValues(alpha: 0.2),
                              const Color(0xFFEF475E).withValues(alpha: 0.1),
                            ],
                          ),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color:
                                const Color(0xFFAB13DA).withValues(alpha: 0.3),
                            width: 2,
                          ),
                        ),
                        child: const Icon(
                          Icons.description_outlined,
                          color: Color(0xFFAB13DA),
                          size: 36,
                        ),
                      ),
                      const SizedBox(height: 20),

                      // Titre principal
                      Text(
                        'post_view.rejected_documents'.tr(),
                        style: TextStyle(
                          color: Color(0xFFF5FCF9),
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          fontFamily: 'Poppins',
                        ),
                      ),
                      const SizedBox(height: 8),

                      // Message principal
                      Text(
                        'post_view.rejected_documents_message'.tr(namedArgs: {
                          'count': rejectedDocs.totalRejected.toString(),
                          'plural':
                              rejectedDocs.totalRejected > 1 ? 'other' : 'one'
                        }),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: const Color(0xFFF5FCF9).withValues(alpha: 0.7),
                          fontSize: 16,
                          fontFamily: 'Poppins',
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),

                // Corps du dialogue
                Flexible(
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Liste des documents rejetés
                        Container(
                          constraints: const BoxConstraints(maxHeight: 240),
                          child: SingleChildScrollView(
                            physics: const BouncingScrollPhysics(),
                            child: Column(
                              children: rejectedDocs.rejectedDocuments
                                  .take(4)
                                  .map((doc) => Container(
                                        margin:
                                            const EdgeInsets.only(bottom: 12),
                                        padding: const EdgeInsets.all(16),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFF151B23)
                                              .withValues(alpha: 0.8),
                                          borderRadius:
                                              BorderRadius.circular(16),
                                          border: Border.all(
                                            color: const Color(0xFFAB13DA)
                                                .withValues(alpha: 0.1),
                                            width: 1,
                                          ),
                                        ),
                                        child: Row(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Container(
                                              padding: const EdgeInsets.all(8),
                                              decoration: BoxDecoration(
                                                gradient: LinearGradient(
                                                  colors: [
                                                    const Color(0xFFAB13DA)
                                                        .withValues(alpha: 0.2),
                                                    const Color(0xFFEF475E)
                                                        .withValues(alpha: 0.1),
                                                  ],
                                                ),
                                                borderRadius:
                                                    BorderRadius.circular(8),
                                              ),
                                              child: Icon(
                                                Icons.warning_amber_rounded,
                                                color: const Color(0xFFEF475E),
                                                size: 20,
                                              ),
                                            ),
                                            const SizedBox(width: 12),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    doc.documentType,
                                                    style: const TextStyle(
                                                      color: Color(0xFFF5FCF9),
                                                      fontSize: 14,
                                                      fontWeight:
                                                          FontWeight.w600,
                                                      fontFamily: 'Poppins',
                                                    ),
                                                  ),
                                                  const SizedBox(height: 4),
                                                  Text(
                                                    doc.rejectionReason,
                                                    style: TextStyle(
                                                      color: const Color(
                                                              0xFFF5FCF9)
                                                          .withValues(
                                                              alpha: 0.6),
                                                      fontSize: 13,
                                                      fontFamily: 'Poppins',
                                                      height: 1.3,
                                                    ),
                                                    maxLines: 2,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ],
                                        ),
                                      ))
                                  .toList(),
                            ),
                          ),
                        ),

                        if (rejectedDocs.totalRejected > 4) ...[
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 8),
                            decoration: BoxDecoration(
                              color: const Color(0xFFAB13DA)
                                  .withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              '+${rejectedDocs.totalRejected - 4} autre${rejectedDocs.totalRejected - 4 > 1 ? 's' : ''} document${rejectedDocs.totalRejected - 4 > 1 ? 's' : ''}',
                              style: TextStyle(
                                color: const Color(0xFFAB13DA),
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                fontFamily: 'Poppins',
                              ),
                            ),
                          ),
                        ],

                        const SizedBox(height: 32),

                        // Boutons d'action
                        Column(
                          children: [
                            // Bouton principal "Resoumettre"
                            SizedBox(
                              width: double.infinity,
                              height: 56,
                              child: ElevatedButton(
                                onPressed: () {
                                  Get.back();
                                  Get.toNamed(Routes.PROFILESETTING);
                                },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.transparent,
                                  foregroundColor: Colors.white,
                                  shadowColor: Colors.transparent,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  padding: EdgeInsets.zero,
                                ),
                                child: Ink(
                                  decoration: BoxDecoration(
                                    gradient: const LinearGradient(
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                      colors: [
                                        Color(0xFFAB13DA),
                                        Color(0xFFEF475E),
                                      ],
                                    ),
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  child: Container(
                                    alignment: Alignment.center,
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Icon(
                                          Icons.refresh_rounded,
                                          color: Colors.white,
                                          size: 20,
                                        ),
                                        SizedBox(width: 8),
                                        Text(
                                          'post_view.resubmit_documents'.tr(),
                                          style: TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.w600,
                                            fontFamily: 'Poppins',
                                            color: Colors.white,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),

                            // Bouton secondaire "Plus tard"
                            SizedBox(
                              width: double.infinity,
                              height: 48,
                              child: OutlinedButton(
                                onPressed: () => Get.back(),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: const Color(0xFFF5FCF9)
                                      .withValues(alpha: 0.7),
                                  side: BorderSide(
                                    color: const Color(0xFFAB13DA)
                                        .withValues(alpha: 0.3),
                                    width: 1.5,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                ),
                                child: Text(
                                  'later'.tr(),
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w500,
                                    fontFamily: 'Poppins',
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
              ],
            ),
          ),
        ),
      ),
      barrierDismissible: true,
      barrierColor: Colors.black.withValues(alpha: 0.7),
    );
  }
}
