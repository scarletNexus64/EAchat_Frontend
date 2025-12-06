// lib/app/modules/profile/views/profile_view.dart

// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:get/get.dart' hide Trans;
import 'package:easy_localization/easy_localization.dart';
//import 'package:eachat/app/data/core/api_constants.dart';
import 'package:eachat/app/data/models/ngoma_profile.dart';
//import 'package:eachat/app/data/models/profile_models.dart';
import 'package:eachat/app/data/storage/temp_storage_service.dart';
import 'package:eachat/app/modules/profile/views/comments_bottom_sheet.dart';
import 'package:eachat/app/routes/app_pages.dart';
import 'package:eachat/app/utils/frozen_effect_widget.dart';
import 'package:eachat/app/utils/theme/app_theme_system.dart';
import '../controllers/profile_controller.dart';

class ProfileView extends GetView<ProfileController> {
  final int? profileId;

  const ProfileView({
    super.key,
    this.profileId,
  });

  @override
  Widget build(BuildContext context) {
    final bool isLoggedIn = Get.find<TempStorageService>().isUserLoggedIn();

    if (!isLoggedIn) {
      return Scaffold(
        backgroundColor: context.backgroundColor,
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: context.surfaceColor,
                ),
                child: Icon(
                  Icons.account_circle,
                  size: 80,
                  color: AppThemeSystem.primaryColor,
                ),
              ),
              const SizedBox(height: 24),
              Text(
                'profile.profile_unavailable'.tr(),
                style: context.h3.copyWith(
                  color: context.primaryTextColor,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              Padding(
                padding:
                    EdgeInsets.symmetric(horizontal: context.horizontalPadding),
                child: Text(
                  'profile.login_to_access_profile'.tr(),
                  textAlign: TextAlign.center,
                  style: context.body1.copyWith(
                    color: context.secondaryTextColor,
                  ),
                ),
              ),
              const SizedBox(height: 32),
              ElevatedButton(
                onPressed: () => Get.toNamed(Routes.LOGIN),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppThemeSystem.primaryColor,
                  foregroundColor: Colors.white,
                  padding: EdgeInsets.symmetric(
                    horizontal: context.horizontalPadding,
                    vertical: context.elementSpacing,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: context.borderRadius(BorderRadiusType.medium),
                  ),
                ),
                child: Text(
                  'sign_in'.tr(),
                  style: context.button.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              TextButton(
                onPressed: () => Get.toNamed(Routes.REGISTER),
                child: Text(
                  'create_account'.tr(),
                  style: context.button.copyWith(
                    color: AppThemeSystem.primaryColor,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Obx(() => PopScope(
          canPop: !controller.isSelectionMode.value,
          onPopInvoked: (didPop) {
            if (!didPop && controller.isSelectionMode.value) {
              controller.cancelSelectionMode();
            }
          },
          child: Scaffold(
            backgroundColor: context.backgroundColor,
            // Flouting Action Button pour afficher le menu d'options quand en mode sélection
            floatingActionButton: Obx(() => controller.isSelectionMode.value
                ? FloatingActionButton(
                    onPressed: () => controller.showProductOptions(context),
                    backgroundColor: AppThemeSystem.primaryColor,
                    child: Icon(Icons.more_vert, color: Colors.white),
                  )
                : SizedBox.shrink()),
            body: Obx(() {
              if (controller.isLoading.value &&
                  controller.allGalleryItems.isEmpty) {
                return Center(
                  child: CircularProgressIndicator(
                    color: AppThemeSystem.primaryColor,
                  ),
                );
              }

              if (controller.hasError.value) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        controller.errorMessage.value,
                        style: context.body1
                            .copyWith(color: context.primaryTextColor),
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: controller.refreshProfile,
                        child: Text('common.retry'.tr()),
                      ),
                    ],
                  ),
                );
              }

              return Stack(
                children: [
                  NestedScrollView(
                    headerSliverBuilder: (context, innerBoxIsScrolled) {
                      return [
                        _buildAppBar(context),
                        _buildProfileHeader(context),
                        _buildTabBar(),
                      ];
                    },
                    body: TabBarView(
                      controller: controller.tabController,
                      physics: const ClampingScrollPhysics(),
                      children: [
                        // Onglet "Tous" - affiche TOUS les items
                        Obx(() => _buildPhotoGrid(controller.allGalleryItems)),

                        // Un onglet pour chaque package avec ses propres items filtrés
                        ...controller.packages.map((package) {
                          return Obx(() {
                            // Filtrer directement ici pour ce package spécifique
                            final packageItems =
                                controller.allGalleryItems.where((item) {
                              if (item.subscriptionId != null &&
                                  package.subscriptionId > 0) {
                                return item.subscriptionId ==
                                    package.subscriptionId;
                              }
                              return item.hasPackage(package.packageId);
                            }).toList();

                            return _buildPhotoGrid(packageItems);
                          });
                        }),
                      ],
                    ),
                  ),

                  // Barre de sélection en haut quand le mode sélection est activé
                  if (controller.isSelectionMode.value)
                    Positioned(
                      top: 0,
                      left: 0,
                      right: 0,
                      child: Container(
                        color: context.surfaceColor,
                        padding: EdgeInsets.only(
                          top: MediaQuery.of(context).padding.top,
                          left: 16,
                          right: 16,
                          bottom: 16,
                        ),
                        child: Row(
                          children: [
                            IconButton(
                              icon: Icon(Icons.close,
                                  color: context.primaryTextColor),
                              onPressed: controller.cancelSelectionMode,
                            ),
                            SizedBox(width: 16),
                            Text(
                              controller.selectedGalleryItems.length == 1
                                  ? 'profile.selected_item'.tr()
                                  : 'profile.selected_items'.tr(namedArgs: {
                                      'count': controller
                                          .selectedGalleryItems.length
                                          .toString()
                                    }),
                              style: context.body1.copyWith(
                                color: context.primaryTextColor,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Spacer(),
                            IconButton(
                              icon: Icon(Icons.select_all,
                                  color: context.primaryTextColor),
                              onPressed: controller.selectAllVisibleProducts,
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              );
            }),
          ),
        ));
  }

  Widget _buildAppBar(BuildContext context) {
    return SliverAppBar(
      backgroundColor: context.backgroundColor,
      title: Text(
        'profile.my_profile'.tr(),
        style: context.h4.copyWith(color: context.primaryTextColor),
      ),
      centerTitle: true,
      floating: true,
      pinned: true,
      elevation: 0,
      leading: null,
      actions: [
        IconButton(
          key: const Key('profile_settings_button'),
          icon: Icon(Icons.settings, color: context.primaryTextColor),
          onPressed: () => Get.toNamed(Routes.SETTINGS),
        ),
      ],
    );
  }

  Widget _buildProfileHeader(BuildContext context) {
    return SliverToBoxAdapter(
      child: Container(
        padding: EdgeInsets.all(context.horizontalPadding),
        decoration: BoxDecoration(
          color: context.surfaceColor,
          borderRadius: BorderRadius.only(
            bottomLeft: Radius.circular(
                context.borderRadius(BorderRadiusType.large).topLeft.x),
            bottomRight: Radius.circular(
                context.borderRadius(BorderRadiusType.large).topRight.x),
          ),
        ),
        child: Column(
          children: [
            // En-tête de profil avec image, nom, et certification
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Photo de profil
                _buildProfileImage(context),
                const SizedBox(width: 16),
                // Informations du profil (avec badge de certification intégré)
                Expanded(
                  child: _buildProfileInfo(context),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _buildBioSection(context),
            const SizedBox(height: 16),
            _buildProfileActions(context),
          ],
        ),
      ),
    );
  }

  Widget _buildProfileImage(BuildContext context) {
    return GestureDetector(
      onTap: () {
        Get.toNamed(Routes.PROFILESETTING);
      },
      child: Stack(
        children: [
          Container(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: AppThemeSystem.primaryColor,
                width: 2,
              ),
            ),
            child: Obx(() => CircleAvatar(
                  radius: 40,
                  backgroundColor: context.surfaceColor,
                  backgroundImage: controller.profileImage.value.isNotEmpty
                      ? NetworkImage(controller.profileImage.value)
                      : AssetImage(
                          controller.getUserGender() == 'male'
                              ? 'assets/icons/default_male_profile.png'
                              : 'assets/icons/default_female_profile.png',
                        ) as ImageProvider,
                )),
          ),
          Positioned(
            bottom: 0,
            right: 0,
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: AppThemeSystem.primaryColor,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.add_a_photo,
                color: Colors.white,
                size: 16,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProfileInfo(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Nom d'utilisateur avec badge de certification si nécessaire
        GestureDetector(
          onTap: () => Get.toNamed(Routes.PROFILESETTING),
          child: Row(
            children: [
              Flexible(
                child: Obx(() => Text(
                      controller.username.value,
                      style: context.h4.copyWith(
                        color: context.primaryTextColor,
                        fontWeight: FontWeight.bold,
                      ),
                      overflow: TextOverflow.ellipsis,
                      maxLines: 1,
                    )),
              ),
              // Badge de certification
              Obx(() => controller.hasCertification.value
                  ? Padding(
                      padding: const EdgeInsets.only(left: 8.0),
                      child: Tooltip(
                        message: 'profile.certified_account'.tr(),
                        child: Icon(
                          Icons.verified,
                          color: _getCertificationColor(
                              controller.certificationType.value),
                          size: 22,
                        ),
                      ),
                    )
                  : const SizedBox.shrink()),
            ],
          ),
        ),
        const SizedBox(height: 4),
        // Date d'inscription
        Obx(() => Row(
              children: [
                Icon(Icons.access_time,
                    color: context.secondaryTextColor, size: 14),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    '${'profile.member_since'.tr()} ${controller.memberSince.value}',
                    style: context.caption
                        .copyWith(color: context.secondaryTextColor),
                    overflow: TextOverflow.ellipsis,
                    maxLines: 1,
                  ),
                ),
              ],
            )),
        const SizedBox(height: 8),
        // Statistiques (posts et localisation)
        Obx(() => GestureDetector(
              onTap: () => Get.toNamed(Routes.LOCALISATIONSETTINGS),
              child: Row(
                children: [
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: context.surfaceColor,
                        borderRadius:
                            context.borderRadius(BorderRadiusType.large),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.location_on,
                            color: context.secondaryTextColor,
                            size: 16,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              controller.location.value,
                              style: context.body2.copyWith(
                                color: context.secondaryTextColor,
                                fontWeight: FontWeight.w500,
                              ),
                              overflow: TextOverflow.ellipsis,
                              maxLines: 1,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            )),
      ],
    );
  }

  Color _getCertificationColor(String certificationType) {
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

  Widget _buildBioSection(BuildContext context) {
    return Obx(() => GestureDetector(
          onTap: () => Get.toNamed(Routes.PROFILESETTING),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: context.surfaceColor,
              borderRadius: context.borderRadius(BorderRadiusType.medium),
            ),
            child: Text(
              controller.bio.value,
              style: context.body1.copyWith(color: context.secondaryTextColor),
              maxLines: 5, // Limiter la hauteur pour les bios très longues
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ));
  }

  Widget _buildProfileActions(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: ElevatedButton(
            onPressed: () {
              _showReviewsBottomSheet(context);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppThemeSystem.primaryColor,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: context.borderRadius(BorderRadiusType.medium),
              ),
              padding: const EdgeInsets.symmetric(vertical: 12),
            ),
            child: Text('common.edit'.tr()),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: ElevatedButton(
            onPressed: () {
              Get.toNamed(Routes.PROFILVENDOR);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: context.surfaceColor,
              foregroundColor: context.primaryTextColor,
              shape: RoundedRectangleBorder(
                borderRadius: context.borderRadius(BorderRadiusType.medium),
                side: BorderSide(
                  color: AppThemeSystem.primaryColor.withValues(alpha: 0.3),
                  width: 1,
                ),
              ),
              padding: const EdgeInsets.symmetric(vertical: 12),
            ),
            child: Text('journal'.tr()),
          ),
        ),
      ],
    );
  }

// Dans profile_view.dart

  Widget _buildTabBar() {
    return SliverPersistentHeader(
      pinned: true,
      delegate: _SliverAppBarDelegate(
        TabBar(
          controller: controller.tabController,
          isScrollable: true,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          indicatorSize: TabBarIndicatorSize.label,
          indicatorPadding: EdgeInsets.zero,
          labelPadding: const EdgeInsets.symmetric(horizontal: 4),
          dividerColor: Colors.transparent,
          indicator: const BoxDecoration(
            color: Colors.transparent,
          ),
          onTap: controller.setSelectedPackage,
          tabs: [
            Builder(
              builder: (context) => _buildPackageTab(
                context,
                'common.all'.tr(),
                Icons.grid_on_rounded,
                false,
                0,
                controller.allGalleryItems.length,
              ),
            ),
            ...controller.packages.asMap().entries.map((entry) {
              final index = entry.key + 1;
              final package = entry.value;

              // Déterminer l'icône en fonction du type de package
              IconData icon = Icons.photo_library_outlined;
              bool isPremium = false;

              // Vérifier si c'est un package premium ou gratuit
              if (package.name == "Espace FREE") {
                icon = Icons.star_border;
              } else if (package.active) {
                // Pour les packages de stockage, utiliser une icône de stockage
                icon = Icons.storage;
                isPremium = package.storage > 0;
              }

              // Compter les éléments pour ce package
              final itemCount = controller.allGalleryItems.where((item) {
                // Vérifier par ID de souscription d'abord si disponible
                if (item.subscriptionId != null && package.subscriptionId > 0) {
                  return item.subscriptionId == package.subscriptionId;
                }
                // Sinon utiliser la méthode traditionnelle
                return item.hasPackage(package.packageId);
              }).length;

              return Builder(
                builder: (context) => _buildPackageTab(
                  context,
                  package.label ?? package.name,
                  icon,
                  isPremium,
                  index,
                  itemCount,
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildPackageTab(BuildContext context, String text, IconData icon,
      bool isPremium, int index, int itemCount) {
    return Obx(() {
      final isSelected = controller.selectedPackageIndex.value == index;
      return Tab(
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            gradient: isSelected
                ? LinearGradient(
                    colors: [
                      AppThemeSystem.primaryColor,
                      text == "Espace FREE"
                          ? Colors.green.withValues(alpha: 0.8)
                          : Colors.orange.withValues(alpha: 0.8),
                    ],
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                  )
                : null,
            color: isSelected
                ? null
                : (Theme.of(context).brightness == Brightness.dark
                    ? AppThemeSystem.grey800
                    : AppThemeSystem.grey200),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isSelected
                  ? Colors.transparent
                  : (Theme.of(context).brightness == Brightness.dark
                      ? AppThemeSystem.grey700
                      : AppThemeSystem.grey400),
              width: 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 16,
                color: isPremium
                    ? Colors.amber[400]
                    : (text == "Espace FREE" && !isSelected
                        ? Colors.green[300]
                        : (isSelected
                            ? Colors.white
                            : context.secondaryTextColor)),
              ),
              const SizedBox(width: 6),
              Text(
                '$text ($itemCount)',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                  color: isSelected ? Colors.white : context.secondaryTextColor,
                ),
              ),
            ],
          ),
        ),
      );
    });
  }

  Widget _buildPhotoGrid(List<GalleryItem> items) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 300),
      child: controller.selectedPackageIndex.value == 0
          ? GridView.builder(
              key: ValueKey('grid-${items.length}'),
              padding: const EdgeInsets.all(16),
              physics: const BouncingScrollPhysics(
                parent: AlwaysScrollableScrollPhysics(),
              ),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                childAspectRatio: 0.75,
                mainAxisSpacing: 16,
                crossAxisSpacing: 16,
              ),
              itemCount: controller.selectedPackageIndex.value == 0
                  ? items.length + 1
                  : items.length,
              itemBuilder: (context, index) {
                if (index == 0 && controller.selectedPackageIndex.value == 0) {
                  // Code existant pour le bouton "Ajouter"
                  return GestureDetector(
                    onTap: () => Get.toNamed(Routes.POST),
                    child: Container(
                      decoration: BoxDecoration(
                        color: context.surfaceColor,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: AppThemeSystem.primaryColor
                              .withValues(alpha: 0.5),
                          width: 2,
                          style: BorderStyle.solid,
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: AppThemeSystem.primaryColor
                                  .withValues(alpha: 0.1),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.add_photo_alternate_outlined,
                              size: 32,
                              color: AppThemeSystem.primaryColor,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'profile.add_post'.tr(),
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: AppThemeSystem.primaryColor,
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                final actualIndex = controller.selectedPackageIndex.value == 0
                    ? index - 1
                    : index;
                final item = items[actualIndex];
                final isItemFrozen = controller.isItemFrozen(item);
                final frozenBadgeText = controller.getFrozenBadgeText(item);

                return AnimatedBuilder(
                  animation: Tween<double>(begin: 0, end: 1).animate(
                    CurvedAnimation(
                      parent: const AlwaysStoppedAnimation(1),
                      curve: Interval(
                        (actualIndex / items.length) * 0.5,
                        ((actualIndex + 1) / items.length) * 0.5,
                        curve: Curves.easeOut,
                      ),
                    ),
                  ),
                  builder: (context, child) {
                    return TweenAnimationBuilder(
                      duration:
                          Duration(milliseconds: 300 + (actualIndex * 50)),
                      tween: Tween<double>(begin: 0.0, end: 1.0),
                      builder: (context, double value, child) {
                        return Transform.scale(
                          scale: value,
                          child: Opacity(
                            opacity: value,
                            child: GestureDetector(
                              onTap: () {
                                if (controller.isSelectionMode.value) {
                                  controller.toggleProductSelection(item);
                                } else {
                                  controller.openGalleryView(
                                      items, actualIndex);
                                }
                              },
                              onLongPress: () {
                                if (!controller.isSelectionMode.value) {
                                  controller.startSelectionMode(item);
                                } else {
                                  controller.toggleProductSelection(item);
                                }
                              },
                              child: FrozenEffectWidget(
                                isFrozen: isItemFrozen,
                                showBadge: true,
                                badgeText: frozenBadgeText,
                                child: Stack(
                                  children: [
                                    Container(
                                      decoration: BoxDecoration(
                                        color: context.surfaceColor,
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(
                                          color: controller.selectedGalleryItems
                                                  .contains(item)
                                              ? AppThemeSystem.primaryColor
                                              : Colors.transparent,
                                          width: 2,
                                        ),
                                      ),
                                      child: ClipRRect(
                                        borderRadius: BorderRadius.circular(12),
                                        child: Stack(
                                          fit: StackFit.expand,
                                          children: [
                                            item.images.isNotEmpty
                                                ? Image.network(
                                                    item.images.first.imageUrl,
                                                    fit: BoxFit.cover,
                                                    errorBuilder: (context,
                                                        error, stackTrace) {
                                                      return Container(
                                                        color: context
                                                            .backgroundColor,
                                                        child: Center(
                                                          child: Icon(
                                                            Icons.broken_image,
                                                            color: context
                                                                .secondaryTextColor,
                                                            size: 40,
                                                          ),
                                                        ),
                                                      );
                                                    },
                                                  )
                                                : Container(
                                                    color:
                                                        context.backgroundColor,
                                                    child: Center(
                                                      child: Icon(
                                                        Icons.image,
                                                        color: context
                                                            .secondaryTextColor,
                                                        size: 40,
                                                      ),
                                                    ),
                                                  ),

                                            // Overlay sombre en mode sélection
                                            if (controller
                                                .isSelectionMode.value)
                                              Container(
                                                color: Colors.black
                                                    .withValues(alpha: 0.3),
                                              ),

                                            // Indicateur Premium si applicable (sous le badge frozen)
                                            if (item.packages.isNotEmpty &&
                                                !isItemFrozen)
                                              Positioned(
                                                top: 8,
                                                left: 8,
                                                child: Container(
                                                  padding: const EdgeInsets
                                                      .symmetric(
                                                    horizontal: 8,
                                                    vertical: 4,
                                                  ),
                                                  decoration: BoxDecoration(
                                                    gradient: LinearGradient(
                                                      colors: [
                                                        Colors.amber[600]!,
                                                        Colors.amber[800]!,
                                                      ],
                                                    ),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            12),
                                                    boxShadow: [
                                                      BoxShadow(
                                                        color: Colors.black
                                                            .withValues(
                                                                alpha: 0.3),
                                                        blurRadius: 4,
                                                      ),
                                                    ],
                                                  ),
                                                  child: Row(
                                                    mainAxisSize:
                                                        MainAxisSize.min,
                                                    children: [
                                                      Icon(
                                                        Icons.star,
                                                        size: 12,
                                                        color: Colors.white,
                                                      ),
                                                      SizedBox(width: 4),
                                                      Text(
                                                        'Premium',
                                                        style: TextStyle(
                                                          color: Colors.white,
                                                          fontSize: 10,
                                                          fontWeight:
                                                              FontWeight.bold,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ),

                                            // Indicateur multiple images
                                            if (item.images.length > 1 &&
                                                !controller
                                                    .isSelectionMode.value)
                                              Positioned(
                                                top: 8,
                                                right: 8,
                                                child: Container(
                                                  padding: const EdgeInsets
                                                      .symmetric(
                                                    horizontal: 8,
                                                    vertical: 4,
                                                  ),
                                                  decoration: BoxDecoration(
                                                    color: Colors.black54,
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            12),
                                                  ),
                                                  child: Row(
                                                    mainAxisSize:
                                                        MainAxisSize.min,
                                                    children: [
                                                      const Icon(
                                                        Icons.photo_library,
                                                        color: Colors.white,
                                                        size: 14,
                                                      ),
                                                      const SizedBox(width: 4),
                                                      Text(
                                                        '${item.images.length}',
                                                        style: const TextStyle(
                                                          color: Colors.white,
                                                          fontSize: 12,
                                                          fontWeight:
                                                              FontWeight.bold,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ),

                                            // Checkbox de sélection
                                            if (controller
                                                .isSelectionMode.value)
                                              Positioned(
                                                top: 8,
                                                right: 8,
                                                child: Container(
                                                  decoration: BoxDecoration(
                                                    color: controller
                                                            .selectedGalleryItems
                                                            .contains(item)
                                                        ? AppThemeSystem
                                                            .primaryColor
                                                        : Colors.white,
                                                    shape: BoxShape.circle,
                                                    border: Border.all(
                                                      color: Colors.white,
                                                      width: 2,
                                                    ),
                                                  ),
                                                  child: Padding(
                                                    padding:
                                                        const EdgeInsets.all(2),
                                                    child: Icon(
                                                      Icons.check,
                                                      size: 16,
                                                      color: controller
                                                              .selectedGalleryItems
                                                              .contains(item)
                                                          ? Colors.white
                                                          : Colors.transparent,
                                                    ),
                                                  ),
                                                ),
                                              ),

                                            // Information du produit en bas
                                            Positioned(
                                              bottom: 0,
                                              left: 0,
                                              right: 0,
                                              child: Container(
                                                decoration: BoxDecoration(
                                                  gradient: LinearGradient(
                                                    begin: Alignment.topCenter,
                                                    end: Alignment.bottomCenter,
                                                    colors: [
                                                      Colors.transparent,
                                                      Colors.black.withValues(
                                                          alpha: 0.8),
                                                    ],
                                                  ),
                                                ),
                                                padding:
                                                    const EdgeInsets.all(12),
                                                child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  mainAxisSize:
                                                      MainAxisSize.min,
                                                  children: [
                                                    if (item.name != null &&
                                                        item.name!.isNotEmpty)
                                                      Text(
                                                        item.name!,
                                                        style: const TextStyle(
                                                          color: Colors.white,
                                                          fontSize: 13,
                                                          fontWeight:
                                                              FontWeight.bold,
                                                          overflow: TextOverflow
                                                              .ellipsis,
                                                        ),
                                                        maxLines: 1,
                                                      ),
                                                    const SizedBox(height: 2),
                                                    Row(
                                                      mainAxisAlignment:
                                                          MainAxisAlignment
                                                              .spaceBetween,
                                                      children: [
                                                        Text(
                                                          _getTimeAgo(
                                                              item.createdAt),
                                                          style:
                                                              const TextStyle(
                                                            color:
                                                                Colors.white70,
                                                            fontSize: 12,
                                                            fontWeight:
                                                                FontWeight.w500,
                                                          ),
                                                        ),
                                                        if (item.price !=
                                                                null &&
                                                            item.price !=
                                                                'null' &&
                                                            item.price!
                                                                .isNotEmpty)
                                                          Container(
                                                            padding:
                                                                const EdgeInsets
                                                                    .symmetric(
                                                              horizontal: 6,
                                                              vertical: 2,
                                                            ),
                                                            decoration:
                                                                BoxDecoration(
                                                              color: Colors
                                                                  .green
                                                                  .withValues(
                                                                      alpha:
                                                                          0.7),
                                                              borderRadius:
                                                                  BorderRadius
                                                                      .circular(
                                                                          8),
                                                            ),
                                                            child: Text(
                                                              _formatPrice(
                                                                  item.price),
                                                              style:
                                                                  const TextStyle(
                                                                color: Colors
                                                                    .white,
                                                                fontSize: 12,
                                                                fontWeight:
                                                                    FontWeight
                                                                        .bold,
                                                              ),
                                                            ),
                                                          ),
                                                        if (item.packages
                                                            .isNotEmpty)
                                                          const Icon(
                                                            Icons.star,
                                                            color: Colors.amber,
                                                            size: 16,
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
                                  ],
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    );
                  },
                );
              },
            )
          : GridView.builder(
              key: ValueKey('grid-${items.length}'),
              padding: const EdgeInsets.all(16),
              physics: const BouncingScrollPhysics(
                parent: AlwaysScrollableScrollPhysics(),
              ),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                childAspectRatio: 0.75,
                mainAxisSpacing: 16,
                crossAxisSpacing: 16,
              ),
              itemCount: items.length,
              itemBuilder: (context, index) {
                return AnimatedBuilder(
                  animation: Tween<double>(begin: 0, end: 1).animate(
                    CurvedAnimation(
                      parent: const AlwaysStoppedAnimation(1),
                      curve: Interval(
                        (index / items.length) * 0.5,
                        ((index + 1) / items.length) * 0.5,
                        curve: Curves.easeOut,
                      ),
                    ),
                  ),
                  builder: (context, child) {
                    return TweenAnimationBuilder(
                      duration: Duration(milliseconds: 300 + (index * 50)),
                      tween: Tween<double>(begin: 0.0, end: 1.0),
                      builder: (context, double value, child) {
                        return Transform.scale(
                          scale: 0.5 + (0.5 * value),
                          child: Opacity(
                            opacity: value,
                            child: child,
                          ),
                        );
                      },
                      child:
                          _buildGalleryItemCard(context, items[index], index),
                    );
                  },
                );
              },
            ),
    );
  }

  Widget _buildGalleryItemCard(
      BuildContext context, GalleryItem item, int index) {
    final bool isSelected = controller.selectedGalleryItems.contains(item);
    final isItemFrozen = controller.isItemFrozen(item);
    final frozenBadgeText = controller.getFrozenBadgeText(item);

    return GestureDetector(
        onTap: () {
          if (controller.isSelectionMode.value) {
            controller.toggleProductSelection(item);
          } else {
            controller.openGalleryView(controller.filteredGalleryItems, index);
          }
        },
        onLongPress: () {
          if (!controller.isSelectionMode.value) {
            controller.startSelectionMode(item);
          } else {
            controller.toggleProductSelection(item);
          }
        },
        child: FrozenEffectWidget(
          isFrozen: isItemFrozen,
          showBadge: true,
          badgeText: frozenBadgeText,
          child: Container(
            decoration: BoxDecoration(
              color: context.surfaceColor,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: Theme.of(context).brightness == Brightness.dark
                      ? Colors.black.withValues(alpha: 0.3)
                      : Colors.grey.withValues(alpha: 0.2),
                  blurRadius: 8,
                  offset: const Offset(0, 4),
                ),
              ],
              border: isSelected
                  ? Border.all(
                      color: AppThemeSystem.primaryColor,
                      width: 2,
                    )
                  : null,
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Hero(
                    tag: 'item_${item.id}_${item.images.first.id}',
                    child: Image.network(
                      item.images.first.imageUrl,
                      fit: BoxFit.cover,
                      loadingBuilder: (context, child, loadingProgress) {
                        if (loadingProgress == null) return child;
                        return Container(
                          color: context.backgroundColor,
                          child: Center(
                            child: CircularProgressIndicator(
                              value: loadingProgress.expectedTotalBytes != null
                                  ? loadingProgress.cumulativeBytesLoaded /
                                      loadingProgress.expectedTotalBytes!
                                  : null,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                AppThemeSystem.primaryColor,
                              ),
                              strokeWidth: 2,
                            ),
                          ),
                        );
                      },
                      errorBuilder: (context, error, stackTrace) {
                        return Container(
                          color: context.backgroundColor,
                          child: Icon(
                            Icons.broken_image_rounded,
                            color: context.secondaryTextColor,
                            size: 32,
                          ),
                        );
                      },
                    ),
                  ),

                  // Indicateur de sélection
                  if (isSelected)
                    Positioned(
                      top: 8,
                      right: 8,
                      child: Container(
                        padding: EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: AppThemeSystem.primaryColor,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.check,
                          color: Colors.white,
                          size: 16,
                        ),
                      ),
                    ),

                  // Badge de certification (nouveau)
                  // if (controller.shouldShowCertificationOnProduct(item) &&
                  //     !isSelected)
                  //   Positioned(
                  //     top: 8,
                  //     right: 8,
                  //     child: Tooltip(
                  //       message: 'profile.certified_seller'.tr(),
                  //       child: Container(
                  //         padding: const EdgeInsets.all(4),
                  //         decoration: BoxDecoration(
                  //           color: Colors.black54,
                  //           shape: BoxShape.circle,
                  //         ),
                  //         child: Icon(
                  //           Icons.verified,
                  //           color: controller.getCertificationColor(
                  //               controller.getCertificationType()),
                  //           size: 16,
                  //         ),
                  //       ),
                  //     ),
                  //   ),

                  // Les autres overlays (nombre d'images, etc.)
                  if (item.images.length > 1)
                    Positioned(
                      top: 8,
                      right: 8, // Position fixe à droite
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black54,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.photo_library,
                              color: Colors.white,
                              size: 14,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              '${item.images.length}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                  // Information du produit en bas (reste inchangé)
                  Positioned(
                    bottom: 0,
                    left: 0,
                    right: 0,
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.transparent,
                            Colors.black.withValues(alpha: 0.8),
                          ],
                        ),
                      ),
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (item.name != null && item.name!.isNotEmpty)
                            Text(
                              item.name!,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                overflow: TextOverflow.ellipsis,
                              ),
                              maxLines: 1,
                            ),
                          const SizedBox(height: 2),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                _getTimeAgo(item.createdAt),
                                style: const TextStyle(
                                  color: Colors.white70,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              if (item.price != null &&
                                  item.price != 'null' &&
                                  item.price!.isNotEmpty)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.green.withValues(alpha: 0.7),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    _formatPrice(item.price),
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              if (item.packages.isNotEmpty)
                                const Icon(
                                  Icons.star,
                                  color: Colors.amber,
                                  size: 16,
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
        ));
  }

  void _showReviewsBottomSheet(BuildContext context) {
    final userId = Get.find<TempStorageService>().getUserId();
    if (userId == null) {
      Get.snackbar(
        'common.error'.tr(),
        'profile.unable_to_load_reviews'.tr(),
        backgroundColor: Colors.red,
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM,
      );
      return;
    }

    // Utiliser la nouvelle bottom sheet de commentaires
    Get.bottomSheet(
      CommentsBottomSheet(
        userId: userId,
        username: controller.username.value,
      ),
      isScrollControlled: true,
      ignoreSafeArea: false,
    );
  }

  String _formatPrice(String? price) {
    if (price == null || price.isEmpty || price == 'null') {
      return 'profile.not_specified'.tr();
    }

    final priceValue = double.tryParse(price);
    if (priceValue == null || priceValue <= 0) {
      return 'profile.not_specified'.tr();
    }

    final formatter = NumberFormat('#,##0', 'fr_FR');
    return '${formatter.format(priceValue)} FCFA';
  }

  String _getTimeAgo(DateTime dateTime) {
    final difference = DateTime.now().difference(dateTime);

    if (difference.inDays > 365) {
      final years = (difference.inDays / 365).floor();
      return years == 1
          ? '$years ${'time.year'.tr()}'
          : '$years ${'time.years'.tr()}';
    } else if (difference.inDays > 30) {
      final months = (difference.inDays / 30).floor();
      return months == 1
          ? '$months ${'time.month'.tr()}'
          : '$months ${'time.months'.tr()}';
    } else if (difference.inDays > 0) {
      return '${difference.inDays} ${'time.days'.tr()}';
    } else if (difference.inHours > 0) {
      return '${difference.inHours} ${'time.hours'.tr()}';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes} ${'time.minutes'.tr()}';
    } else {
      return 'time.just_now'.tr();
    }
  }
}

class _SliverAppBarDelegate extends SliverPersistentHeaderDelegate {
  final TabBar _tabBar;

  _SliverAppBarDelegate(this._tabBar);

  @override
  double get minExtent =>
      52.0; // Une hauteur fixe pour éviter les bugs de layout

  @override
  double get maxExtent => 52.0;

  @override
  Widget build(
      BuildContext context, double shrinkOffset, bool overlapsContent) {
    return Container(
      height: 52.0,
      decoration: BoxDecoration(
        color: context.backgroundColor,
        boxShadow: overlapsContent
            ? [
                BoxShadow(
                  color: Theme.of(context).brightness == Brightness.dark
                      ? Colors.black.withValues(alpha: 0.2)
                      : Colors.grey.withValues(alpha: 0.1),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ]
            : null,
      ),
      child: Center(child: _tabBar),
    );
  }

  @override
  bool shouldRebuild(_SliverAppBarDelegate oldDelegate) {
    return true; // Pour permettre la mise à jour lors du changement de sélection
  }
}
