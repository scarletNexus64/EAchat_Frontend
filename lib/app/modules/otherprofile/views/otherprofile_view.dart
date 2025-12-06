import 'package:flutter/material.dart';
import 'package:get/get.dart' hide Trans;
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:eachat/app/data/models/ngoma_profile.dart';
import 'package:eachat/app/modules/profile/views/comments_bottom_sheet.dart';
import 'package:eachat/app/utils/theme/app_theme_system.dart';
import '../controllers/otherprofile_controller.dart';

class OtherProfileView extends GetView<OtherProfileController> {
  const OtherProfileView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.backgroundColor,
      body: Obx(() {
        if (controller.isLoading.value) {
          return Center(
            child: CircularProgressIndicator(
              color: context.colors.primary,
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
                  style: context.body1,
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: controller.loadUserProfile,
                  child: Text('retry'.tr()),
                ),
              ],
            ),
          );
        }

        return NestedScrollView(
          headerSliverBuilder: (context, innerBoxIsScrolled) {
            return [
              _buildAppBar(context),
              _buildProfileHeader(context),
              // _buildTabBar(),
            ];
          },
          body: TabBarView(
            controller: controller.tabController,
            physics: const ClampingScrollPhysics(),
            children: [
              _buildPhotoGrid(context, controller.filteredGalleryItems),
              ...controller.packages.map((package) {
                return _buildPhotoGrid(
                    context, controller.filteredGalleryItems);
              }),
            ],
          ),
        );
      }),
    );
  }

  Widget _buildAppBar(BuildContext context) {
    return SliverAppBar(
      backgroundColor: context.surfaceColor,
      title: Obx(() => Text(
            'otherprofile.profile_of'
                .tr(namedArgs: {'username': controller.username.value}),
            style: context.h6.copyWith(color: context.primaryTextColor),
          )),
      centerTitle: true,
      floating: true,
      pinned: true,
      elevation: context.elevation(ElevationType.none),
      leading: IconButton(
        icon: Icon(Icons.arrow_back, color: context.primaryTextColor),
        onPressed: () => Get.back(),
      ),
    );
  }

  Widget _buildProfileHeader(BuildContext context) {
    return SliverToBoxAdapter(
      child: Container(
        padding: EdgeInsets.all(context.horizontalPadding),
        decoration: BoxDecoration(
          color: context.surfaceColor,
          borderRadius: BorderRadius.only(
            bottomLeft: Radius.circular(AppThemeSystem.getBorderRadius(
                context, BorderRadiusType.large)),
            bottomRight: Radius.circular(AppThemeSystem.getBorderRadius(
                context, BorderRadiusType.large)),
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
                SizedBox(width: context.elementSpacing),
                // Informations du profil (avec badge de certification intégré)
                Expanded(
                  child: _buildProfileInfo(context),
                ),
              ],
            ),
            SizedBox(height: context.elementSpacing),
            _buildBioSection(context),
            SizedBox(height: context.elementSpacing),
            _buildProfileActions(context),
          ],
        ),
      ),
    );
  }

  Widget _buildProfileImage(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: context.colors.primary,
          width: 2,
        ),
      ),
      child: Obx(() => CircleAvatar(
            radius: 40,
            backgroundColor: context.surfaceColor,
            backgroundImage: controller.profileImage.value.isNotEmpty
                ? NetworkImage(controller.profileImage.value)
                : null,
            child: controller.profileImage.value.isEmpty
                ? Icon(Icons.person,
                    size: 40, color: context.secondaryTextColor)
                : null,
          )),
    );
  }

  Widget _buildProfileInfo(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Nom d'utilisateur avec badge de certification si nécessaire
        Row(
          children: [
            Flexible(
              child: Obx(() => Text(
                    controller.username.value,
                    style: context.h5.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                    overflow: TextOverflow.ellipsis,
                    maxLines: 1,
                  )),
            ),
            // Badge de certification
            Obx(() => controller.hasActiveCertification.value
                ? Padding(
                    padding:
                        EdgeInsets.only(left: context.elementSpacing * 0.7),
                    child: Tooltip(
                      message: 'otherprofile.certified_account'.tr(),
                      child: Icon(
                        Icons.verified,
                        color: controller.getCertificationColor(
                            controller.certificationType.value),
                        size: 22,
                      ),
                    ),
                  )
                : const SizedBox.shrink()),
          ],
        ),
        SizedBox(height: context.elementSpacing * 0.3),
        // Date d'inscription
        Obx(() => Row(
              children: [
                Icon(Icons.access_time,
                    color: context.secondaryTextColor, size: 14),
                SizedBox(width: context.elementSpacing * 0.3),
                Flexible(
                  child: Text(
                    'otherprofile.member_since'
                        .tr(namedArgs: {'date': controller.memberSince.value}),
                    style: context.caption,
                    overflow: TextOverflow.ellipsis,
                    maxLines: 1,
                  ),
                ),
              ],
            )),
        SizedBox(height: context.elementSpacing * 0.7),
        // Statistiques (posts et localisation)
        Obx(() => Row(
              children: [
                // Container adaptatif pour la localisation
                Expanded(
                  child: Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: context.elementSpacing,
                      vertical: context.elementSpacing * 0.5,
                    ),
                    decoration: BoxDecoration(
                      color: context.backgroundColor,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.location_on,
                          color: context.secondaryTextColor,
                          size: 16,
                        ),
                        SizedBox(width: context.elementSpacing * 0.3),
                        Expanded(
                          child: Text(
                            controller.location.value,
                            style: context.caption.copyWith(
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
            )),
      ],
    );
  }

  Widget _buildBioSection(BuildContext context) {
    return Obx(() => Container(
          width: double.infinity,
          padding: EdgeInsets.all(context.elementSpacing),
          decoration: BoxDecoration(
            color: context.backgroundColor,
            borderRadius: context.borderRadius(BorderRadiusType.medium),
          ),
          child: Text(
            controller.bio.value,
            style: context.body2,
            maxLines: 5,
            overflow: TextOverflow.ellipsis,
          ),
        ));
  }

  Widget _buildProfileActions(BuildContext context) {
    return Column(
      children: [
        // First row with Phone and WhatsApp buttons
        Row(
          children: [
            Expanded(
              child: ElevatedButton(
                onPressed: () => controller.contactCall(),
                style: ElevatedButton.styleFrom(
                  backgroundColor: context.colors.primary,
                  foregroundColor: context.colors.onPrimary,
                  shape: RoundedRectangleBorder(
                    borderRadius: context.borderRadius(BorderRadiusType.medium),
                  ),
                  padding:
                      EdgeInsets.symmetric(vertical: context.elementSpacing),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.call,
                      color: context.colors.onPrimary,
                      size: 20,
                    ),
                    SizedBox(width: context.elementSpacing * 0.5),
                    Text(
                      'Phone',
                      style: context.button.copyWith(
                        color: context.colors.onPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SizedBox(width: context.elementSpacing),
            Expanded(
              child: ElevatedButton(
                onPressed: () => controller.openWhatsApp(),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF25D366),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: context.borderRadius(BorderRadiusType.medium),
                  ),
                  padding:
                      EdgeInsets.symmetric(vertical: context.elementSpacing),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SvgPicture.asset(
                      'assets/icons/whatsapp.svg',
                      height: 16,
                      width: 16,
                      colorFilter: const ColorFilter.mode(
                        Colors.white,
                        BlendMode.srcIn,
                      ),
                    ),
                    SizedBox(width: context.elementSpacing * 0.5),
                    Text(
                      'WhatsApp',
                      style: context.button.copyWith(
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        SizedBox(height: context.elementSpacing),
        // Second row with view reviews button
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: () => _showCommentBottomSheet(context),
            style: ElevatedButton.styleFrom(
              backgroundColor: context.surfaceColor,
              foregroundColor: context.primaryTextColor,
              shape: RoundedRectangleBorder(
                borderRadius: context.borderRadius(BorderRadiusType.medium),
              ),
              side: BorderSide(
                color: context.colors.primary.withValues(alpha: 0.3),
                width: 1,
              ),
              padding: EdgeInsets.symmetric(vertical: context.elementSpacing),
            ),
            child:
                Text('otherprofile.view_reviews'.tr(), style: context.button),
          ),
        ),
      ],
    );
  }

  void _showCommentBottomSheet(BuildContext context) {
    // Utiliser le même bottom sheet de commentaires que dans la vue profile
    Get.bottomSheet(
      CommentsBottomSheet(
        userId: controller.userId,
        username: controller.username.value,
      ),
      isScrollControlled: true,
      ignoreSafeArea: false,
    );
  }

  // Widget _buildTabBar() {
  //   return SliverPersistentHeader(
  //     pinned: true,
  //     delegate: _SliverAppBarDelegate(
  //       TabBar(
  //         controller: controller.tabController,
  //         isScrollable: true,
  //         padding: const EdgeInsets.symmetric(horizontal: 8),
  //         indicatorSize: TabBarIndicatorSize.label,
  //         indicatorPadding: EdgeInsets.zero,
  //         labelPadding: const EdgeInsets.symmetric(horizontal: 4),
  //         dividerColor: Colors.transparent,
  //         indicator: const BoxDecoration(
  //           color: Colors.transparent,
  //         ),
  //         onTap: controller.setSelectedPackage,
  //         tabs: [
  //           _buildPackageTab(
  //             'all'.tr(),
  //             Icons.grid_on_rounded,
  //             false,
  //             0,
  //             controller.allGalleryItems.length,
  //           ),
  //           ...controller.packages.asMap().entries.map((entry) {
  //             final index = entry.key + 1;
  //             final package = entry.value;

  //             // Déterminer l'icône en fonction du type de package
  //             IconData icon = Icons.photo_library_outlined;
  //             bool isPremium = false;

  //             // Vérifier si c'est un package premium ou gratuit
  //             if (package.name == "Espace FREE") {
  //               icon = Icons.star_border;
  //             } else if (package.active) {
  //               // Pour les packages de stockage, utiliser une icône de stockage
  //               icon = Icons.storage;
  //               isPremium = package.storage > 0;
  //             }

  //             // Compter les éléments pour ce package
  //             final itemCount = controller.allGalleryItems.where((item) {
  //               // Vérifier par ID de souscription d'abord si disponible
  //               if (item.subscriptionId != null && package.subscriptionId > 0) {
  //                 return item.subscriptionId == package.subscriptionId;
  //               }
  //               // Sinon utiliser la méthode traditionnelle
  //               return item.hasPackage(package.packageId);
  //             }).length;

  //             return _buildPackageTab(
  //               package.name,
  //               icon,
  //               isPremium,
  //               index,
  //               itemCount,
  //             );
  //           }),
  //         ],
  //       ),
  //     ),
  //   );
  // }

  Widget _buildPhotoGrid(BuildContext context, List<GalleryItem> items) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 300),
      child: GridView.builder(
        key: ValueKey(
            'grid-${controller.selectedPackageIndex.value}-${items.length}'),
        padding: EdgeInsets.all(context.horizontalPadding),
        physics: const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          childAspectRatio: 0.75,
          mainAxisSpacing: context.elementSpacing,
          crossAxisSpacing: context.elementSpacing,
        ),
        itemCount: items.length,
        itemBuilder: (context, index) {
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
            child: _buildGalleryItemCard(context, items[index], index),
          );
        },
      ),
    );
  }

  Widget _buildGalleryItemCard(
      BuildContext context, GalleryItem item, int index) {
    return GestureDetector(
      onTap: () =>
          controller.openGalleryView(controller.filteredGalleryItems, index),
      child: Container(
        decoration: BoxDecoration(
          color: context.surfaceColor,
          borderRadius: context.borderRadius(BorderRadiusType.medium),
          boxShadow: [
            BoxShadow(
              color: Theme.of(context).brightness == Brightness.dark
                  ? Colors.black.withValues(alpha: 0.3)
                  : Colors.grey.withValues(alpha: 0.2),
              blurRadius: context.elevation(ElevationType.medium),
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: context.borderRadius(BorderRadiusType.medium),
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
                            context.colors.primary,
                          ),
                          strokeWidth: 2,
                        ),
                      ),
                    );
                  },
                  errorBuilder: (context, error, stackTrace) {
                    return Container(
                      color: context.surfaceColor,
                      child: Icon(
                        Icons.broken_image_rounded,
                        color: context.secondaryTextColor,
                        size: 32,
                      ),
                    );
                  },
                ),
              ),
              if (item.images.length > 1)
                Positioned(
                  top: 8,
                  right: 8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black54,
                      borderRadius:
                          context.borderRadius(BorderRadiusType.medium),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.photo_library,
                          color: Colors.white,
                          size: 14,
                        ),
                        SizedBox(width: context.elementSpacing * 0.3),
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
                      // Afficher le nom du produit si disponible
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
                      SizedBox(height: context.elementSpacing * 0.2),
                      Row(
                        children: [
                          Expanded(
                            flex: 2,
                            child: Text(
                              _getTimeAgo(item.createdAt),
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          SizedBox(width: context.elementSpacing * 0.3),
                          if (item.price != null &&
                              item.price != 'null' &&
                              item.price!.isNotEmpty)
                            Flexible(
                              flex: 3,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: context.colors.tertiary
                                      .withValues(alpha: 0.7),
                                  borderRadius: context
                                      .borderRadius(BorderRadiusType.small),
                                ),
                                child: Text(
                                  _formatPrice(item.price),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                  textAlign: TextAlign.center,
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
    );
  }

  String _formatPrice(String? price) {
    if (price == null || price.isEmpty || price == 'null') {
      return 'not_specified'.tr();
    }

    final priceValue = double.tryParse(price);
    if (priceValue == null || priceValue <= 0) {
      return 'not_specified'.tr();
    }

    final formatter = NumberFormat('#,##0', 'fr_FR');
    return '${formatter.format(priceValue)} FCFA';
  }

  String _getTimeAgo(DateTime dateTime) {
    final difference = DateTime.now().difference(dateTime);

    if (difference.inDays > 365) {
      final years = (difference.inDays / 365).floor();
      return years > 1
          ? 'otherprofile.years_ago'.tr(namedArgs: {'count': years.toString()})
          : 'otherprofile.year_ago'.tr();
    } else if (difference.inDays > 30) {
      final months = (difference.inDays / 30).floor();
      return months > 1
          ? 'otherprofile.months_ago'
              .tr(namedArgs: {'count': months.toString()})
          : 'otherprofile.month_ago'.tr();
    } else if (difference.inDays > 0) {
      return 'otherprofile.days_ago'
          .tr(namedArgs: {'count': difference.inDays.toString()});
    } else if (difference.inHours > 0) {
      return 'otherprofile.hours_ago'
          .tr(namedArgs: {'count': difference.inHours.toString()});
    } else if (difference.inMinutes > 0) {
      return 'otherprofile.minutes_ago'
          .tr(namedArgs: {'count': difference.inMinutes.toString()});
    } else {
      return 'just_now'.tr();
    }
  }
}
