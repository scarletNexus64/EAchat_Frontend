import 'package:flutter/material.dart';
import 'package:get/get.dart' hide Trans;
import 'package:easy_localization/easy_localization.dart';
import 'package:eachat/app/data/models/ngoma_subscription.dart';
import 'package:eachat/app/data/models/product_audience.dart';
import 'package:eachat/app/routes/app_pages.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../controllers/profilvendor_controller.dart';
import 'package:eachat/app/utils/theme/app_theme_system.dart';

class ProfilvendorView extends GetView<ProfilvendorController> {
  const ProfilvendorView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.backgroundColor,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        backgroundColor: context.backgroundColor,
        elevation: 0,
        title: Text(
          'vendor_dashboard.dashboard'.tr(),
          style: context.h5.copyWith(
            color: context.primaryTextColor,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
      ),
      body: Obx(() {
        if (controller.isLoading.value) {
          return Center(
            child: Padding(
              padding:
                  EdgeInsets.symmetric(horizontal: context.horizontalPadding),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(
                    color: AppThemeSystem.primaryColor,
                  ),
                  SizedBox(height: context.elementSpacing),
                  Text(
                    'vendor_dashboard.loading_data'.tr(),
                    style: context.body1.copyWith(
                      color: context.primaryTextColor,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          );
        }

        return RefreshIndicator(
          color: AppThemeSystem.primaryColor,
          backgroundColor: context.surfaceColor,
          onRefresh: controller.refreshData,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.all(context.horizontalPadding),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildProfileSection(context),
                SizedBox(height: context.sectionSpacing),
                _buildStatsSection(context),
                SizedBox(height: context.sectionSpacing),
                _buildSubscriptionBanner(context),
                SizedBox(height: context.sectionSpacing),
                _buildQRSection(context),
                SizedBox(height: context.sectionSpacing),
                _buildSettingsSection(context),
                SizedBox(height: context.sectionSpacing * 1.5),
              ],
            ),
          ),
        );
      }),
    );
  }

  // ==========================================
  // SECTION PROFIL
  // ==========================================

  Widget _buildProfileSection(BuildContext context) {
    return Stack(
      children: [
        // Effet d'arrière-plan arc-en-ciel pour la certification
        Obx(() => controller.hasCertification.value
            ? Positioned.fill(
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: context.borderRadius(BorderRadiusType.large),
                    gradient: LinearGradient(
                      colors: _getCertificationGradient(
                          controller.certificationType.value),
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),
                ),
              )
            : const SizedBox.shrink()),

        // Container principal avec effet de transparence pour voir le dégradé
        Container(
          padding: EdgeInsets.all(context.horizontalPadding),
          decoration: BoxDecoration(
            color: controller.hasCertification.value
                ? context.surfaceColor.withValues(alpha: 0.85)
                : context.surfaceColor,
            borderRadius: context.borderRadius(BorderRadiusType.large),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.2),
                blurRadius: context.elevation(ElevationType.medium),
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Obx(() {
                    final user = controller.profilePayment.value?.user;
                    final hasProfile = user != null && user.profile != null;

                    return Stack(
                      children: [
                        // Avatar principal
                        CircleAvatar(
                          radius: _getAvatarRadius(context),
                          backgroundColor: AppThemeSystem.primaryColor
                              .withValues(alpha: 0.2),
                          backgroundImage:
                              hasProfile ? NetworkImage(user.profile!) : null,
                          child: hasProfile
                              ? null
                              : Icon(
                                  controller.isFreeTrial.value
                                      ? Icons.person_outline
                                      : Icons.store_outlined,
                                  size: _getAvatarRadius(context),
                                  color: AppThemeSystem.primaryColor,
                                ),
                        ),

                        // Badge de certification sur l'avatar
                        if (controller.hasCertification.value)
                          Positioned(
                            right: 0,
                            bottom: 0,
                            child: Container(
                              padding:
                                  EdgeInsets.all(_getBadgePadding(context)),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: context.surfaceColor,
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.3),
                                    blurRadius: 4,
                                    offset: const Offset(0, 1),
                                  ),
                                ],
                              ),
                              child: _buildCertificationBadge(
                                  controller.certificationType.value,
                                  _getCertificationBadgeSize(context)),
                            ),
                          ),
                      ],
                    );
                  }),
                  SizedBox(width: context.elementSpacing),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Row pour le nom et le badge
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Obx(() => Text(
                                    controller.accountName.value,
                                    style: context.h5.copyWith(
                                      color: context.primaryTextColor,
                                      fontWeight: FontWeight.bold,
                                      shadows: controller.hasCertification.value
                                          ? [
                                              Shadow(
                                                blurRadius: 2.0,
                                                color: Colors.black
                                                    .withValues(alpha: 0.3),
                                                offset: const Offset(0.5, 0.5),
                                              ),
                                            ]
                                          : null,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  )),
                            ),

                            // Badge de certification amélioré
                            Obx(() => controller.hasCertification.value
                                ? Padding(
                                    padding: EdgeInsets.only(
                                        left: context.elementSpacing / 2),
                                    child: GestureDetector(
                                      onTap: () => _showCertificationDetails(
                                          context,
                                          controller.certificationType.value),
                                      child: Container(
                                        padding: EdgeInsets.symmetric(
                                          horizontal: _getCertificationPaddingH(
                                              context),
                                          vertical: _getCertificationPaddingV(
                                              context),
                                        ),
                                        decoration: BoxDecoration(
                                          gradient: LinearGradient(
                                            colors: _getCertificationGradient(
                                                controller
                                                    .certificationType.value),
                                            begin: Alignment.topLeft,
                                            end: Alignment.bottomRight,
                                          ),
                                          borderRadius: context.borderRadius(
                                              BorderRadiusType.small),
                                          boxShadow: [
                                            BoxShadow(
                                              color: _getCertificationColor(
                                                      controller
                                                          .certificationType
                                                          .value)
                                                  .withValues(alpha: 0.3),
                                              blurRadius: 4,
                                              offset: const Offset(0, 1),
                                            ),
                                          ],
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            _buildCertificationBadge(
                                                controller
                                                    .certificationType.value,
                                                _getCertificationIconSize(
                                                    context)),
                                            SizedBox(
                                                width:
                                                    context.elementSpacing / 3),
                                            Text(
                                              _getCertificationLabel(controller
                                                  .certificationType.value),
                                              style: context.caption.copyWith(
                                                color:
                                                    AppThemeSystem.whiteColor,
                                                fontWeight: FontWeight.bold,
                                                shadows: [
                                                  Shadow(
                                                    blurRadius: 1.0,
                                                    color: Colors.black
                                                        .withValues(alpha: 0.5),
                                                    offset: const Offset(0, 1),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  )
                                : const SizedBox.shrink()),
                          ],
                        ),
                        SizedBox(height: context.elementSpacing / 3),
                        Obx(() => Text(
                              controller.accountType.value,
                              style: context.h6.copyWith(
                                color: AppThemeSystem.primaryColor,
                                fontWeight: FontWeight.w500,
                              ),
                            )),
                      ],
                    ),
                  ),
                ],
              ),
              SizedBox(height: context.elementSpacing),
              _buildInfoRow(
                  Icons.category_outlined, controller.primarySector, context),
              SizedBox(height: context.elementSpacing / 2),
              _buildInfoRow(
                  Icons.location_on_outlined, controller.location, context),
              SizedBox(height: context.elementSpacing / 2),
              _buildInfoRow(Icons.calendar_today_outlined,
                  controller.creationDate, context),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildInfoRow(IconData icon, RxString value, BuildContext context) {
    return Row(
      children: [
        Icon(icon,
            size: _getInfoIconSize(context), color: context.secondaryTextColor),
        SizedBox(width: context.elementSpacing / 2),
        Expanded(
          child: Obx(() => Text(
                value.value,
                style: context.body2.copyWith(
                  color: context.primaryTextColor,
                ),
                overflow: TextOverflow.ellipsis,
                maxLines: 1,
              )),
        ),
      ],
    );
  }

  // ==========================================
  // SECTION STATISTIQUES
  // ==========================================

  Widget _buildStatsSection(BuildContext context) {
    return Obx(() {
      return Container(
        padding: EdgeInsets.all(context.horizontalPadding),
        decoration: BoxDecoration(
          color: context.surfaceColor,
          borderRadius: context.borderRadius(BorderRadiusType.large),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.2),
              blurRadius: context.elevation(ElevationType.medium),
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Section title
            Row(
              children: [
                Container(
                  padding: EdgeInsets.all(context.elementSpacing / 1.5),
                  decoration: BoxDecoration(
                    color: AppThemeSystem.primaryColor.withValues(alpha: 0.1),
                    borderRadius: context.borderRadius(BorderRadiusType.small),
                  ),
                  child: Icon(
                    Icons.bar_chart_rounded,
                    color: AppThemeSystem.primaryColor,
                    size: _getSectionIconSize(context),
                  ),
                ),
                SizedBox(width: context.elementSpacing / 2),
                Text(
                  'vendor_dashboard.statistics'.tr(),
                  style: context.h5.copyWith(
                    color: context.primaryTextColor,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            SizedBox(height: context.elementSpacing),

            // Cards row - Flexible layout to prevent overflow
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Articles card
                  Expanded(
                    flex: 1,
                    child: _buildStatCard(
                      'vendor_dashboard.published_articles'.tr(),
                      controller.postCount.toString(),
                      Icons.inventory_2_outlined,
                      context,
                    ),
                  ),

                  SizedBox(width: context.elementSpacing),

                  // Mes Emplacements card
                  Expanded(
                    flex: 1,
                    child: GestureDetector(
                      onTap: () => Get.toNamed(Routes.LOCALISATIONSETTINGS),
                      child: Container(
                        padding: EdgeInsets.all(_getStatsCardPadding(context)),
                        decoration: BoxDecoration(
                          color: Theme.of(context).brightness == Brightness.dark
                              ? AppThemeSystem.grey900
                              : AppThemeSystem.grey100,
                          borderRadius:
                              context.borderRadius(BorderRadiusType.small),
                        ),
                        child: controller.localisationsCount.value > 1
                            ? _buildLocalisationsSlider(context)
                            : _buildSingleLocationCard(context),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    });
  }

  Widget _buildSingleLocationCard(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(
          child: Row(
            children: [
              Icon(
                Icons.location_on_outlined,
                color: AppThemeSystem.primaryColor,
                size: _getStatIconSize(context),
              ),
              SizedBox(width: context.elementSpacing / 4),
              Flexible(
                child: Text(
                  controller.localisationsCount.toString(),
                  style: _getStatValueStyle(context),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: _getStatsCardSpacing(context)),
        Flexible(
          child: Text(
            'vendor_dashboard.my_locations'.tr(),
            style: context.caption.copyWith(
              color: context.primaryTextColor.withValues(alpha: 0.7),
            ),
            overflow: TextOverflow.ellipsis,
            maxLines: 2,
          ),
        ),
      ],
    );
  }

  Widget _buildLocalisationsSlider(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Expanded(
          child: PageView.builder(
            controller: controller.localisationPageController,
            itemCount: controller.localisationsList.length,
            onPageChanged: (index) {
              controller.currentLocalisationIndex.value = index;
            },
            physics: const BouncingScrollPhysics(),
            itemBuilder: (context, index) {
              final localisation = controller.localisationsList[index];
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.location_on_outlined,
                        color: AppThemeSystem.primaryColor,
                        size: _getStatIconSize(context),
                      ),
                      SizedBox(width: context.elementSpacing / 3),
                      Expanded(
                        child: Text(
                          localisation.name,
                          style: _getStatValueStyle(context),
                          overflow: TextOverflow.ellipsis,
                          maxLines: 1,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: context.elementSpacing / 4),
                  Text(
                    'vendor_dashboard.my_locations'.tr(),
                    style: context.caption.copyWith(
                      color: context.primaryTextColor.withValues(alpha: 0.7),
                    ),
                    overflow: TextOverflow.ellipsis,
                    maxLines: 1,
                  ),
                ],
              );
            },
          ),
        ),
        // Indicateurs de page
        if (controller.localisationsList.length > 1)
          SizedBox(
            height: 8,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                controller.localisationsList.length,
                (index) => Container(
                  width: 4,
                  height: 4,
                  margin: const EdgeInsets.symmetric(horizontal: 2),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: controller.currentLocalisationIndex.value == index
                        ? AppThemeSystem.primaryColor
                        : AppThemeSystem.grey600,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildStatCard(
      String label, String value, IconData icon, BuildContext context) {
    return Container(
      padding: EdgeInsets.all(_getStatsCardPadding(context)),
      decoration: BoxDecoration(
        color: Theme.of(context).brightness == Brightness.dark
            ? AppThemeSystem.grey900
            : AppThemeSystem.grey100,
        borderRadius: context.borderRadius(BorderRadiusType.small),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: Row(
              children: [
                Icon(icon,
                    color: AppThemeSystem.primaryColor,
                    size: _getStatIconSize(context)),
                SizedBox(width: context.elementSpacing / 4),
                Flexible(
                  child: Text(
                    value,
                    style: _getStatValueStyle(context),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: _getStatsCardSpacing(context)),
          Flexible(
            child: Text(
              label,
              style: context.caption.copyWith(
                color: context.primaryTextColor.withValues(alpha: 0.7),
              ),
              overflow: TextOverflow.ellipsis,
              maxLines: 2, // Permet 2 lignes pour les textes plus longs
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoadingState(BuildContext context) {
    return SizedBox(
      height: _getAudienceStateHeight(context),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(
              color: AppThemeSystem.primaryColor,
              strokeWidth: 2,
            ),
            SizedBox(height: 8),
            Text(
              'Chargement des audiences...',
              style: context.caption.copyWith(
                color: AppThemeSystem.grey300,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return SizedBox(
      height: _getAudienceStateHeight(context),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.trending_up_outlined,
              color: AppThemeSystem.primaryColor.withValues(alpha: 0.5),
              size: _getEmptyStateIconSize(context),
            ),
            SizedBox(height: 8),
            Text(
              'Aucune audience pour le moment',
              style: context.body2.copyWith(
                color: AppThemeSystem.grey300,
                fontWeight: FontWeight.w500,
              ),
            ),
            Text(
              'Boostez vos produits pour voir leurs performances',
              style: context.caption.copyWith(
                color: AppThemeSystem.grey400,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAudiencesList(BuildContext context) {
    return SizedBox(
      height: _getAudienceListHeight(context),
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        shrinkWrap: false,
        itemCount: controller.productAudiences.length,
        itemBuilder: (context, index) {
          return _buildAudienceCard(
            controller.productAudiences[index],
            context,
          );
        },
      ),
    );
  }

  Widget _buildAudienceCard(ProductAudience audience, BuildContext context) {
    return Container(
      width: _getAudienceCardWidth(context),
      margin: EdgeInsets.only(right: context.elementSpacing),
      padding: EdgeInsets.all(_getAudienceCardPadding(context)),
      decoration: BoxDecoration(
        color: context.surfaceColor,
        borderRadius: context.borderRadius(BorderRadiusType.large),
        border: Border.all(
          color: AppThemeSystem.primaryColor.withValues(alpha: 0.3),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.3),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          // En-tête avec nom du produit
          Row(
            children: [
              Container(
                padding: EdgeInsets.all(context.elementSpacing / 3),
                decoration: BoxDecoration(
                  color: AppThemeSystem.primaryColor.withValues(alpha: 0.15),
                  borderRadius: context.borderRadius(BorderRadiusType.small),
                ),
                child: Icon(
                  Icons.trending_up,
                  color: AppThemeSystem.primaryColor,
                  size: _getAudienceCardIconSize(context),
                ),
              ),
              SizedBox(width: context.elementSpacing / 3),
              Expanded(
                child: Text(
                  audience.productName,
                  style: _getAudienceCardTitleStyle(context),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),

          SizedBox(height: _getAudienceCardSpacing(context) * 0.8),

          // Statistiques principales avec layout compact et flexible
          Flexible(
            child: Container(
              padding: EdgeInsets.symmetric(
                vertical: _getAudienceCardSpacing(context) * 0.3,
                horizontal: context.elementSpacing * 0.4,
              ),
              decoration: BoxDecoration(
                color: Theme.of(context).brightness == Brightness.dark
                    ? AppThemeSystem.grey800
                    : AppThemeSystem.grey100,
                borderRadius: context.borderRadius(BorderRadiusType.medium),
              ),
              child: IntrinsicHeight(
                child: Row(
                  children: [
                    _buildAudienceStatItem(
                      context,
                      'Vues',
                      audience.seenPersons.toString(),
                      Icons.visibility_outlined,
                      AppThemeSystem.infoColor,
                    ),
                    Container(
                      width: 1,
                      height: double.infinity,
                      color: Theme.of(context).brightness == Brightness.dark
                          ? AppThemeSystem.grey700
                          : AppThemeSystem.grey300,
                    ),
                    _buildAudienceStatItem(
                      context,
                      'Clics',
                      audience.clickedPersons.toString(),
                      Icons.touch_app_outlined,
                      AppThemeSystem.successColor,
                    ),
                  ],
                ),
              ),
            ),
          ),

          SizedBox(height: _getAudienceCardSpacing(context) * 0.3),

          // Taux de clic compact et flexible
          Flexible(
            child: Container(
              width: double.infinity,
              padding: EdgeInsets.symmetric(
                horizontal: context.elementSpacing * 0.5,
                vertical: _getAudienceCardSpacing(context) * 0.25,
              ),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    _getPerformanceColor(audience.clickThroughRate)
                        .withValues(alpha: 0.1),
                    _getPerformanceColor(audience.clickThroughRate)
                        .withValues(alpha: 0.05),
                  ],
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                ),
                borderRadius: context.borderRadius(BorderRadiusType.medium),
                border: Border.all(
                  color: _getPerformanceColor(audience.clickThroughRate)
                      .withValues(alpha: 0.3),
                  width: 0.5,
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: Text(
                      'Taux de clic',
                      style: _getAudienceClickRateTextStyle(context),
                    ),
                  ),
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: context.elementSpacing / 4,
                      vertical: context.elementSpacing / 16,
                    ),
                    decoration: BoxDecoration(
                      color: _getPerformanceColor(audience.clickThroughRate),
                      borderRadius:
                          context.borderRadius(BorderRadiusType.small),
                    ),
                    child: Text(
                      '${audience.clickThroughRate.toStringAsFixed(1)}%',
                      style: _getAudienceClickRateValueStyle(context),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAudienceStatItem(BuildContext context, String label,
      String value, IconData icon, Color color) {
    return Expanded(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: context.elementSpacing / 6),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            // Compact icon and value row
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      icon,
                      color: color,
                      size: _getAudienceStatIconSize(context),
                    ),
                    SizedBox(width: 2),
                    Text(
                      value,
                      style: _getAudienceStatValueStyle(context),
                      textAlign: TextAlign.center,
                      overflow: TextOverflow.ellipsis,
                      maxLines: 1,
                    ),
                  ],
                ),
              ),
            ),
            // Compact label avec espacement minimal adaptatif - très réduit pour tablette
            SizedBox(height: context.deviceType == DeviceType.tablet ? 0.5 : 2),
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  style: _getAudienceStatLabelStyle(context),
                  textAlign: TextAlign.center,
                  overflow: TextOverflow.ellipsis,
                  maxLines: 1,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Color _getPerformanceColor(double ctr) {
    if (ctr >= 5.0) {
      return AppThemeSystem.successColor;
    } else if (ctr >= 2.0) {
      return AppThemeSystem.warningColor;
    } else {
      return AppThemeSystem.errorColor;
    }
  }

  // ==========================================
  // SECTION SUBSCRIPTION BANNER
  // ==========================================

  Widget _buildSubscriptionBanner(BuildContext context) {
    return Obx(() {
      final hasStorageSubscriptions =
          controller.activeStorageSubscriptions.isNotEmpty;

      if (!hasStorageSubscriptions) {
        return _buildDefaultStorageBanner(context);
      }

      return Container(
        width: double.infinity,
        padding: EdgeInsets.all(context.horizontalPadding),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [context.surfaceColor, AppThemeSystem.grey800],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: context.borderRadius(BorderRadiusType.large),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.2),
              blurRadius: context.elevation(ElevationType.medium),
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          children: [
            // Titre de la section
            Row(
              children: [
                Icon(
                  Icons.cloud_outlined,
                  color: AppThemeSystem.primaryColor,
                  size: _getSectionIconSize(context),
                ),
                SizedBox(width: context.horizontalPadding / 4),
                Text(
                  'vendor_dashboard.storage_spaces'.tr(),
                  style: context.h5.copyWith(
                    color: context.primaryTextColor,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            SizedBox(height: context.elementSpacing),

            // PageView pour les stockages avec hauteur dynamique
            SizedBox(
              height: _getStoragePageViewHeight(context),
              child: PageView.builder(
                controller: controller.storagePageController,
                itemCount: controller.activeStorageSubscriptions.length,
                onPageChanged: controller.changeStorageSubscription,
                physics: const BouncingScrollPhysics(),
                itemBuilder: (context, index) {
                  final subscription =
                      controller.activeStorageSubscriptions[index];
                  return _buildStorageBadgeContent(subscription, context);
                },
              ),
            ),

            // Indicateurs de page
            if (controller.activeStorageSubscriptions.length > 1)
              Padding(
                padding: EdgeInsets.only(top: context.elementSpacing / 2),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(
                    controller.activeStorageSubscriptions.length,
                    (index) => Container(
                      width: 6,
                      height: 6,
                      margin: const EdgeInsets.symmetric(horizontal: 2),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: controller.currentStorageIndex.value == index
                            ? AppThemeSystem.primaryColor
                            : AppThemeSystem.grey600,
                      ),
                    ),
                  ),
                ),
              ),

            // Bouton pour acheter un nouveau stockage
            SizedBox(height: context.elementSpacing),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () => Get.toNamed(Routes.PRICELIST),
                style: ElevatedButton.styleFrom(
                  backgroundColor:
                      AppThemeSystem.primaryColor.withValues(alpha: 0.2),
                  foregroundColor: AppThemeSystem.primaryColor,
                  padding:
                      EdgeInsets.symmetric(vertical: context.elementSpacing),
                  shape: RoundedRectangleBorder(
                    borderRadius: context.borderRadius(BorderRadiusType.medium),
                    side: BorderSide(
                        color:
                            AppThemeSystem.primaryColor.withValues(alpha: 0.5)),
                  ),
                ),
                icon: const Icon(Icons.add_circle_outline),
                label: Text(
                  'vendor_dashboard.buy_new_storage'.tr(),
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
        ),
      );
    });
  }

  Widget _buildStorageBadgeContent(
      Subscription subscription, BuildContext context) {
    final storageInfo = controller.getStorageInfo(subscription);
    final daysRemaining = controller.getDaysRemaining(subscription);
    final isExpiring = daysRemaining <= 7 && daysRemaining > 0;
    final isActive = controller.isSubscriptionActive(subscription);

    return Stack(
      children: [
        // Contenu principal
        Container(
          padding: EdgeInsets.all(_getStorageCardPadding(context)),
          margin: EdgeInsets.symmetric(horizontal: context.elementSpacing / 2),
          decoration: BoxDecoration(
            color: isActive ? AppThemeSystem.grey800 : context.surfaceColor,
            borderRadius: context.borderRadius(BorderRadiusType.medium),
            border: Border.all(
              color: !isActive
                  ? AppThemeSystem.infoColor.withValues(alpha: 0.5)
                  : isExpiring
                      ? AppThemeSystem.warningColor
                      : AppThemeSystem.primaryColor.withValues(alpha: 0.3),
              width: 1,
            ),
            gradient: !isActive
                ? LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      context.surfaceColor.withValues(alpha: 0.95),
                      AppThemeSystem.grey800.withValues(alpha: 0.9),
                      context.surfaceColor.withValues(alpha: 0.95),
                    ],
                  )
                : null,
            boxShadow: !isActive
                ? [
                    BoxShadow(
                      color: AppThemeSystem.infoColor.withValues(alpha: 0.1),
                      blurRadius: 8,
                      spreadRadius: 1,
                    ),
                  ]
                : null,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.start,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // En-tête avec nom et icône
              Row(
                children: [
                  Icon(
                    Icons.storage_rounded,
                    color: !isActive
                        ? AppThemeSystem.grey500
                        : isExpiring
                            ? AppThemeSystem.warningColor
                            : AppThemeSystem.primaryColor,
                    size: _getStorageIconSize(context),
                  ),
                  SizedBox(width: context.elementSpacing / 2),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          subscription.label ??
                              subscription.package?.name ??
                              'vendor_dashboard.storage_space'.tr(),
                          style: context.body2.copyWith(
                            color: isActive
                                ? AppThemeSystem.whiteColor
                                : AppThemeSystem.grey400,
                            fontWeight: FontWeight.w600,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (subscription.package?.name != null &&
                            subscription.label != subscription.package?.name)
                          Text(
                            subscription.package?.name ?? '',
                            style: context.caption.copyWith(
                              color: isActive
                                  ? AppThemeSystem.grey400
                                  : AppThemeSystem.grey600,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),

              SizedBox(height: context.elementSpacing),

              // Barre de progression
              ClipRRect(
                borderRadius: context.borderRadius(BorderRadiusType.small),
                child: LinearProgressIndicator(
                  value: subscription.storageAvailable > 0
                      ? subscription.storageUsed / subscription.storageAvailable
                      : 0,
                  backgroundColor: isActive
                      ? AppThemeSystem.grey700
                      : AppThemeSystem.grey800,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    !isActive
                        ? AppThemeSystem.grey600
                        : subscription.storageUsed /
                                    subscription.storageAvailable >
                                0.9
                            ? AppThemeSystem.warningColor
                            : AppThemeSystem.primaryColor,
                  ),
                  minHeight: _getStorageProgressHeight(context),
                ),
              ),

              SizedBox(height: _getStorageProgressHeight(context)),

              // Informations de stockage avec date alignée
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Info stockage à gauche
                  Text(
                    storageInfo,
                    style: context.caption.copyWith(
                      color: isActive
                          ? AppThemeSystem.grey300
                          : AppThemeSystem.grey500,
                    ),
                  ),
                  // Date d'expiration à droite
                  if (subscription.expiredDate != null)
                    Text(
                      isActive
                          ? 'vendor_dashboard.expires_on'.tr(namedArgs: {
                              'date': DateFormat('dd/MM/yyyy')
                                  .format(subscription.expiredDate!)
                            })
                          : 'vendor_dashboard.expired_on'.tr(namedArgs: {
                              'date': DateFormat('dd/MM/yyyy')
                                  .format(subscription.expiredDate!)
                            }),
                      style: context.caption.copyWith(
                        color: !isActive
                            ? AppThemeSystem.grey500
                            : daysRemaining > 7
                                ? AppThemeSystem.grey300
                                : daysRemaining > 0
                                    ? AppThemeSystem.warningColor
                                    : AppThemeSystem.errorColor,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                ],
              ),

              SizedBox(height: context.elementSpacing),

              // Boutons pour espaces actifs
              if (isActive)
                Row(
                  children: [
                    // Bouton Renommer à gauche
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () =>
                            controller.renameSubscription(subscription),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppThemeSystem.grey700,
                          foregroundColor: AppThemeSystem.whiteColor,
                          padding: EdgeInsets.symmetric(
                              vertical: _getStorageButtonPadding(context)),
                          shape: RoundedRectangleBorder(
                            borderRadius:
                                context.borderRadius(BorderRadiusType.small),
                          ),
                        ),
                        icon: Icon(Icons.edit,
                            size: _getStorageButtonIconSize(context)),
                        label: Text(
                          'vendor_dashboard.rename'.tr(),
                          style: context.body2.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),

                    SizedBox(width: context.elementSpacing / 2),

                    // Bouton Renouveler à droite
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () =>
                            _showRenewDialog(context, subscription),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppThemeSystem.primaryColor,
                          foregroundColor: AppThemeSystem.whiteColor,
                          padding: EdgeInsets.symmetric(
                              vertical: _getStorageButtonPadding(context)),
                          shape: RoundedRectangleBorder(
                            borderRadius:
                                context.borderRadius(BorderRadiusType.small),
                          ),
                        ),
                        icon: Icon(Icons.refresh,
                            size: _getStorageButtonIconSize(context)),
                        label: Text(
                          'vendor_dashboard.increase'.tr(),
                          style: context.body2.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),

              // Bouton renouveler si inactif (gelé)
              if (!isActive) ...{
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () => _showRenewDialog(context, subscription),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppThemeSystem.primaryColor,
                      foregroundColor: AppThemeSystem.whiteColor,
                      padding: EdgeInsets.symmetric(
                          vertical: _getStorageButtonPadding(context)),
                      shape: RoundedRectangleBorder(
                        borderRadius:
                            context.borderRadius(BorderRadiusType.small),
                      ),
                    ),
                    icon: Icon(Icons.refresh,
                        size: _getStorageButtonIconSize(context)),
                    label: Text(
                      'vendor_dashboard.renew'.tr(),
                      style: context.body2.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              },
            ],
          ),
        ),

        // Badge "Gelé" en haut à droite si inactif
        if (!isActive)
          Positioned(
            top: _getFrozenBadgeTop(context),
            right: _getFrozenBadgeRight(context),
            child: Container(
              padding: EdgeInsets.symmetric(
                horizontal: _getFrozenBadgePaddingH(context),
                vertical: _getFrozenBadgePaddingV(context),
              ),
              decoration: BoxDecoration(
                color: AppThemeSystem.infoColor,
                borderRadius: context.borderRadius(BorderRadiusType.medium),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.3),
                    blurRadius: 4,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.ac_unit,
                    color: AppThemeSystem.whiteColor,
                    size: _getFrozenIconSize(context),
                  ),
                  SizedBox(width: _getFrozenTextSpacing(context)),
                  Text(
                    'vendor_dashboard.frozen'.tr(),
                    style: context.caption.copyWith(
                      color: AppThemeSystem.whiteColor,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildDefaultStorageBanner(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(context.horizontalPadding),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppThemeSystem.infoColor,
            AppThemeSystem.infoColor.withValues(alpha: 0.8)
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: context.borderRadius(BorderRadiusType.large),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.2),
            blurRadius: context.elevation(ElevationType.medium),
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          Icon(
            Icons.cloud_off,
            color: AppThemeSystem.whiteColor,
            size: _getDefaultStorageIconSize(context),
          ),
          SizedBox(height: context.elementSpacing),
          Text(
            'vendor_dashboard.no_storage_space'.tr(),
            style: context.h5.copyWith(
              color: AppThemeSystem.whiteColor,
              fontWeight: FontWeight.bold,
            ),
            textAlign: TextAlign.center,
          ),
          SizedBox(height: context.elementSpacing / 2),
          Text(
            'vendor_dashboard.get_storage_description'.tr(),
            style: context.body2.copyWith(
              color: AppThemeSystem.whiteColor.withValues(alpha: 0.9),
            ),
            textAlign: TextAlign.center,
          ),
          SizedBox(height: context.elementSpacing),
          ElevatedButton.icon(
            onPressed: () => Get.toNamed(Routes.PRICELIST,
                arguments: {'section': 'storage'}),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppThemeSystem.whiteColor,
              foregroundColor: AppThemeSystem.infoColor,
              padding: EdgeInsets.symmetric(
                horizontal: context.horizontalPadding * 1.5,
                vertical: context.elementSpacing,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: context.borderRadius(BorderRadiusType.circular),
              ),
            ),
            icon: const Icon(Icons.rocket_launch),
            label: Text(
              'vendor_dashboard.get_storage_space'.tr(),
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // SECTION QR CODE
  // ==========================================

  Widget _buildQRSection(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(context.horizontalPadding),
      decoration: BoxDecoration(
        color: context.surfaceColor,
        borderRadius: context.borderRadius(BorderRadiusType.large),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.2),
            blurRadius: context.elevation(ElevationType.medium),
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: EdgeInsets.all(context.elementSpacing / 2),
                decoration: BoxDecoration(
                  color: AppThemeSystem.primaryColor.withValues(alpha: 0.2),
                  borderRadius: context.borderRadius(BorderRadiusType.small),
                ),
                child: Icon(
                  Icons.qr_code_scanner,
                  color: AppThemeSystem.primaryColor,
                  size: _getSectionIconSize(context),
                ),
              ),
              SizedBox(width: context.elementSpacing / 2),
              Text(
                'vendor_dashboard.qr_code_shop'.tr(),
                style: context.h5.copyWith(
                  color: context.primaryTextColor,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          SizedBox(height: context.elementSpacing / 2),
          // Texte explicatif
          Text(
            'vendor_dashboard.qr_code_description'.tr(),
            style: context.body2.copyWith(
              color: context.primaryTextColor.withValues(alpha: 0.7),
            ),
          ),
          SizedBox(height: context.elementSpacing),
          // QR Code au centre
          Center(
            child: Container(
              padding: EdgeInsets.all(context.elementSpacing),
              decoration: BoxDecoration(
                color: AppThemeSystem.whiteColor,
                borderRadius: context.borderRadius(BorderRadiusType.medium),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.1),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Obx(() => QrImageView(
                    data: controller.deepLink.value,
                    version: QrVersions.auto,
                    size: _getQRSize(context),
                    backgroundColor: AppThemeSystem.whiteColor,
                    eyeStyle: const QrEyeStyle(
                      eyeShape: QrEyeShape.square,
                      color: Colors.black,
                    ),
                    dataModuleStyle: const QrDataModuleStyle(
                      dataModuleShape: QrDataModuleShape.square,
                      color: Colors.black,
                    ),
                    embeddedImage: const AssetImage('assets/images/logo.png'),
                    embeddedImageStyle: QrEmbeddedImageStyle(
                      size: Size(
                          _getQRSize(context) * 0.2, _getQRSize(context) * 0.2),
                    ),
                  )),
            ),
          ),
          SizedBox(height: context.elementSpacing),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Bouton de partage
              GestureDetector(
                onTap: controller.shareAccountLink,
                child: Container(
                  padding: EdgeInsets.symmetric(
                      horizontal: context.horizontalPadding,
                      vertical: context.elementSpacing / 2),
                  decoration: BoxDecoration(
                    color: AppThemeSystem.primaryColor.withValues(alpha: 0.1),
                    borderRadius:
                        context.borderRadius(BorderRadiusType.circular),
                    border: Border.all(
                      color: AppThemeSystem.primaryColor.withValues(alpha: 0.3),
                      width: 1,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.share,
                        size: _getQRButtonIconSize(context),
                        color: AppThemeSystem.primaryColor,
                      ),
                      SizedBox(width: context.elementSpacing / 4),
                      Text(
                        'vendor_dashboard.share'.tr(),
                        style: context.body2.copyWith(
                          color: context.primaryTextColor,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              SizedBox(width: context.elementSpacing),
              // Bouton de copie
              GestureDetector(
                onTap: controller.copyShopLink,
                child: Container(
                  padding: EdgeInsets.all(context.elementSpacing / 2),
                  decoration: BoxDecoration(
                    color: Theme.of(context).brightness == Brightness.dark
                        ? AppThemeSystem.grey900
                        : AppThemeSystem.grey200,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: Theme.of(context).brightness == Brightness.dark
                          ? AppThemeSystem.grey700
                          : AppThemeSystem.grey400,
                      width: 1,
                    ),
                  ),
                  child: Icon(
                    Icons.copy,
                    size: _getQRButtonIconSize(context),
                    color: context.primaryTextColor,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ==========================================
  // SECTION PARAMÈTRES
  // ==========================================

  Widget _buildSettingsSection(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: context.surfaceColor,
        borderRadius: context.borderRadius(BorderRadiusType.large),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.2),
            blurRadius: context.elevation(ElevationType.medium),
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.only(
                left: context.horizontalPadding,
                top: context.elementSpacing,
                bottom: context.elementSpacing / 2),
            child: Text(
              'vendor_dashboard.settings'.tr(),
              style: context.h5.copyWith(
                color: context.primaryTextColor,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          _buildSettingsTile(
            'vendor_dashboard.shop_visibility'.tr(),
            'vendor_dashboard.shop_visible'.tr(),
            controller.isVisible,
            controller.toggleVisibility,
            context,
          ),
          Divider(color: AppThemeSystem.grey800, height: 1),
          ListTile(
            leading: Container(
              padding: EdgeInsets.all(context.elementSpacing),
              decoration: BoxDecoration(
                color: AppThemeSystem.primaryColor.withValues(alpha: 0.1),
                borderRadius: context.borderRadius(BorderRadiusType.small),
              ),
              child: Icon(
                Icons.help_outline,
                color: AppThemeSystem.primaryColor,
                size: _getSectionIconSize(context),
              ),
            ),
            title: Text(
              'vendor_dashboard.help_center'.tr(),
              style: context.h5.copyWith(
                color: context.primaryTextColor,
                fontWeight: FontWeight.bold,
              ),
            ),
            subtitle: Text(
              'vendor_dashboard.support_faq'.tr(),
              style: context.caption.copyWith(
                color: context.primaryTextColor.withValues(alpha: 0.6),
              ),
            ),
            trailing: Icon(
              Icons.arrow_forward_ios,
              color: context.primaryTextColor.withValues(alpha: 0.5),
              size: _getArrowIconSize(context),
            ),
            onTap: controller.navigateToHelpSupport,
          ),
          SizedBox(height: context.elementSpacing / 2),
        ],
      ),
    );
  }

  Widget _buildSettingsTile(
    String title,
    String subtitle,
    RxBool value,
    Function(bool) onChanged,
    BuildContext context,
  ) {
    return Obx(() => SwitchListTile(
          title: Text(
            title,
            style: context.h5.copyWith(
              color: context.primaryTextColor,
              fontWeight: FontWeight.bold,
            ),
          ),
          subtitle: Text(
            subtitle,
            style: context.caption.copyWith(
              color: context.primaryTextColor.withValues(alpha: 0.7),
            ),
          ),
          value: value.value,
          onChanged: onChanged,
          activeThumbColor: AppThemeSystem.primaryColor,
          activeTrackColor: AppThemeSystem.primaryColor.withValues(alpha: 0.3),
          inactiveThumbColor: AppThemeSystem.grey400,
          inactiveTrackColor: AppThemeSystem.grey700,
          secondary: Container(
            padding: EdgeInsets.all(_getSettingsIconPadding(context)),
            decoration: BoxDecoration(
              color: value.value
                  ? AppThemeSystem.primaryColor.withValues(alpha: 0.1)
                  : AppThemeSystem.grey800,
              borderRadius: context.borderRadius(BorderRadiusType.small),
            ),
            child: Icon(
              value.value ? Icons.visibility : Icons.visibility_off,
              color: value.value
                  ? AppThemeSystem.primaryColor
                  : AppThemeSystem.grey500,
              size: _getSettingsIconSize(context),
            ),
          ),
        ));
  }

  // ==========================================
  // DIALOGUES ET MODALES
  // ==========================================

  void _showRenewDialog(BuildContext context, Subscription subscription) {
    final TextEditingController phoneController = TextEditingController();

    Get.dialog(
      Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: EdgeInsets.symmetric(
          horizontal: _getDialogPadding(context),
          vertical: _getDialogPadding(context) * 2,
        ),
        child: Container(
          padding: EdgeInsets.all(_getDialogPadding(context)),
          decoration: BoxDecoration(
            color: AppThemeSystem.grey900,
            borderRadius: context.borderRadius(BorderRadiusType.large),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.3),
                blurRadius: 20,
                offset: Offset(0, 10),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // En-tête simplifié
              Row(
                children: [
                  Container(
                    padding: EdgeInsets.all(_getDialogIconPadding(context)),
                    decoration: BoxDecoration(
                      color: AppThemeSystem.primaryColor.withValues(alpha: 0.1),
                      borderRadius:
                          context.borderRadius(BorderRadiusType.medium),
                    ),
                    child: Icon(
                      Icons.refresh,
                      color: AppThemeSystem.primaryColor,
                      size: _getDialogIconSize(context),
                    ),
                  ),
                  SizedBox(width: context.elementSpacing),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'vendor_dashboard.renew_subscription'.tr(),
                          style: context.h6.copyWith(
                            color: AppThemeSystem.whiteColor,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(height: context.elementSpacing / 4),
                        Text(
                          subscription.label ??
                              subscription.package?.name ??
                              'vendor_dashboard.storage_space'.tr(),
                          style: context.body2.copyWith(
                            color: AppThemeSystem.grey400,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              SizedBox(height: context.sectionSpacing),

              // Info simplifiée
              Container(
                width: double.infinity,
                padding: EdgeInsets.all(context.horizontalPadding),
                decoration: BoxDecoration(
                  color: AppThemeSystem.primaryColor.withValues(alpha: 0.08),
                  borderRadius: context.borderRadius(BorderRadiusType.medium),
                  border: Border.all(
                    color: AppThemeSystem.primaryColor.withValues(alpha: 0.2),
                    width: 1,
                  ),
                ),
                child: Text(
                  'vendor_dashboard.renew_info'.tr(namedArgs: {
                    'price': subscription.package?.price.toString() ?? '0',
                    'days': subscription.package?.nbrDay.toString() ?? '30',
                  }),
                  style: context.body2.copyWith(
                    color: AppThemeSystem.grey300,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),

              SizedBox(height: context.elementSpacing),

              // Champ téléphone responsive
              TextField(
                controller: phoneController,
                keyboardType: TextInputType.phone,
                style: context.body1.copyWith(
                  color: AppThemeSystem.whiteColor,
                ),
                decoration: InputDecoration(
                  labelText: 'vendor_dashboard.phone_number'.tr(),
                  labelStyle: context.body2.copyWith(
                    color: AppThemeSystem.grey400,
                  ),
                  hintText: 'Ex: 690123456',
                  hintStyle: context.body2.copyWith(
                    color: AppThemeSystem.grey600,
                  ),
                  prefixIcon: Padding(
                    padding: EdgeInsets.all(context.elementSpacing),
                    child: Icon(
                      Icons.phone,
                      color: AppThemeSystem.primaryColor,
                      size: _getDialogIconSize(context) * 0.8,
                    ),
                  ),
                  filled: true,
                  fillColor: context.surfaceColor,
                  border: OutlineInputBorder(
                    borderRadius: context.borderRadius(BorderRadiusType.medium),
                    borderSide: BorderSide.none,
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: context.borderRadius(BorderRadiusType.medium),
                    borderSide: BorderSide(
                      color: AppThemeSystem.primaryColor,
                      width: 2,
                    ),
                  ),
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: context.horizontalPadding,
                    vertical: context.elementSpacing,
                  ),
                ),
              ),

              SizedBox(height: context.sectionSpacing),

              // Boutons responsive
              Row(
                children: [
                  // Bouton Annuler
                  Expanded(
                    child: TextButton(
                      onPressed: () => Get.back(),
                      style: TextButton.styleFrom(
                        padding: EdgeInsets.symmetric(
                          vertical: context.elementSpacing,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius:
                              context.borderRadius(BorderRadiusType.medium),
                        ),
                      ),
                      child: Text(
                        'cancel'.tr(),
                        style: context.body1.copyWith(
                          color: AppThemeSystem.grey400,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ),

                  SizedBox(width: context.elementSpacing),

                  // Bouton Confirmer
                  Expanded(
                    flex: 2,
                    child: ElevatedButton(
                      onPressed: () {
                        final phone = phoneController.text.trim();

                        // Validation du numéro
                        if (phone.isEmpty) {
                          Get.snackbar(
                            'user_info.error'.tr(),
                            'user_info.phone_required'.tr(),
                            backgroundColor: AppThemeSystem.errorColor,
                            colorText: AppThemeSystem.whiteColor,
                            snackPosition: SnackPosition.TOP,
                            margin: EdgeInsets.all(context.horizontalPadding),
                          );
                          return;
                        }

                        // Validation du format (9 chiffres pour le Cameroun)
                        if (phone.length != 9 ||
                            !RegExp(r'^[0-9]+$').hasMatch(phone)) {
                          Get.snackbar(
                            'user_info.error'.tr(),
                            'Numéro invalide. Entrez 9 chiffres sans espaces.',
                            backgroundColor: AppThemeSystem.errorColor,
                            colorText: AppThemeSystem.whiteColor,
                            snackPosition: SnackPosition.TOP,
                            margin: EdgeInsets.all(context.horizontalPadding),
                          );
                          return;
                        }

                        // Fermer le dialogue IMMÉDIATEMENT
                        Get.back();

                        // Lancer le renouvellement avec overlay
                        controller.renewSubscription(subscription, phone);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppThemeSystem.primaryColor,
                        foregroundColor: AppThemeSystem.whiteColor,
                        padding: EdgeInsets.symmetric(
                          vertical: context.elementSpacing,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius:
                              context.borderRadius(BorderRadiusType.medium),
                        ),
                        elevation: 2,
                      ),
                      child: Text(
                        'user_info.confirm'.tr(),
                        style: context.body1.copyWith(
                          fontWeight: FontWeight.bold,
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
    );
  }

  void _showCertificationDetails(
      BuildContext context, String certificationType) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        padding: EdgeInsets.all(context.horizontalPadding),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [AppThemeSystem.grey900, AppThemeSystem.grey800],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(AppThemeSystem.getBorderRadius(
                context, BorderRadiusType.large)),
            topRight: Radius.circular(AppThemeSystem.getBorderRadius(
                context, BorderRadiusType.large)),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 60,
              height: 5,
              decoration: BoxDecoration(
                color: AppThemeSystem.grey700,
                borderRadius: context.borderRadius(BorderRadiusType.medium),
              ),
            ),
            SizedBox(height: context.elementSpacing),
            Container(
              padding: EdgeInsets.all(context.horizontalPadding),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: _getCertificationGradient(certificationType),
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: context.borderRadius(BorderRadiusType.large),
                boxShadow: [
                  BoxShadow(
                    color: _getCertificationColor(certificationType)
                        .withValues(alpha: 0.3),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Icon(
                _getCertificationIcon(certificationType),
                color: AppThemeSystem.whiteColor,
                size: 50,
              ),
            ),
            SizedBox(height: context.elementSpacing),
            Text(
              '${_getCertificationLabel(certificationType)} ✓',
              style: context.h4.copyWith(
                color: AppThemeSystem.whiteColor,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: context.elementSpacing / 2),
            Text(
              _getCertificationDescription(certificationType),
              textAlign: TextAlign.center,
              style: context.body1.copyWith(
                color: AppThemeSystem.grey300,
              ),
            ),
            SizedBox(height: context.sectionSpacing),
          ],
        ),
      ),
    );
  }

  // ==========================================
  // FONCTIONS UTILITAIRES POUR LES CERTIFICATIONS
  // ==========================================

  Widget _buildCertificationBadge(String certificationType, double size) {
    return ShaderMask(
      shaderCallback: (bounds) {
        return LinearGradient(
          colors: _getCertificationGradient(certificationType),
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ).createShader(bounds);
      },
      child: Icon(
        _getCertificationIcon(certificationType),
        color: AppThemeSystem.whiteColor,
        size: size,
      ),
    );
  }

  IconData _getCertificationIcon(String certificationType) {
    switch (certificationType.toLowerCase()) {
      case 'eco':
        return Icons.eco;
      case 'vip':
        return Icons.workspace_premium;
      case 'classic':
      default:
        return Icons.verified;
    }
  }

  String _getCertificationLabel(String certificationType) {
    switch (certificationType.toLowerCase()) {
      case 'eco':
        return 'vendor_dashboard.certification_eco'.tr();
      case 'vip':
        return 'vendor_dashboard.certification_vip'.tr();
      case 'classic':
      default:
        return 'vendor_dashboard.certification_classic'.tr();
    }
  }

  Color _getCertificationColor(String certificationType) {
    switch (certificationType.toLowerCase()) {
      case 'eco':
        return AppThemeSystem.infoColor;
      case 'vip':
        return AppThemeSystem.warningColor;
      case 'classic':
      default:
        return AppThemeSystem.successColor;
    }
  }

  List<Color> _getCertificationGradient(String certificationType) {
    switch (certificationType.toLowerCase()) {
      case 'eco':
        return [
          AppThemeSystem.infoColor,
          AppThemeSystem.infoColor,
          AppThemeSystem.infoColor.withValues(alpha: 0.7)
        ];
      case 'vip':
        return [
          AppThemeSystem.warningColor,
          AppThemeSystem.warningColor,
          AppThemeSystem.warningColor.withValues(alpha: 0.7)
        ];
      case 'classic':
      default:
        return [
          AppThemeSystem.successColor,
          AppThemeSystem.successColor,
          AppThemeSystem.successColor.withValues(alpha: 0.7)
        ];
    }
  }

  String _getCertificationDescription(String certificationType) {
    switch (certificationType.toLowerCase()) {
      case 'eco':
        return 'vendor_dashboard.certification_eco_description'.tr();
      case 'vip':
        return 'vendor_dashboard.certification_vip_description'.tr();
      case 'classic':
      default:
        return 'vendor_dashboard.certification_classic_description'.tr();
    }
  }

  // ==========================================
  // MÉTHODES RESPONSIVES - TAILLES ET ESPACEMENTS
  // ==========================================

  // Section Profil
  double _getAvatarRadius(BuildContext context) {
    switch (context.deviceType) {
      case DeviceType.mobile:
        return 28;
      case DeviceType.tablet:
        return 35;
      case DeviceType.largeTablet:
        return 38;
      case DeviceType.iPadPro13:
        return 42;
      case DeviceType.desktop:
        return 40;
    }
  }

  double _getBadgePadding(BuildContext context) {
    return MediaQuery.of(context).size.width * 0.005;
  }

  double _getCertificationBadgeSize(BuildContext context) {
    return MediaQuery.of(context).size.width * 0.035;
  }

  double _getCertificationPaddingH(BuildContext context) {
    return MediaQuery.of(context).size.width * 0.02;
  }

  double _getCertificationPaddingV(BuildContext context) {
    return MediaQuery.of(context).size.width * 0.01;
  }

  double _getCertificationIconSize(BuildContext context) {
    return MediaQuery.of(context).size.width * 0.04;
  }

  double _getInfoIconSize(BuildContext context) {
    switch (context.deviceType) {
      case DeviceType.mobile:
        return 18;
      case DeviceType.tablet:
        return 22;
      case DeviceType.largeTablet:
        return 24;
      case DeviceType.iPadPro13:
        return 26;
      case DeviceType.desktop:
        return 24;
    }
  }

  // Section Statistiques - Note: _getStatsContainerHeight removed as we now use IntrinsicHeight

  double _getStatsCardPadding(BuildContext context) {
    switch (context.deviceType) {
      case DeviceType.mobile:
        return context.elementSpacing;
      case DeviceType.tablet:
        return context.elementSpacing * 0.8; // Réduit pour tablette
      case DeviceType.largeTablet:
        return context.elementSpacing * 0.85;
      case DeviceType.iPadPro13:
      case DeviceType.desktop:
        return context.elementSpacing;
    }
  }

  double _getStatsCardSpacing(BuildContext context) {
    switch (context.deviceType) {
      case DeviceType.mobile:
        return context.elementSpacing / 4;
      case DeviceType.tablet:
        return context.elementSpacing / 6; // Plus compact pour tablette
      case DeviceType.largeTablet:
        return context.elementSpacing / 5;
      case DeviceType.iPadPro13:
      case DeviceType.desktop:
        return context.elementSpacing / 4;
    }
  }

  double _getSectionIconSize(BuildContext context) {
    switch (context.deviceType) {
      case DeviceType.mobile:
        return 20;
      case DeviceType.tablet:
        return 22;
      case DeviceType.largeTablet:
        return 24;
      case DeviceType.iPadPro13:
        return 26;
      case DeviceType.desktop:
        return 24;
    }
  }

  double _getStatIconSize(BuildContext context) {
    switch (context.deviceType) {
      case DeviceType.mobile:
        return 18;
      case DeviceType.tablet:
        return 20;
      case DeviceType.largeTablet:
        return 22;
      case DeviceType.iPadPro13:
        return 24;
      case DeviceType.desktop:
        return 22;
    }
  }

  TextStyle _getStatValueStyle(BuildContext context) {
    switch (context.deviceType) {
      case DeviceType.mobile:
        return context.body2.copyWith(
          color: context.primaryTextColor,
          fontWeight: FontWeight.bold,
        );
      case DeviceType.tablet:
      case DeviceType.largeTablet:
      case DeviceType.iPadPro13:
      case DeviceType.desktop:
        return context.h6.copyWith(
          color: context.primaryTextColor,
          fontWeight: FontWeight.bold,
        );
    }
  }

  // Section Audiences
  double _getAudienceListHeight(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;
    switch (context.deviceType) {
      case DeviceType.mobile:
        return (screenHeight * 0.18).clamp(140, 180);
      case DeviceType.tablet:
        return (screenHeight * 0.14).clamp(120, 160); // Augmenté de 0.12 à 0.14
      case DeviceType.largeTablet:
        return (screenHeight * 0.15).clamp(130, 170); // Augmenté de 0.13 à 0.15
      case DeviceType.iPadPro13:
        return (screenHeight * 0.16).clamp(150, 190); // Augmenté de 0.14 à 0.16
      case DeviceType.desktop:
        return (screenHeight * 0.17).clamp(170, 210); // Augmenté de 0.15 à 0.17
    }
  }

  double _getAudienceStateHeight(BuildContext context) {
    switch (context.deviceType) {
      case DeviceType.mobile:
        return 120;
      case DeviceType.tablet:
        return 100; // Réduit pour tablette
      case DeviceType.largeTablet:
      case DeviceType.iPadPro13:
      case DeviceType.desktop:
        return 110;
    }
  }

  double _getEmptyStateIconSize(BuildContext context) {
    switch (context.deviceType) {
      case DeviceType.mobile:
        return 28;
      case DeviceType.tablet:
        return 32;
      case DeviceType.largeTablet:
      case DeviceType.iPadPro13:
      case DeviceType.desktop:
        return 36;
    }
  }

  double _getAudienceCardWidth(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    switch (context.deviceType) {
      case DeviceType.mobile:
        // Adaptation pour les très petits écrans iPhone
        if (screenWidth < 375) {
          return (screenWidth * 0.86)
              .clamp(260, 320); // Plus adaptatif pour petits écrans
        }
        return (screenWidth * 0.82).clamp(280, 350);
      case DeviceType.tablet:
        return (screenWidth * 0.45).clamp(320, 420); // Augmenté de 0.42 à 0.45
      case DeviceType.largeTablet:
        return (screenWidth * 0.40).clamp(340, 440); // Augmenté de 0.38 à 0.40
      case DeviceType.iPadPro13:
        return (screenWidth * 0.37).clamp(360, 470); // Augmenté de 0.35 à 0.37
      case DeviceType.desktop:
        return (screenWidth * 0.34).clamp(370, 500); // Augmenté de 0.32 à 0.34
    }
  }

  double _getAudienceCardPadding(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    switch (context.deviceType) {
      case DeviceType.mobile:
        // Padding plus compact pour très petits écrans
        return screenWidth < 375
            ? context.horizontalPadding * 0.6
            : context.horizontalPadding * 0.7;
      case DeviceType.tablet:
        return context.horizontalPadding * 0.5; // Réduit de 0.55 à 0.5
      case DeviceType.largeTablet:
        return context.horizontalPadding * 0.55; // Réduit de 0.6 à 0.55
      case DeviceType.iPadPro13:
        return context.horizontalPadding * 0.6; // Réduit de 0.65 à 0.6
      case DeviceType.desktop:
        return context.horizontalPadding * 0.65; // Réduit de 0.7 à 0.65
    }
  }

  double _getAudienceCardSpacing(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    switch (context.deviceType) {
      case DeviceType.mobile:
        // Espacement plus compact pour très petits écrans
        return screenWidth < 375
            ? context.elementSpacing * 0.5
            : context.elementSpacing * 0.6;
      case DeviceType.tablet:
        return context.elementSpacing * 0.3; // Encore plus réduit de 0.4 à 0.3
      case DeviceType.largeTablet:
        return context.elementSpacing * 0.35; // Réduit de 0.45 à 0.35
      case DeviceType.iPadPro13:
        return context.elementSpacing * 0.4; // Réduit de 0.5 à 0.4
      case DeviceType.desktop:
        return context.elementSpacing * 0.45; // Réduit de 0.55 à 0.45
    }
  }

  double _getAudienceCardIconSize(BuildContext context) {
    switch (context.deviceType) {
      case DeviceType.mobile:
        return 14;
      case DeviceType.tablet:
        return 16;
      case DeviceType.largeTablet:
        return 17;
      case DeviceType.iPadPro13:
        return 18;
      case DeviceType.desktop:
        return 19;
    }
  }

  double _getAudienceStatIconSize(BuildContext context) {
    switch (context.deviceType) {
      case DeviceType.mobile:
        return 12;
      case DeviceType.tablet:
        return 10;
      case DeviceType.largeTablet:
        return 12;
      case DeviceType.iPadPro13:
        return 14;
      case DeviceType.desktop:
        return 15;
    }
  }

  TextStyle _getAudienceStatValueStyle(BuildContext context) {
    switch (context.deviceType) {
      case DeviceType.mobile:
        return context.caption.copyWith(
          color: context.primaryTextColor,
          fontWeight: FontWeight.bold,
          fontSize: 14,
        );
      case DeviceType.tablet:
        return context.caption.copyWith(
          color: context.primaryTextColor,
          fontWeight: FontWeight.bold,
          fontSize: 12,
        );
      case DeviceType.largeTablet:
        return context.body2.copyWith(
          color: context.primaryTextColor,
          fontWeight: FontWeight.bold,
          fontSize: 14,
        );
      case DeviceType.iPadPro13:
      case DeviceType.desktop:
        return context.body2.copyWith(
          color: context.primaryTextColor,
          fontWeight: FontWeight.bold,
          fontSize: 15,
        );
    }
  }

  TextStyle _getAudienceStatLabelStyle(BuildContext context) {
    switch (context.deviceType) {
      case DeviceType.mobile:
        return context.caption.copyWith(
          color: context.secondaryTextColor,
          fontWeight: FontWeight.w500,
          fontSize: 10,
        );
      case DeviceType.tablet:
        return context.caption.copyWith(
          color: context.secondaryTextColor,
          fontWeight: FontWeight.w500,
          fontSize: 8,
        );
      case DeviceType.largeTablet:
        return context.caption.copyWith(
          color: context.secondaryTextColor,
          fontWeight: FontWeight.w500,
          fontSize: 9,
        );
      case DeviceType.iPadPro13:
      case DeviceType.desktop:
        return context.caption.copyWith(
          color: context.secondaryTextColor,
          fontWeight: FontWeight.w500,
          fontSize: 10,
        );
    }
  }

  TextStyle _getAudienceCardTitleStyle(BuildContext context) {
    switch (context.deviceType) {
      case DeviceType.mobile:
        return context.caption.copyWith(
          color: context.primaryTextColor,
          fontWeight: FontWeight.bold,
          fontSize: 13,
        );
      case DeviceType.tablet:
        return context.body2.copyWith(
          color: context.primaryTextColor,
          fontWeight: FontWeight.bold,
          fontSize: 14,
        );
      case DeviceType.largeTablet:
      case DeviceType.iPadPro13:
      case DeviceType.desktop:
        return context.body2.copyWith(
          color: context.primaryTextColor,
          fontWeight: FontWeight.bold,
          fontSize: 15,
        );
    }
  }

  TextStyle _getAudienceClickRateTextStyle(BuildContext context) {
    switch (context.deviceType) {
      case DeviceType.mobile:
        return context.caption.copyWith(
          color: context.primaryTextColor.withValues(alpha: 0.8),
          fontWeight: FontWeight.w500,
          fontSize: 10,
        );
      case DeviceType.tablet:
        return context.caption.copyWith(
          color: context.primaryTextColor.withValues(alpha: 0.8),
          fontWeight: FontWeight.w500,
          fontSize: 11,
        );
      case DeviceType.largeTablet:
      case DeviceType.iPadPro13:
      case DeviceType.desktop:
        return context.body2.copyWith(
          color: context.primaryTextColor.withValues(alpha: 0.8),
          fontWeight: FontWeight.w500,
          fontSize: 12,
        );
    }
  }

  TextStyle _getAudienceClickRateValueStyle(BuildContext context) {
    switch (context.deviceType) {
      case DeviceType.mobile:
        return context.caption.copyWith(
          color: AppThemeSystem.whiteColor,
          fontWeight: FontWeight.bold,
          fontSize: 10,
        );
      case DeviceType.tablet:
        return context.caption.copyWith(
          color: AppThemeSystem.whiteColor,
          fontWeight: FontWeight.bold,
          fontSize: 11,
        );
      case DeviceType.largeTablet:
      case DeviceType.iPadPro13:
      case DeviceType.desktop:
        return context.body2.copyWith(
          color: AppThemeSystem.whiteColor,
          fontWeight: FontWeight.bold,
          fontSize: 12,
        );
    }
  }

  // Section Storage
  double _getStoragePageViewHeight(BuildContext context) {
    switch (context.deviceType) {
      case DeviceType.mobile:
        return MediaQuery.of(context).size.height * 0.21;
      case DeviceType.tablet:
        return MediaQuery.of(context).size.height *
            0.16; // Réduit pour tablette
      case DeviceType.largeTablet:
        return MediaQuery.of(context).size.height * 0.15;
      case DeviceType.iPadPro13:
        return MediaQuery.of(context).size.height * 0.14;
      case DeviceType.desktop:
        return MediaQuery.of(context).size.height * 0.13;
    }
  }

  double _getStorageCardPadding(BuildContext context) {
    return context.horizontalPadding * 0.75;
  }

  double _getStorageIconSize(BuildContext context) {
    switch (context.deviceType) {
      case DeviceType.mobile:
        return 24;
      case DeviceType.tablet:
        return 26;
      case DeviceType.largeTablet:
        return 28;
      case DeviceType.iPadPro13:
      case DeviceType.desktop:
        return 30;
    }
  }

  double _getStorageProgressHeight(BuildContext context) {
    return MediaQuery.of(context).size.height * 0.008;
  }

  double _getStorageButtonPadding(BuildContext context) {
    return MediaQuery.of(context).size.height * 0.01;
  }

  double _getStorageButtonIconSize(BuildContext context) {
    return MediaQuery.of(context).size.width * 0.04;
  }

  double _getDefaultStorageIconSize(BuildContext context) {
    switch (context.deviceType) {
      case DeviceType.mobile:
        return 40;
      case DeviceType.tablet:
        return 45;
      case DeviceType.largeTablet:
      case DeviceType.iPadPro13:
      case DeviceType.desktop:
        return 50;
    }
  }

  // Badge Frozen
  double _getFrozenBadgeTop(BuildContext context) {
    return MediaQuery.of(context).size.height * 0.01;
  }

  double _getFrozenBadgeRight(BuildContext context) {
    return MediaQuery.of(context).size.width * 0.04;
  }

  double _getFrozenBadgePaddingH(BuildContext context) {
    return MediaQuery.of(context).size.width * 0.03;
  }

  double _getFrozenBadgePaddingV(BuildContext context) {
    return MediaQuery.of(context).size.height * 0.005;
  }

  double _getFrozenIconSize(BuildContext context) {
    return MediaQuery.of(context).size.width * 0.035;
  }

  double _getFrozenTextSpacing(BuildContext context) {
    return MediaQuery.of(context).size.width * 0.015;
  }

  // Section QR
  double _getQRSize(BuildContext context) {
    switch (context.deviceType) {
      case DeviceType.mobile:
        return 160.0;
      case DeviceType.tablet:
        return 180.0;
      case DeviceType.largeTablet:
        return 190.0;
      case DeviceType.iPadPro13:
        return 200.0;
      case DeviceType.desktop:
        return 200.0;
    }
  }

  double _getQRButtonIconSize(BuildContext context) {
    switch (context.deviceType) {
      case DeviceType.mobile:
        return 16;
      case DeviceType.tablet:
      case DeviceType.largeTablet:
      case DeviceType.iPadPro13:
      case DeviceType.desktop:
        return 20;
    }
  }

  // Section Paramètres
  double _getSettingsIconPadding(BuildContext context) {
    return MediaQuery.of(context).size.width * 0.02;
  }

  double _getSettingsIconSize(BuildContext context) {
    return MediaQuery.of(context).size.width * 0.05;
  }

  double _getArrowIconSize(BuildContext context) {
    switch (context.deviceType) {
      case DeviceType.mobile:
        return 16;
      case DeviceType.tablet:
      case DeviceType.largeTablet:
      case DeviceType.iPadPro13:
      case DeviceType.desktop:
        return 18;
    }
  }

  // Dialogues
  double _getDialogPadding(BuildContext context) {
    final size = MediaQuery.of(context).size;
    return size.width * 0.05;
  }

  double _getDialogIconPadding(BuildContext context) {
    final size = MediaQuery.of(context).size;
    return size.width * 0.02;
  }

  double _getDialogIconSize(BuildContext context) {
    final size = MediaQuery.of(context).size;
    return size.width * 0.06;
  }
}
