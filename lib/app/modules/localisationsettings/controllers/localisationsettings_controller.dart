import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart' hide Trans;
import 'package:easy_localization/easy_localization.dart';
import 'package:eachat/app/data/core/api_constants.dart';
import 'package:eachat/app/data/models/ngoma_location.dart';
import 'package:eachat/app/data/provider/location_provider.dart';
import 'package:eachat/app/data/storage/temp_storage_service.dart';
import 'package:http/http.dart' as http;
import 'package:eachat/app/modules/localisationsettings/views/locationDeletionBottomSheet.dart';
import 'package:eachat/app/routes/app_pages.dart';
import 'package:eachat/app/utils/theme/app_theme_system.dart';

class LocalisationsettingsController extends GetxController {
  final LocationProvider _locationProvider = Get.find();
  final _tempStorage = Get.find<TempStorageService>();

  final defaultLocation = Rx<Location?>(null);
  final additionalLocations = <Location>[].obs;
  final isAccountCertified = false.obs;
  final availableLocations = <Location>[].obs;
  final isLoading = true.obs;

  // Variables pour gérer les dialogues
  final _dialogsOpen = false.obs;

  // Timeout pour éviter les chargements infinis
  final int _loadingTimeoutSeconds = 10;

  @override
  void onInit() {
    super.onInit();
    _initializeData();
  }

  @override
  void onClose() {
    // S'assurer que tous les dialogues sont fermés lors de la destruction du contrôleur
    _dismissAllDialogs();
    super.onClose();
  }

  Future<void> _initializeData() async {
    isLoading.value = true;

    try {
      // Utiliser un Future.wait avec timeout pour éviter les opérations bloquantes
      await Future.wait([
        loadCertificationStatus(),
        loadUserLocations(),
      ]).timeout(Duration(seconds: _loadingTimeoutSeconds), onTimeout: () {
        throw TimeoutException("Chargement interrompu (timeout)");
      });
    } catch (e) {
      print("⚠️ Erreur d'initialisation: $e");

      // S'assurer que les listes ne sont pas nulles même en cas d'erreur
      if (availableLocations.isEmpty) {
        availableLocations.assignAll([]);
      }
      if (additionalLocations.isEmpty) {
        additionalLocations.assignAll([]);
      }

      // Afficher un message d'erreur seulement si l'écran est toujours visible
      if (Get.isDialogOpen != true) {
        Get.snackbar(
          'error'.tr(),
          'loading_interrupted_retry'.tr(),
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.red.withValues(alpha: 0.8),
          colorText: Colors.white,
          duration: Duration(seconds: 3),
        );
      }
    } finally {
      // Toujours désactiver l'indicateur de chargement
      isLoading.value = false;
    }
  }

  Future<void> loadCertificationStatus() async {
    try {
      final token = _tempStorage.getAuthToken();
      final userId = _tempStorage.getUserId();

      if (token == null || userId == null) {
        isAccountCertified.value = false;
        return;
      }

      // Utiliser le endpoint profilePayment pour récupérer les abonnements
      final response = await http.get(
        Uri.parse('${ApiConstants.profilePayment}$userId/'),
        headers: {
          'Authorization': token,
          'Accept': 'application/json',
        },
      ).timeout(Duration(seconds: 8)); // Ajouter un timeout

      if (response.statusCode == 200) {
        final Map<String, dynamic> responseData = jsonDecode(response.body);

        // Vérifier si l'utilisateur a des abonnements
        if (responseData.containsKey('subscriptions') &&
            responseData['subscriptions'] is List &&
            responseData['subscriptions'].isNotEmpty) {
          // Vérifier chaque abonnement pour une certification
          bool hasCertification = false;

          for (var subscription in responseData['subscriptions']) {
            // Vérifier si l'abonnement a un package
            if (subscription.containsKey('package') &&
                subscription['package'] != null) {
              final package = subscription['package'];

              // Vérifier si le package a une certification
              if ((package.containsKey('is_certif_eco') &&
                      package['is_certif_eco'] == true) ||
                  (package.containsKey('is_certif_vip') &&
                      package['is_certif_vip'] == true) ||
                  (package.containsKey('is_certif_classic') &&
                      package['is_certif_classic'] == true)) {
                // Vérifier si l'abonnement n'est pas expiré ou gelé
                if (!(subscription['is_expired'] == true ||
                    subscription['is_freezed'] == true)) {
                  hasCertification = true;
                  break;
                }
              }
            }
          }
          isAccountCertified.value = hasCertification;
          print("✅ Certification status loaded: ${isAccountCertified.value}");
        } else {
          isAccountCertified.value = false;
          print("❌ No subscriptions found or invalid format");
        }
      } else {
        isAccountCertified.value = false;
        print("❌ Error loading certification status: ${response.statusCode}");
      }
    } catch (e) {
      print("❌ Exception dans loadCertificationStatus: $e");
      isAccountCertified.value = false;
    }
  }

  // Méthode pour fermer tous les dialogues ouverts
  void _dismissAllDialogs() {
    if (Get.isDialogOpen ?? false) {
      Get.back(closeOverlays: true);
    }
  }

  // Méthode pour afficher un dialogue de chargement de manière sécurisée
  void _showLoadingDialog() {
    if (_dialogsOpen.value) return; // Éviter les dialogues multiples

    _dialogsOpen.value = true;
    Get.dialog(
      WillPopScope(
        onWillPop: () async =>
            false, // Empêcher la fermeture en appuyant sur "retour"
        child: Dialog(
          backgroundColor: Colors.transparent,
          elevation: 0,
          child: Container(
            padding: EdgeInsets.all(16),
            decoration: BoxDecoration(
                color: Colors.grey[850],
                borderRadius: BorderRadius.circular(12)),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(
                  valueColor: AlwaysStoppedAnimation<Color>(
                      AppThemeSystem.primaryColor),
                ),
                SizedBox(height: 16),
                Text(
                  'loading'.tr(),
                  style: TextStyle(color: Colors.white),
                )
              ],
            ),
          ),
        ),
      ),
      barrierDismissible: false,
    );
  }

  // Méthode pour fermer le dialogue de chargement de manière sécurisée
  void _hideLoadingDialog() {
    if (_dialogsOpen.value && (Get.isDialogOpen ?? false)) {
      Get.back();
      _dialogsOpen.value = false;
    }
  }

  Future<void> loadUserLocations() async {
    try {
      final userId = _tempStorage.getUserId();
      if (userId == null) {
        print("❌ UserId est null");
        return;
      }

      print("User ID: $userId");
      final response = await _locationProvider.getUserLocations(userId);

      if (response.statusCode == 200) {
        final jsonData = response.body;

        if (jsonData is List) {
          // Convertir les données JSON en objets Location
          List<Location> locations =
              jsonData.map((json) => Location.fromJson(json)).toList();

          // Si aucune localisation n'existe, initialiser les listes vides
          if (locations.isEmpty) {
            availableLocations.clear();
            additionalLocations.clear();
            defaultLocation.value = null;
            return;
          }

          // Vérifier si une localisation par défaut existe
          Location? locDefault =
              locations.firstWhereOrNull((loc) => loc.isDefault);

          // Si aucune localisation n'est définie comme défaut, définir la première comme défaut
          if (locDefault == null && locations.isNotEmpty) {
            // Mettre à jour la première localisation pour la définir comme défaut
            await updateDefaultLocation(locations.first);

            // Recharger pour obtenir les données mises à jour
            final updatedResponse =
                await _locationProvider.getUserLocations(userId);
            if (updatedResponse.statusCode == 200) {
              final updatedJsonData = updatedResponse.body;
              if (updatedJsonData is List) {
                locations = updatedJsonData
                    .map((json) => Location.fromJson(json))
                    .toList();
                locDefault = locations.firstWhereOrNull((loc) => loc.isDefault);
              }
            }
          }

          // Filtrer les localisations additionnelles (non par défaut)
          // final additionalLocs =
          //     locations.where((loc) => !loc.isDefault).toList();

          // Mettre à jour les variables observables de manière sécurisée
          WidgetsBinding.instance.addPostFrameCallback((_) {
            availableLocations.assignAll(locations);
            defaultLocation.value = locDefault;
            additionalLocations.assignAll(locations);
          });

          print(
              "✅ Locations chargées: ${locations.length}, défaut: ${locDefault?.name ?? 'Aucune'}");
        }
      } else {
        print("❌ Erreur dans loadUserLocations: ${response.statusCode}");
        throw "Erreur de chargement des localisations (${response.statusCode})";
      }
    } catch (e) {
      print("❌ Exception dans loadUserLocations: $e");
      // Ne pas propager l'exception pour éviter de bloquer l'initialisation
    }
  }

  Future<void> updateDefaultLocation(Location newLocation) async {
    // Vérification de sécurité: s'assurer que la location existe
    if (newLocation.id == null) {
      Get.snackbar(
        'error'.tr(),
        'cannot_update_location_without_id'.tr(),
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red.withValues(alpha: 0.8),
        colorText: Colors.white,
      );
      return;
    }

    // Afficher l'indicateur de chargement
    _showLoadingDialog();

    try {
      final response = await _locationProvider.updateLocation(
        locationId: newLocation.id!,
        name: newLocation.name,
        latitude: newLocation.latitude,
        longitude: newLocation.longitude,
        isDefault: true,
      );

      // Fermer le dialogue de chargement
      _hideLoadingDialog();

      if (response.statusCode == 200) {
        // Recharger les données complètes pour s'assurer que tout est cohérent
        await loadUserLocations();

        Get.snackbar(
          'success'.tr(),
          'default_location_updated'.tr(),
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.green.withValues(alpha: 0.8),
          colorText: Colors.white,
        );
      } else {
        throw "Erreur serveur ${response.statusCode}";
      }
    } catch (e) {
      // S'assurer que le dialogue de chargement est fermé
      _hideLoadingDialog();

      Get.snackbar(
        'error'.tr(),
        'cannot_update_location'.tr(namedArgs: {'error': e.toString()}),
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red.withValues(alpha: 0.8),
        colorText: Colors.white,
      );
    }
  }

  Future<void> addNewLocation() async {
    // Vérifier la certification
    if (!isAccountCertified.value) {
      showCertificationRequired();
      return;
    }

    // Ouvrir la carte pour sélectionner un nouvel emplacement
    final result = await Get.toNamed(Routes.MAPDECISION);

    if (result != null && result is Map<String, dynamic>) {
      // Afficher l'indicateur de chargement
      _showLoadingDialog();

      try {
        final userId = _tempStorage.getUserId();
        if (userId == null) throw "ID utilisateur non disponible";

        // Préparer les données pour l'API
        final data = {
          'name': result['name'] ?? 'Nouvel emplacement',
          'latitude': result['latitude'],
          'longitude': result['longitude'],
          'user_id': userId,
          'default':
              false // IMPORTANT: toujours false pour les nouvelles localisations
        };

        // Appel API pour ajouter la localisation
        final response = await _locationProvider.addLocation(data);

        // Fermer le dialogue de chargement
        _hideLoadingDialog();

        if (response.statusCode == 201) {
          // Recharger les données au lieu de manipuler les variables localement
          await loadUserLocations();

          Get.snackbar(
            'success'.tr(),
            'new_location_added'.tr(),
            snackPosition: SnackPosition.BOTTOM,
            backgroundColor: Colors.green.withValues(alpha: 0.8),
            colorText: Colors.white,
          );
        } else if (response.statusCode == 403) {
          // Gestion spécifique de l'erreur de limite
          String errorMessage = 'limit_reached'.tr();

          try {
            final responseData = jsonDecode(response.body);
            if (responseData is Map && responseData.containsKey('error')) {
              errorMessage = responseData['error'].toString();
            }
          } catch (_) {
            // Si le décodage échoue, garder le message par défaut
          }

          throw errorMessage;
        } else {
          throw "Erreur serveur ${response.statusCode}";
        }
      } catch (e) {
        // S'assurer que le dialogue de chargement est fermé
        _hideLoadingDialog();

        Get.snackbar(
          'error'.tr(),
          'cannot_add_location'.tr(),
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.red.withValues(alpha: 0.8),
          colorText: Colors.white,
        );
      }
    }
  }

  Future<void> editLocation(Location location) async {
    // Vérifier la certification
    if (!isAccountCertified.value) {
      showCertificationRequired();
      return;
    }

    // Ouvrir la carte avec les coordonnées actuelles
    final result = await Get.toNamed(Routes.MAPDECISION, arguments: {
      'initialPosition': {
        'latitude': location.latitude,
        'longitude': location.longitude,
        'name': location.name
      }
    });

    if (result != null && result is Map<String, dynamic>) {
      // Afficher l'indicateur de chargement
      _showLoadingDialog();

      try {
        // IMPORTANT: Conserver le statut par défaut lors de la mise à jour
        final isDefault = location.isDefault;

        // Mettre à jour la localisation
        final response = await _locationProvider.updateLocation(
          locationId: location.id!,
          name: result['name'] ?? location.name,
          latitude: result['latitude'],
          longitude: result['longitude'],
          isDefault: isDefault, // Conserver le statut par défaut
        );

        // Fermer le dialogue de chargement
        _hideLoadingDialog();

        if (response.statusCode == 200) {
          // Recharger les données complètes
          await loadUserLocations();

          Get.snackbar(
            'success'.tr(),
            'location_updated'.tr(),
            snackPosition: SnackPosition.BOTTOM,
            backgroundColor: Colors.green.withValues(alpha: 0.8),
            colorText: Colors.white,
          );
        } else {
          throw "Erreur serveur ${response.statusCode}";
        }
      } catch (e) {
        // S'assurer que le dialogue de chargement est fermé
        _hideLoadingDialog();

        Get.snackbar(
          'error'.tr(),
          'cannot_update_location'.tr(namedArgs: {'error': e.toString()}),
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.red.withValues(alpha: 0.8),
          colorText: Colors.white,
        );
      }
    }
  }

  Future<void> removeLocation(int index) async {
    if (kDebugMode) {
      print(
          '🗑️ Tentative de suppression de la localisation à l\'index $index');
    }

    if (index < 0 || index >= availableLocations.length) {
      if (kDebugMode) {
        print('❌ Index invalide: $index');
      }
      return;
    }

    final locationToRemove = availableLocations[index];

    if (kDebugMode) {
      print(
          '📍 Localisation à supprimer: ${locationToRemove.name} (ID: ${locationToRemove.id})');
      print('📍 Est par défaut: ${locationToRemove.isDefault}');
    }

    // Vérifier si c'est la seule localisation
    if (availableLocations.length <= 1) {
      Get.snackbar(
        'action_impossible'.tr(),
        'must_keep_one_location'.tr(),
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red.withOpacity(0.8),
        colorText: Colors.white,
      );
      return;
    }

    // Vérification STRICTE: Bloquer la suppression d'une localisation par défaut
    if (locationToRemove.isDefault) {
      Get.snackbar(
        'action_impossible'.tr(),
        'cannot_delete_default_location'.tr(),
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red.withOpacity(0.8),
        colorText: Colors.white,
        duration: const Duration(seconds: 5),
      );
      return;
    }

    // Afficher le BottomSheet de sélection
    await Get.bottomSheet(
      LocationDeletionBottomSheet(
        locationToDelete: locationToRemove,
        availableLocations: availableLocations,
        onConfirmDelete: (int? newLocationId) async {
          if (kDebugMode) {
            print(
                '🔄 Confirmation de suppression avec nouvelle location ID: $newLocationId');
          }

          // Afficher le loader
          Get.dialog(
            const Center(
              child: CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(Colors.green),
              ),
            ),
            barrierDismissible: false,
          );

          try {
            // Construire l'URL avec le paramètre new_location_id si fourni
            String deleteUrl =
                '${ApiConstants.baseUrl}/locations/${locationToRemove.id}/';
            if (newLocationId != null) {
              deleteUrl += '?new_location_id=$newLocationId';
            }

            if (kDebugMode) {
              print('🔗 URL de suppression: $deleteUrl');
            }

            final response = await _locationProvider.deleteLocationWithTransfer(
              locationToRemove.id!,
              newLocationId,
            );

            Get.back(); // Fermer le loader

            if (response.statusCode == 200) {
              if (kDebugMode) {
                print('✅ Localisation supprimée avec succès');
                final responseData = response.body;
                if (responseData is Map) {
                  print(
                      '📦 Produits déplacés: ${responseData['products_moved'] ?? 0}');
                  print(
                      '🗑️ Produits supprimés: ${responseData['products_deleted'] ?? 0}');
                }
              }

              // Retirer de la liste
              availableLocations.removeAt(index);

              // Message de succès avec détails
              String message = 'location_deleted_successfully'.tr();
              if (response.body is Map) {
                final productsMovedCount = response.body['products_moved'] ?? 0;
                final productsDeletedCount =
                    response.body['products_deleted'] ?? 0;

                if (productsMovedCount > 0) {
                  message +=
                      '\n${'products_transferred'.tr()}: $productsMovedCount';
                } else if (productsDeletedCount > 0) {
                  message +=
                      '\n${'products_deleted'.tr()}: $productsDeletedCount';
                }
              }

              Get.snackbar(
                'success'.tr(),
                message,
                snackPosition: SnackPosition.BOTTOM,
                backgroundColor: Colors.green.withOpacity(0.8),
                colorText: Colors.white,
                duration: const Duration(seconds: 4),
              );

              // Recharger les localisations
              await loadUserLocations();
            } else {
              if (kDebugMode) {
                print(
                    '❌ Erreur lors de la suppression: ${response.statusCode}');
                print('📄 Réponse: ${response.body}');
              }

              String errorMessage = 'error_deleting_location'.tr();
              if (response.body is Map && response.body['error'] != null) {
                errorMessage = response.body['error'];
              }

              Get.snackbar(
                'error'.tr(),
                errorMessage,
                snackPosition: SnackPosition.BOTTOM,
                backgroundColor: Colors.red.withOpacity(0.8),
                colorText: Colors.white,
              );
            }
          } catch (e) {
            Get.back(); // Fermer le loader
            if (kDebugMode) {
              print('❌ Exception lors de la suppression: $e');
            }
            Get.snackbar(
              'error'.tr(),
              'error_deleting_location'.tr(),
              snackPosition: SnackPosition.BOTTOM,
              backgroundColor: Colors.red.withOpacity(0.8),
              colorText: Colors.white,
            );
          }
        },
      ),
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      enableDrag: true,
    );
  }

  void showCertificationRequired() {
    // Vérifier qu'aucun dialogue n'est déjà ouvert
    if (Get.isDialogOpen ?? false) {
      Get.back(); // Fermer le dialogue précédent
    }

    Get.dialog(
      Builder(
        builder: (context) => AlertDialog(
          backgroundColor: context.surfaceColor,
          shape: RoundedRectangleBorder(
            borderRadius: context.borderRadius(BorderRadiusType.large),
          ),
          title: Column(
            children: [
              Icon(Icons.verified_outlined,
                  color: AppThemeSystem.warningColor, size: 48),
              SizedBox(height: context.elementSpacing),
              Text(
                'post_view.account_not_certified'.tr(),
                style: context.h5.copyWith(
                    color: context.primaryTextColor,
                    fontWeight: FontWeight.bold),
                textAlign: TextAlign.center,
              ),
            ],
          ),
          content: Text(
            'post_view.certified_accounts_only_feature'.tr(),
            textAlign: TextAlign.center,
            style: context.body2.copyWith(color: context.secondaryTextColor),
          ),
          actions: [
            Center(
              child: Column(
                children: [
                  ElevatedButton(
                    onPressed: () {
                      Get.back();
                      Get.toNamed(Routes.PRICELIST,
                          arguments: {'section': 'certification'});
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppThemeSystem.warningColor,
                      shape: RoundedRectangleBorder(
                          borderRadius:
                              context.borderRadius(BorderRadiusType.medium)),
                      minimumSize: Size(200, context.buttonHeight),
                    ),
                    child: Text(
                      'post_view.certify_my_account'.tr(),
                      style: context.button.copyWith(
                          color: AppThemeSystem.blackColor,
                          fontWeight: FontWeight.bold),
                    ),
                  ),
                  TextButton(
                    onPressed: () => Get.back(),
                    child: Text(
                      'post_view.later'.tr(),
                      style: context.button
                          .copyWith(color: context.secondaryTextColor),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class TimeoutException implements Exception {
  final String message;
  TimeoutException(this.message);

  @override
  String toString() => message;
}
