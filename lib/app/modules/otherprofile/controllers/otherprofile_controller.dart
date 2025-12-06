import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart' hide Trans;
import 'package:easy_localization/easy_localization.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:eachat/app/data/core/api_constants.dart';
import 'package:eachat/app/data/models/ngoma_profile.dart';

import 'package:eachat/app/data/services/profile_service.dart';
import 'package:eachat/app/data/provider/location_provider.dart';
import 'package:eachat/app/modules/profile/views/profile_gallery_view.dart';
import 'package:eachat/app/data/services/comment_service.dart';
import 'package:eachat/app/data/provider/comment_provider.dart';
import 'package:eachat/app/data/models/ngoma_comment.dart' as cm;
import 'package:eachat/app/data/models/ngoma_user.dart';
import 'package:eachat/app/modules/profile/views/add_comment.dart';
import 'package:eachat/app/data/services/app_lifecycle_service.dart';

class OtherProfileController extends GetxController
    with GetTickerProviderStateMixin {
  // Services
  final ProfileService _profileService = Get.find();
  final CommentService _commentService = Get.find<CommentService>();
  final CommentProvider _commentProvider = Get.find<CommentProvider>();
  final LocationProvider _locationProvider = Get.find<LocationProvider>();
  late final AppLifecycleService _lifecycleService;

  // L'ID de l'utilisateur dont on veut voir le profil
  final int userId;

  OtherProfileController(this.userId);

  // Getters
  CommentProvider get commentProvider => _commentProvider;

  // TabController
  TabController? tabController;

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
  final location = ''.obs;
  final phoneNumber = ''.obs;

  // Certification flags
  final hasCertification = false.obs;
  final hasActiveCertification = false.obs;
  final certificationType = 'classic'.obs; // 'classic', 'eco', 'vip'

  // Gallery management
  final allGalleryItems = <GalleryItem>[].obs;
  final filteredGalleryItems = <GalleryItem>[].obs;
  final selectedPackageIndex = 0.obs;

  // Rating system
  final rating = 0.obs;
  final comment = ''.obs;
  final isSubmittingReview = false.obs;

  // Comments
  final commentsLoading = false.obs;
  final userComments = <cm.Comment>[].obs;

  @override
  void onInit() {
    super.onInit();
    _lifecycleService = Get.find<AppLifecycleService>();
    _initTabController();
    loadUserProfile();
    _restoreStateIfNeeded();

    // Listen to changes in the CommentProvider's receivedComments
    ever(_commentProvider.receivedCommentsRx, (comments) {
      print(
          '📣 CommentProvider updated, we now have ${comments.length} comments');
      userComments.value = List<cm.Comment>.from(comments);
    });
  }

  Future<void> loadUserProfile() async {
    try {
      isLoading.value = true;
      hasError.value = false;
      errorMessage.value = '';

      // 1. Récupérer le profil de l'utilisateur
      final profileResponse = await _profileService.getOtherUserProfile(userId);

      if (profileResponse != null) {
        _updateProfileData(profileResponse);
      } else {
        hasError.value = true;
        errorMessage.value = 'otherprofile.error_loading_profile'.tr();
      }
    } catch (e) {
      hasError.value = true;
      errorMessage.value =
          'otherprofile.error_occurred'.tr(namedArgs: {'error': e.toString()});
      if (kDebugMode) {
        print('❌ Erreur chargement profil: $e');
      }
    } finally {
      isLoading.value = false;
    }
  }

  void _updateProfileData(ProfileResponse profile) {
    print('📦 Mise à jour du profil');

    // Données de base du profil
    username.value = profile.username;
    memberSince.value = profile.memberSince;
    postsCount.value = profile.postCount;
    bio.value = profile.bio;
    profileImage.value = profile.profileImage;
    packages.value = profile.packages;
    phoneNumber.value = profile.mobileNumber;

    // LOCALISATION: Gestion améliorée avec logs détaillés
    if (profile.location != null) {
      print('📍 Location data presente: ${profile.location}');

      // Try to extract location from profile data
      _extractLocationFromProfileData(profile.location!);
    } else {
      // If location is missing from profile, fetch it separately
      print('📍 Aucune donnée de localisation trouvée dans le profil');
      location.value = 'loading'.tr();

      // Load location as a fallback
      _loadUserLocationFallback();
    }

    // Vérification des certifications
    hasCertification.value = profile.packages.any((pkg) =>
        pkg.name.toLowerCase().contains("certification") ||
        pkg.name.toLowerCase().contains("certif"));

    certificationType.value = _determineCertificationType(profile.packages);

    // Vérifier les certifications actives dans les souscriptions
    checkUserCertification(profile);

    _initTabController();
    _updateGallery(profile);

    // Charger les commentaires du profil
    loadComments(userId);
  }

  // Helper method to extract location from profile data
  void _extractLocationFromProfileData(Map<String, dynamic> locationData) {
    // Cas 1: Format attendu: {'name': 'Nom de ville'}
    if (locationData.containsKey('name')) {
      location.value = locationData['name'] ?? 'Emplacement inconnu';
      print('📍 1. Localisation récupérée du champ name: ${location.value}');
    }
    // Cas 2: Format alternatif: {'city': 'Nom de ville'}
    else if (locationData.containsKey('city')) {
      location.value = locationData['city'] ?? 'Emplacement inconnu';
      print('📍 2. Localisation récupérée du champ city: ${location.value}');
    }
    // Cas 3: Format simple: {'Nom de ville'}
    else if (locationData is String) {
      location.value = locationData as String;
      print('📍 3. Localisation récupérée directement: ${location.value}');
    }
    // Cas 4: Autre format non reconnu
    else {
      // Essayer de trouver une clé qui pourrait contenir la localisation
      final possibleKeys = ['location', 'address', 'place', 'region', 'town'];
      bool found = false;

      for (final key in possibleKeys) {
        if (locationData.containsKey(key) && locationData[key] is String) {
          location.value = locationData[key];
          print(
              '📍 4. Localisation récupérée du champ $key: ${location.value}');
          found = true;
          break;
        }
      }

      if (!found) {
        // Dernier recours: utiliser la première valeur string dans l'objet
        for (final entry in locationData.entries) {
          if (entry.value is String && entry.value.toString().isNotEmpty) {
            location.value = entry.value;
            print(
                '📍 5. Localisation récupérée de la clé ${entry.key}: ${location.value}');
            found = true;
            break;
          }
        }

        if (!found) {
          location.value = 'loading'.tr();
          print('📍 6. Aucun format reconnu dans les données: $locationData');
          // Try the fallback method as well
          _loadUserLocationFallback();
        }
      }
    }
  }

  // Fallback method to load location data from the LocationProvider
  Future<void> _loadUserLocationFallback() async {
    try {
      print(
          '📍 Tentative de récupération des localisations via LocationProvider');
      final response = await _locationProvider.getUserLocations(userId);

      if (response.statusCode == 200 &&
          response.body is List &&
          response.body.isNotEmpty) {
        final locations = List<Map<String, dynamic>>.from(response.body);

        // Try to find a default location
        final defaultLocation = locations.firstWhere(
          (loc) => loc['default'] == true,
          orElse: () => locations.first,
        );

        location.value = defaultLocation['name'] ?? 'unknown_neighborhood'.tr();
        print(
            '📍 Localisation récupérée de getUserLocations: ${location.value}');
      } else {
        // If no locations from API, try to get current location as last resort
        final currentLocation = await _locationProvider.getCurrentLocation();

        if (currentLocation != null && !currentLocation.containsKey('error')) {
          location.value = currentLocation['name'] ?? 'current_position'.tr();
          print('📍 Utilisation de la position actuelle: ${location.value}');
        } else {
          location.value = 'unknown_neighborhood'.tr();
          print('📍 Aucune localisation trouvée');
        }
      }
    } catch (e) {
      location.value = 'otherprofile.location_unavailable'.tr();
      if (kDebugMode) {
        print('❌ Erreur lors du chargement de la localisation: $e');
      }
    }
  }

  String _determineCertificationType(List<UserPackage> packages) {
    for (var pkg in packages) {
      String name = pkg.name.toLowerCase();
      if (name.contains("classic")) return 'classic';
      if (name.contains("eco")) return 'eco';
      if (name.contains("vip")) return 'vip';
    }
    return 'classic'; // Par défaut
  }

  // Méthode pour vérifier les certifications actives
  Future<void> checkUserCertification(ProfileResponse profile) async {
    try {
      if (kDebugMode) {
        print(
            '🔍 Vérification des certifications pour l\'utilisateur ${profile.username}');
        print('📦 Nombre de souscriptions: ${profile.subscriptions.length}');
        print('📦 Nombre de packages: ${profile.packages.length}');
      }

      // Rechercher une souscription de certification active
      if (profile.subscriptions.isNotEmpty) {
        // Parcourir les souscriptions pour trouver une certification active
        for (var sub in profile.subscriptions) {
          final subInfo = sub.subscriptionInfo;

          if (kDebugMode) {
            print('🔍 Souscription ID: ${subInfo.id}');
            print('  - Expirée: ${subInfo.isExpired}');
            print('  - Gelée: ${subInfo.isFreezed}');
            print('  - Package: ${subInfo.package?.name ?? 'null'}');
          }

          // Ignorer les souscriptions expirées ou gelées
          if (subInfo.isExpired || subInfo.isFreezed) {
            if (kDebugMode) {
              print('  ❌ Souscription ignorée (expirée ou gelée)');
            }
            continue;
          }

          // Vérifier si c'est une certification
          final package = subInfo.package;
          if (package != null) {
            if (kDebugMode) {
              print('  🔍 Vérification du package: ${package.name}');
            }

            // Vérifier les attributs de certification
            if (package.name.toLowerCase().contains('certif')) {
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

      // Vérifier aussi dans les packages directement
      if (kDebugMode) {
        print('🔍 Vérification dans les packages directement...');
        for (var pkg in profile.packages) {
          print('  - Package: ${pkg.name}');
          if (pkg.name.toLowerCase().contains('certif')) {
            print('  ✅ Package de certification trouvé: ${pkg.name}');
            hasActiveCertification.value = true;
            return;
          }
        }
      }

      // Si on arrive ici, aucune certification active n'a été trouvée
      hasActiveCertification.value = false;
      if (kDebugMode) {
        print('❌ Aucune certification active trouvée');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur lors de la vérification de certification: $e');
      }
      hasActiveCertification.value = false;
    }
  }

  void _initTabController() {
    final newLength = packages.length + 1;
    print('📦 Création de $newLength onglets');

    if (tabController != null) {
      tabController?.dispose();
    }

    tabController = TabController(
      length: newLength,
      vsync: this,
      initialIndex: selectedPackageIndex.value,
    );

    tabController?.addListener(_handleTabSelection);
  }

  void _handleTabSelection() {
    if (tabController != null && !tabController!.indexIsChanging) {
      setSelectedPackage(tabController!.index);
    }
  }

  void _updateGallery(ProfileResponse profile) {
    // Commencer avec une liste vide
    allGalleryItems.clear();

    // Ajouter les éléments de galerie du profil
    if (profile.gallery.isNotEmpty) {
      print('🖼️ Ajout de ${profile.gallery.length} éléments depuis le profil');

      // Corriger les URLs d'images si nécessaire
      for (var item in profile.gallery) {
        for (var image in item.images) {
          if (!image.imageUrl.startsWith('http')) {
            image.imageUrl = '${ApiConstants.mediaBaseUrl}${image.imageUrl}';
          }
        }
      }

      allGalleryItems.addAll(profile.gallery);
    } else {
      print('⚠️ Aucun élément de galerie trouvé dans le profil');
    }

    print('🖼️ Galerie initialisée: ${allGalleryItems.length} items');

    // Filtrer la galerie selon l'onglet sélectionné
    filterGallery();
  }

  void filterGallery() {
    if (selectedPackageIndex.value == 0) {
      // Onglet "Tous" - afficher tous les items
      filteredGalleryItems.value = allGalleryItems;
      print('🔍 Affichage de tous les items: ${filteredGalleryItems.length}');
      return;
    }

    // Récupérer le package sélectionné
    final selectedPackage = packages[selectedPackageIndex.value - 1];
    final selectedSubscriptionId = selectedPackage.subscriptionId;

    print(
        '🔍 Filtrage par package: ${selectedPackage.name}, ID: ${selectedPackage.packageId}, SubscriptionID: $selectedSubscriptionId');

    // Filtrer selon le package ou la souscription sélectionnée
    filteredGalleryItems.value = allGalleryItems.where((item) {
      // D'abord vérifier par ID de souscription si disponible
      if (item.subscriptionId != null && selectedSubscriptionId > 0) {
        return item.subscriptionId == selectedSubscriptionId;
      }
      // Sinon, utiliser l'ancienne méthode de filtrage par package
      return item.hasPackage(selectedPackage.packageId);
    }).toList();

    print(
        '🔍 Items filtrés pour ${selectedPackage.name}: ${filteredGalleryItems.length}');
  }

  void setSelectedPackage(int index) {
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

  // Méthode pour charger les commentaires d'un utilisateur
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

  // Méthode pour ouvrir la bottom sheet d'ajout de commentaire
  void showAddCommentBottomSheet(User receiver) {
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

  // Méthodes pour la gestion des commentaires et notes - moved to after _saveCurrentState

  Future<void> submitReview() async {
    if (rating.value == 0) {
      Get.snackbar(
        'error'.tr(),
        'otherprofile.please_add_rating'.tr(),
        backgroundColor: Colors.red,
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM,
      );
      return;
    }

    try {
      isSubmittingReview.value = true;

      if (kDebugMode) {
        print(
            'Envoi de la review: ${rating.value} étoiles, commentaire: ${comment.value}');
      }

      // Appel à l'API pour soumettre le commentaire
      await _commentService.submitComment(
        receiverId: userId,
        content: comment.value,
        rating: rating.value,
      );

      // Réinitialiser les valeurs
      rating.value = 0;
      comment.value = '';

      // Clear saved state after successful submission
      clearSavedCommentState();

      // Rafraîchir les commentaires après ajout
      await loadComments(userId);

      Get.back();

      // Afficher un message de succès
      Get.snackbar(
        'success'.tr(),
        'otherprofile.review_sent_success'.tr(),
        backgroundColor: Colors.green,
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM,
      );
    } catch (e) {
      Get.snackbar(
        'error'.tr(),
        'otherprofile.error_sending_review'
            .tr(namedArgs: {'error': e.toString()}),
        backgroundColor: Colors.red,
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM,
      );

      if (kDebugMode) {
        print('❌ Erreur lors de l\'envoi du commentaire: $e');
      }
    } finally {
      isSubmittingReview.value = false;
    }
  }

  Future<void> openWhatsApp() async {
    // Save state before WhatsApp redirection
    _saveCurrentState();

    if (phoneNumber.value.isEmpty) {
      Get.snackbar(
        'error'.tr(),
        'otherprofile.phone_not_available'.tr(),
        backgroundColor: Colors.red,
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM,
      );
      return;
    }

    try {
      // Format the phone number - remove any spaces, dashes, or special characters
      String formattedNumber =
          phoneNumber.value.replaceAll(RegExp(r'[^\d+]'), '');

      // Ensure the number starts with a '+' for international format
      if (!formattedNumber.startsWith('+')) {
        // Assuming Cameroon country code if no country code is present
        if (formattedNumber.startsWith('0')) {
          formattedNumber = '+237${formattedNumber.substring(1)}';
        } else if (!formattedNumber.startsWith('237')) {
          formattedNumber = '+237$formattedNumber';
        } else if (formattedNumber.startsWith('237')) {
          formattedNumber = '+$formattedNumber';
        }
      }

      // Create WhatsApp URL
      final whatsappUrl = Uri.parse('https://wa.me/$formattedNumber');

      if (await canLaunchUrl(whatsappUrl)) {
        await launchUrl(
          whatsappUrl,
          mode: LaunchMode.externalApplication,
        );
      } else {
        // Fallback to web WhatsApp
        final webWhatsappUrl =
            Uri.parse('https://web.whatsapp.com/send?phone=$formattedNumber');
        if (await canLaunchUrl(webWhatsappUrl)) {
          await launchUrl(
            webWhatsappUrl,
            mode: LaunchMode.externalApplication,
          );
        } else {
          Get.snackbar(
            'error'.tr(),
            'otherprofile.whatsapp_error'.tr(),
            backgroundColor: Colors.red,
            colorText: Colors.white,
            snackPosition: SnackPosition.BOTTOM,
          );
        }
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur lors de l\'ouverture de WhatsApp: $e');
      }
      Get.snackbar(
        'error'.tr(),
        'otherprofile.error_general'.tr(),
        backgroundColor: Colors.red,
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM,
      );
    }
  }

  Future<void> contactCall() async {
    // Save state before phone call
    _saveCurrentState();

    if (phoneNumber.value.isEmpty) {
      Get.snackbar(
        'error'.tr(),
        'otherprofile.phone_not_available'.tr(),
        backgroundColor: Colors.red,
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM,
      );
      return;
    }

    try {
      String formattedNumber = phoneNumber.value;

      // Format the phone number - remove any spaces, dashes, or special characters
      formattedNumber = formattedNumber
          .replaceAll(RegExp(r'\s+'), '')
          .replaceAll(RegExp(r'[()-]'), '');

      // Ensure the number starts with a '+' for international format
      if (!formattedNumber.startsWith('+')) {
        // Assuming Cameroon country code if no country code is present
        if (formattedNumber.startsWith('0')) {
          formattedNumber = '+237${formattedNumber.substring(1)}';
        } else if (!formattedNumber.startsWith('237')) {
          formattedNumber = '+237$formattedNumber';
        } else if (formattedNumber.startsWith('237')) {
          formattedNumber = '+$formattedNumber';
        }
      }

      // URL for phone call
      final telUrl = "tel:$formattedNumber";

      if (kDebugMode) {
        print('📞 Launching call with number: $formattedNumber');
      }

      // Check if the URL can be launched
      if (await canLaunchUrl(Uri.parse(telUrl))) {
        await launchUrl(Uri.parse(telUrl));
      } else {
        Get.snackbar(
          'error'.tr(),
          'otherprofile.call_contact_error'.tr(),
          backgroundColor: Colors.red,
          colorText: Colors.white,
          snackPosition: SnackPosition.BOTTOM,
          duration: const Duration(seconds: 3),
        );
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error launching call: $e');
      }
      Get.snackbar(
        'error'.tr(),
        'otherprofile.unable_to_call_user'.tr(),
        backgroundColor: Colors.red,
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM,
      );
    }
  }

  void _restoreStateIfNeeded() {
    try {
      if (_lifecycleService.hasRecentlySwitchedApps) {
        // Restore scroll position
        final savedScrollOffset =
            _lifecycleService.getState<double>('otherprofile_scroll_offset');
        if (savedScrollOffset != null) {
          // We'll need to scroll after the gallery is loaded
          Future.delayed(Duration(milliseconds: 500), () {
            // Find the first ScrollController in the widget tree and apply offset
            // This would be handled in the view layer, but we save the state here
          });
        }

        // Restore selected package index
        final savedPackageIndex = _lifecycleService
            .getState<int>('otherprofile_selected_package_index');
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
            _lifecycleService.getState<String>('otherprofile_comment_text');
        if (savedCommentText != null && savedCommentText.isNotEmpty) {
          comment.value = savedCommentText;
          print('📝 Restored comment text: $savedCommentText');
        }

        // Restore rating if any
        final savedRating =
            _lifecycleService.getState<int>('otherprofile_rating');
        if (savedRating != null && savedRating > 0) {
          rating.value = savedRating;
          print('⭐ Restored rating: $savedRating');
        }

        print('✅ OtherProfile state restored successfully');
      }
    } catch (e) {
      print('❌ Error restoring other profile state: $e');
    }
  }

  void _saveCurrentState() {
    try {
      // Save selected package index
      _lifecycleService.saveState(
          'otherprofile_selected_package_index', selectedPackageIndex.value);

      // Save comment text if any
      if (comment.value.isNotEmpty) {
        _lifecycleService.saveState('otherprofile_comment_text', comment.value);
      }

      // Save rating if any
      if (rating.value > 0) {
        _lifecycleService.saveState('otherprofile_rating', rating.value);
      }

      // Save current timestamp for state expiration
      _lifecycleService.saveState('otherprofile_state_timestamp',
          DateTime.now().millisecondsSinceEpoch);

      print('💾 OtherProfile state saved');
    } catch (e) {
      print('❌ Error saving other profile state: $e');
    }
  }

  // Save scroll position (to be called from the view)
  void saveScrollPosition(double offset) {
    _lifecycleService.saveState('otherprofile_scroll_offset', offset);
  }

  // Override setComment to also save state
  void setComment(String value) {
    comment.value = value;
    _lifecycleService.saveState('otherprofile_comment_text', value);
  }

  // Override setRating to also save state
  void setRating(int value) {
    rating.value = value;
    _lifecycleService.saveState('otherprofile_rating', value);
  }

  // Clear saved state when comment is submitted
  void clearSavedCommentState() {
    _lifecycleService.saveState('otherprofile_comment_text', null);
    _lifecycleService.saveState('otherprofile_rating', null);
  }

  @override
  void onClose() {
    _saveCurrentState();
    tabController?.dispose();
    super.onClose();
  }
}
