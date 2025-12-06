// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:get/get.dart' hide Trans;
import 'package:easy_localization/easy_localization.dart';
import 'package:eachat/app/data/models/ngoma_location.dart';
import 'package:eachat/app/utils/theme/app_theme_system.dart';
import '../controllers/localisationsettings_controller.dart';

class LocalisationsettingsView extends GetView<LocalisationsettingsController> {
  const LocalisationsettingsView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.backgroundColor,
      appBar: AppBar(
        backgroundColor: context.backgroundColor,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: context.primaryTextColor),
          onPressed: () => Get.back(),
        ),
        title: Text(
          'location_settings.location_settings'.tr(),
          style: context.h5.copyWith(color: context.primaryTextColor),
        ),
        centerTitle: true,
      ),
      body: Obx(() {
        // Montrer un indicateur de chargement simple
        if (controller.isLoading.value) {
          return Center(
            child: Column(
              mainAxisSize:
                  MainAxisSize.min, // Évite les contraintes illimitées
              children: [
                CircularProgressIndicator(
                  valueColor: AlwaysStoppedAnimation<Color>(
                      AppThemeSystem.primaryColor),
                ),
                SizedBox(height: 16),
                Text(
                  'location_settings.loading_locations'.tr(),
                  style: TextStyle(color: context.primaryTextColor),
                ),
              ],
            ),
          );
        }

        // Contenu principal, avec contraintes définies
        return SafeArea(
          child: RefreshIndicator(
            onRefresh: () async {
              await controller.loadUserLocations();
            },
            child: LayoutBuilder(builder: (context, constraints) {
              return SingleChildScrollView(
                // Contraintes explicites pour éviter les erreurs de layout
                padding: EdgeInsets.zero,
                physics: AlwaysScrollableScrollPhysics(),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: constraints.maxHeight,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize
                        .min, // Évite les Row/Column avec taille illimitée
                    children: [
                      _buildHeader(context),
                      SizedBox(height: context.sectionSpacing),
                      _buildDefaultLocationSection(context),
                      SizedBox(height: context.sectionSpacing),
                      _buildAdditionalLocationsSection(context),
                      SizedBox(height: context.sectionSpacing * 2),
                    ],
                  ),
                ),
              );
            }),
          ),
        );
      }),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppThemeSystem.primaryColor.withValues(alpha: 0.2),
            context.backgroundColor.withValues(alpha: 0.0)
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: context.borderRadius(BorderRadiusType.large),
        border: Border.all(
            color: AppThemeSystem.primaryColor.withValues(alpha: 0.2)),
      ),
      child: Column(
        mainAxisSize:
            MainAxisSize.min, // Important pour éviter les erreurs de layout
        children: [
          Icon(Icons.location_on, color: AppThemeSystem.primaryColor, size: 48),
          const SizedBox(height: 16),
          Text('location_settings.manage_locations'.tr(),
              style: context.h4.copyWith(color: context.primaryTextColor)),
          const SizedBox(height: 8),
          Text('location_settings.location_description'.tr(),
              textAlign: TextAlign.center,
              style: context.body1.copyWith(color: context.secondaryTextColor)),

          // Indicateur de limite
          const SizedBox(height: 16),
          Obx(() => Row(
                mainAxisSize: MainAxisSize
                    .min, // Important pour éviter les erreurs de layout
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    controller.isAccountCertified.value
                        ? Icons.verified
                        : Icons.info_outline,
                    color: controller.isAccountCertified.value
                        ? AppThemeSystem.warningColor
                        : context.secondaryTextColor,
                    size: 16,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    controller.isAccountCertified.value
                        ? 'location_settings.locations_used'.tr(namedArgs: {
                            'current':
                                controller.availableLocations.length.toString()
                          })
                        : 'location_settings.certification_required'.tr(),
                    style: context.caption.copyWith(
                      color: controller.isAccountCertified.value
                          ? AppThemeSystem.warningColor
                          : context.secondaryTextColor,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ],
              )),
        ],
      ),
    );
  }

  Widget _buildDefaultLocationSection(BuildContext context) {
    return Obx(() {
      final defaultLoc = controller.defaultLocation.value;
      final availableLocs = controller.availableLocations;

      return Container(
        width: double
            .infinity, // Fixe la largeur pour éviter les contraintes illimitées
        margin: const EdgeInsets.symmetric(horizontal: 16),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: context.surfaceColor,
          borderRadius: context.borderRadius(BorderRadiusType.large),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min, // Critique pour éviter les erreurs
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min, // Important
              children: [
                Icon(Icons.home_outlined, color: AppThemeSystem.primaryColor),
                const SizedBox(width: 8),
                Expanded(
                  // Utilisation d'Expanded pour éviter les contraintes illimitées
                  child: Text('location_settings.default_location'.tr(),
                      style: context.subtitle1.copyWith(
                        color: context.primaryTextColor,
                        fontWeight: FontWeight.bold,
                      )),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Si pas de locations disponibles
            if (availableLocs.isEmpty)
              SizedBox(
                width: double.infinity, // Fixe la largeur
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.location_off,
                      color: context.secondaryTextColor,
                      size: 48,
                    ),
                    SizedBox(height: 16),
                    Text(
                      'location_settings.no_locations_available'.tr(),
                      style: context.subtitle1.copyWith(
                        color: context.secondaryTextColor,
                      ),
                    ),
                    SizedBox(height: 16),
                    ElevatedButton.icon(
                      onPressed: () => Get.toNamed('/mapdecision'),
                      icon: Icon(Icons.add_location_alt),
                      label: Text('location_settings.add_location'.tr()),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppThemeSystem.primaryColor,
                      ),
                    ),
                  ],
                ),
              )
            // Si des locations existent: afficher le dropdown
            else if (defaultLoc != null)
              SizedBox(
                width: double.infinity, // Fixe la largeur
                child: DropdownButtonFormField<Location>(
                  isExpanded:
                      true, // Important pour éviter les problèmes de contraintes
                  value: defaultLoc,
                  dropdownColor: context.surfaceColor,
                  decoration: InputDecoration(
                    filled: true,
                    fillColor: context.surfaceColor,
                    border: OutlineInputBorder(
                      borderRadius:
                          context.borderRadius(BorderRadiusType.medium),
                    ),
                    contentPadding:
                        EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  ),
                  items: availableLocs.map((location) {
                    return DropdownMenuItem<Location>(
                      value: location,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            location.isDefault
                                ? Icons.location_on
                                : Icons.location_on_outlined,
                            color: location.isDefault
                                ? AppThemeSystem.primaryColor
                                : context.secondaryTextColor,
                            size: 16,
                          ),
                          SizedBox(width: 8),
                          Flexible(
                            // Flexible au lieu d'Expanded
                            child: Text(
                              location.name,
                              style: TextStyle(color: context.primaryTextColor),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                  onChanged: (location) {
                    if (location != null && !location.isDefault) {
                      controller.updateDefaultLocation(location);
                    }
                  },
                ),
              ),

            // Note informative
            if (availableLocs.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                'location_settings.note_default_location_cannot_delete'.tr(),
                style: context.caption.copyWith(
                  color: context.secondaryTextColor,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ],
          ],
        ),
      );
    });
  }

  Widget _buildAdditionalLocationsSection(BuildContext context) {
    return Obx(() {
      final additionalLocs = controller.additionalLocations;
      final isAccountCertified = controller.isAccountCertified.value;

      return Container(
        width: double.infinity, // Fixe la largeur
        margin: const EdgeInsets.symmetric(horizontal: 16),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: context.surfaceColor,
          borderRadius: context.borderRadius(BorderRadiusType.large),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min, // Important
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.add_location_alt_outlined,
                    color: AppThemeSystem.primaryColor),
                const SizedBox(width: 8),
                Expanded(
                  child: Text('location_settings.additional_locations'.tr(),
                      style: context.subtitle1.copyWith(
                        color: context.primaryTextColor,
                        fontWeight: FontWeight.bold,
                      )),
                ),
                if (isAccountCertified)
                  Tooltip(
                    message: 'post_view.certified_account'.tr(),
                    child: Icon(Icons.verified,
                        color: AppThemeSystem.warningColor),
                  )
                else
                  Tooltip(
                    message: 'location_settings.certification_required'.tr(),
                    child: Icon(Icons.lock, color: context.secondaryTextColor),
                  ),
              ],
            ),
            const SizedBox(height: 16),

            // Liste des localisations additionnelles
            if (additionalLocs.isEmpty)
              Container(
                width: double.infinity,
                alignment: Alignment.center,
                padding: const EdgeInsets.all(16.0),
                child: Text(
                  isAccountCertified
                      ? 'location_settings.no_additional_locations'.tr()
                      : 'location_settings.certify_account_add_locations'.tr(),
                  style: context.body2.copyWith(
                    color: context.secondaryTextColor,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              )
            else
              // Utiliser une liste de widgets au lieu de ListView.separated pour éviter les problèmes de mise en page
              Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (int i = 0; i < additionalLocs.length; i++) ...[
                    if (i > 0) Divider(color: context.borderColor, height: 24),
                    _buildLocationItem(context, additionalLocs[i]),
                  ],
                ],
              ),

            const SizedBox(height: 24),

            // Bouton d'ajout avec indicateur de statut
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                icon: Icon(Icons.add_location_alt,
                    color: AppThemeSystem.whiteColor),
                label: Text(
                  'location_settings.add_location'.tr(),
                  style: TextStyle(
                    color: AppThemeSystem.whiteColor,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: isAccountCertified
                      ? AppThemeSystem.primaryColor
                      : context.secondaryTextColor,
                  disabledBackgroundColor: context.secondaryTextColor,
                  minimumSize: Size(double.infinity, 50),
                  shape: RoundedRectangleBorder(
                    borderRadius: context.borderRadius(BorderRadiusType.medium),
                  ),
                ),
                onPressed: isAccountCertified
                    ? controller.addNewLocation
                    : controller.showCertificationRequired,
              ),
            ),

            // Texte de statut sous le bouton
            if (!isAccountCertified)
              Padding(
                padding: const EdgeInsets.only(top: 8.0),
                child: Center(
                  child: Text(
                    'location_settings.certified_account_required_add_locations'
                        .tr(),
                    style: context.caption.copyWith(
                      color: context.secondaryTextColor,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ),
              ),
          ],
        ),
      );
    });
  }

  Widget _buildLocationItem(BuildContext context, Location location) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Nom de localisation et actions
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.location_on,
                  color: AppThemeSystem.primaryColor, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  location.name,
                  style: context.subtitle1
                      .copyWith(color: context.primaryTextColor),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              // Bouton Modifier
              SizedBox(
                width: 40,
                height: 40,
                child: IconButton(
                  icon: Icon(Icons.edit,
                      color: AppThemeSystem.infoColor, size: 20),
                  onPressed: () => controller.editLocation(location),
                  tooltip: 'edit'.tr(),
                  padding: EdgeInsets.all(4),
                ),
              ),
              const SizedBox(width: 4),
              // Bouton Supprimer (désactivé si c'est la localisation par défaut)
              SizedBox(
                width: 40,
                height: 40,
                child: IconButton(
                  icon: Icon(
                    Icons.delete,
                    color: location.isDefault
                        ? context.secondaryTextColor
                        : AppThemeSystem.errorColor,
                    size: 20,
                  ),
                  onPressed: location.isDefault
                      ? null // Désactivé si c'est la localisation par défaut
                      : () {
                          final index = controller.availableLocations
                              .indexWhere((loc) => loc.id == location.id);
                          if (index != -1) {
                            controller.removeLocation(index);
                          }
                        },
                  tooltip: location.isDefault
                      ? 'cannot_delete_default_location_tooltip'.tr()
                      : 'delete'.tr(),
                  padding: EdgeInsets.all(4),
                ),
              ),
            ],
          ),

          // Bouton pour définir comme localisation par défaut (uniquement si ce n'est pas déjà la localisation par défaut)
          if (!location.isDefault) ...[
            const SizedBox(height: 8),
            InkWell(
              onTap: () => controller.updateDefaultLocation(location),
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.home,
                        size: 16, color: AppThemeSystem.primaryColor),
                    SizedBox(width: 8),
                    Text(
                      'location_settings.set_as_default_location'.tr(),
                      style: TextStyle(color: AppThemeSystem.primaryColor),
                    ),
                  ],
                ),
              ),
            ),
          ] else ...[
            // Afficher un badge "Par défaut" si c'est la localisation par défaut
            const SizedBox(height: 8),
            Container(
              padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: AppThemeSystem.primaryColor.withValues(alpha: 0.2),
                borderRadius: context.borderRadius(BorderRadiusType.medium),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.check_circle,
                      color: AppThemeSystem.primaryColor, size: 12),
                  SizedBox(width: 4),
                  Text(
                    'default_location'.tr(),
                    style: context.caption.copyWith(
                      color: AppThemeSystem.primaryColor,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
