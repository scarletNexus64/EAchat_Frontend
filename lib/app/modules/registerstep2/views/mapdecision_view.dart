import 'package:flutter/material.dart';
import 'package:get/get.dart' hide Trans;
import 'package:easy_localization/easy_localization.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:sliding_up_panel/sliding_up_panel.dart';
import 'package:flutter_typeahead/flutter_typeahead.dart';
import 'package:eachat/app/utils/theme/app_theme_system.dart';
import '../controllers/mapdecision_controller.dart';

class MapDecisionView extends GetView<MapdecisionController> {
  const MapDecisionView({super.key});

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    // Ajustement dynamique des hauteurs du panneau en fonction de la taille de l'écran
    final double panelMinHeight =
        size.height * 0.08; // Hauteur minimale proportionnelle à l'écran
    final double panelMaxHeight =
        size.height * 0.28; // Légèrement plus grand pour s'adapter au contenu

    return Scaffold(
      backgroundColor: context.backgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: AppThemeSystem.tertiaryColor),
          onPressed: () => Get.back(),
        ),
        title: Obx(() => Text(
              controller.isEditMode.value
                  ? 'map.modify_location'.tr()
                  : 'map.select_your_location'.tr(),
              style: TextStyle(
                color: context.primaryTextColor,
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
            )),
        centerTitle: true,
        actions: [
          // Indicateur de mode hors ligne
          Obx(() => controller.isOffline.value
              ? Container(
                  margin: EdgeInsets.only(right: 16),
                  child: Icon(
                    Icons.signal_wifi_off,
                    color: Colors.orange,
                  ),
                )
              : SizedBox.shrink()),
        ],
      ),
      body: Stack(
        children: [
          // Fond avec la couleur de l'application pour éviter l'écran noir
          Container(
            color: context.backgroundColor,
          ),

          // Corps principal avec la carte
          SlidingUpPanel(
            controller: controller.panelController,
            minHeight: panelMinHeight,
            maxHeight: panelMaxHeight,
            defaultPanelState: PanelState.OPEN, // Panneau ouvert par défaut
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.3),
                blurRadius: 10,
                spreadRadius: 1,
              ),
            ],
            onPanelSlide: (position) {
              controller.panelExpanded.value = position > 0.1;
            },
            color: context.surfaceColor,
            panel: _buildPanelContent(context, size),
            collapsed: _buildCollapsedPanel(context), // État réduit du panneau
            body: _buildMapWithControls(context, size, panelMinHeight),
          ),

          // Message de mode hors ligne
          Obx(() => controller.isOffline.value
              ? Positioned(
                  top: 70,
                  left: 0,
                  right: 0,
                  child: Container(
                    margin: EdgeInsets.symmetric(
                        horizontal: context.horizontalPadding),
                    padding: EdgeInsets.symmetric(
                        horizontal: context.horizontalPadding,
                        vertical: context.elementSpacing * 0.5),
                    decoration: BoxDecoration(
                      color: Colors.orange.withValues(alpha: 0.9),
                      borderRadius:
                          context.borderRadius(BorderRadiusType.small),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.signal_wifi_off, color: Colors.white),
                        SizedBox(width: context.elementSpacing * 0.5),
                        Expanded(
                          child: Text(
                            'map.offline_mode_limited'.tr(),
                            style:
                                context.caption.copyWith(color: Colors.white),
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              : SizedBox.shrink()),
        ],
      ),
    );
  }

  // Panneau réduit qui n'affiche que la poignée
  Widget _buildCollapsedPanel(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: context.surfaceColor,
        borderRadius: context.borderRadius(BorderRadiusType.large),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Poignée du panneau uniquement
          Center(
            child: Container(
              margin: EdgeInsets.only(top: context.elementSpacing),
              width: context.elementSpacing * 2.5,
              height: 5,
              decoration: BoxDecoration(
                color: Colors.grey[600],
                borderRadius: context.borderRadius(BorderRadiusType.small),
              ),
            ),
          ),
          // Texte d'aide discret
          Padding(
            padding: EdgeInsets.only(top: context.elementSpacing),
            child: Text(
              'map.swipe_up_to_modify'.tr(),
              style: context.caption.copyWith(
                color: context.primaryTextColor.withValues(alpha: 0.6),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMapWithControls(
      BuildContext context, Size size, double panelMinHeight) {
    return Stack(
      children: [
        // Google Map
        Positioned.fill(
          child: ClipRRect(
            // Le ClipRRect aide parfois avec les problèmes de rendu
            borderRadius: BorderRadius.zero,
            child: Obx(() => GoogleMap(
                  initialCameraPosition: controller.cameraPosition.value,
                  myLocationEnabled: true,
                  myLocationButtonEnabled: false,
                  zoomControlsEnabled: false,
                  compassEnabled: true,
                  mapToolbarEnabled: false,
                  markers: controller.markers,
                  onMapCreated: (GoogleMapController googleMapController) {
                    controller.onMapCreated(googleMapController);
                  },
                  onTap: controller.onMapTap,
                )),
          ),
        ),

        // Message d'erreur si la carte ne se charge pas
        Obx(() => controller.mapError.value.isNotEmpty
            ? Center(
                child: Container(
                  padding: EdgeInsets.all(16),
                  margin: EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.red.withValues(alpha: 0.8),
                    borderRadius: context.borderRadius(BorderRadiusType.small),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.error_outline, color: Colors.white, size: 48),
                      SizedBox(height: 16),
                      Text(
                        'map.map_loading_error'.tr(),
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                        ),
                      ),
                      SizedBox(height: 8),
                      Text(
                        controller.mapError.value,
                        style: context.body1.copyWith(color: Colors.white),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              )
            : SizedBox.shrink()),

        // Barre de recherche thème sombre
        Positioned(
          top: controller.isOffline.value
              ? 120
              : 16, // Ajuster la position si mode hors ligne
          left: context.horizontalPadding,
          right: context.horizontalPadding,
          child: Container(
            decoration: BoxDecoration(
              color: context.surfaceColor, // Thème sombre
              borderRadius: context.borderRadius(BorderRadiusType.medium),
              border: Border.all(
                color: controller.isOffline.value
                    ? Colors.orange.withValues(alpha: 0.5)
                    : AppThemeSystem.primaryColor.withValues(alpha: 0.2),
                width: 1.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.2),
                  spreadRadius: 1,
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: TypeAheadField<Map<String, dynamic>>(
              controller: controller.searchController,
              builder: (context, controller, focusNode) {
                return TextField(
                  controller: controller,
                  focusNode: focusNode,
                  style:
                      context.body1.copyWith(color: context.primaryTextColor),
                  decoration: InputDecoration(
                    hintText: 'map.search_place'.tr(),
                    hintStyle: context.body1.copyWith(
                        color: context.primaryTextColor.withValues(alpha: 0.6)),
                    prefixIcon: Icon(
                      Icons.search,
                      color: AppThemeSystem.primaryColor,
                      size: 24,
                    ),
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: context.horizontalPadding,
                      vertical: context.elementSpacing,
                    ),
                  ),
                );
              },
              suggestionsCallback: (pattern) async {
                if (pattern.length < 3) return [];
                return await controller.searchPlaces(pattern);
              },
              itemBuilder: (context, suggestion) {
                return Container(
                  color:
                      context.surfaceColor, // Fond sombre pour les suggestions
                  child: ListTile(
                    leading: Icon(Icons.location_on,
                        color: AppThemeSystem.primaryColor),
                    title: Text(
                      suggestion['name'] ?? 'common.unknown_place'.tr(),
                      style: context.body1
                          .copyWith(color: context.primaryTextColor),
                    ),
                    subtitle: Text(
                      suggestion['address'] ?? '',
                      style: context.body2.copyWith(
                          color:
                              context.primaryTextColor.withValues(alpha: 0.7)),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                );
              },
              onSelected: (suggestion) {
                controller.onPlaceSelected(suggestion);
              },
              decorationBuilder: (context, child) {
                return Material(
                  elevation: 8.0,
                  borderRadius: context.borderRadius(BorderRadiusType.small),
                  color: context.surfaceColor, // Thème sombre
                  child: child,
                );
              },
            ),
          ),
        ),

        // Bouton flottant de géolocalisation
        Positioned(
          right: context.horizontalPadding,
          bottom: size.height *
              0.35, // Position ajustée en fonction de la taille de l'écran
          child: FloatingActionButton(
            onPressed: controller.centerOnUserLocation,
            backgroundColor: AppThemeSystem.primaryColor,
            elevation: 4,
            mini: false,
            child: Icon(
              Icons.my_location,
              color: Colors.white,
            ),
          ),
        ),

        // Contrôles de zoom avec thème sombre
        Positioned(
          right: context.horizontalPadding,
          bottom: panelMinHeight + 16, // Position juste au-dessus du panneau
          child: Container(
            decoration: BoxDecoration(
              color: context.surfaceColor, // Thème sombre
              borderRadius: context.borderRadius(BorderRadiusType.medium),
              border: Border.all(
                color: AppThemeSystem.primaryColor.withValues(alpha: 0.2),
                width: 1,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.3),
                  spreadRadius: 1,
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              children: [
                Material(
                  color: Colors.transparent,
                  child: InkWell(
                    borderRadius: BorderRadius.only(
                      topLeft: Radius.circular(12),
                      topRight: Radius.circular(12),
                    ),
                    onTap: controller.zoomIn,
                    child: Container(
                      padding: EdgeInsets.all(context.elementSpacing * 0.75),
                      child: Icon(
                        Icons.add,
                        color: Colors.white, // Blanc pour contraste
                        size: 26,
                      ),
                    ),
                  ),
                ),
                Divider(
                    height: 1,
                    thickness: 1,
                    color: Colors.grey[850]), // Séparateur plus sombre
                Material(
                  color: Colors.transparent,
                  child: InkWell(
                    borderRadius: BorderRadius.only(
                      bottomLeft: Radius.circular(12),
                      bottomRight: Radius.circular(12),
                    ),
                    onTap: controller.zoomOut,
                    child: Container(
                      padding: EdgeInsets.all(context.elementSpacing * 0.75),
                      child: Icon(
                        Icons.remove,
                        color: Colors.white, // Blanc pour contraste
                        size: 26,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),

        // Indicateur de chargement
        Obx(() => controller.isLoading.value
            ? Container(
                color: Colors.black.withValues(alpha: 0.5),
                child: Center(
                  child: CircularProgressIndicator(
                    color: AppThemeSystem.primaryColor,
                  ),
                ),
              )
            : SizedBox.shrink()),
      ],
    );
  }

  Widget _buildPanelContent(BuildContext context, Size size) {
    // Calculs de tailles responsives
    double buttonHeight =
        size.height * 0.06; // Hauteur responsive pour le bouton
    buttonHeight = buttonHeight.clamp(
        45.0, 54.0); // Limites min/max pour la hauteur du bouton

    double horizontalPadding =
        size.width * 0.05; // Marges horizontales proportionnelles
    double verticalPadding =
        size.height * 0.015; // Marges verticales proportionnelles

    return Container(
      // Couleur de fond
      color: context.surfaceColor,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Poignée du panneau modernisée
          Center(
            child: Container(
              margin: EdgeInsets.only(
                  top: context.elementSpacing * 0.75,
                  bottom: context.elementSpacing * 0.5),
              width: context.elementSpacing * 2.5,
              height: 5,
              decoration: BoxDecoration(
                color: Colors.grey[600],
                borderRadius: context.borderRadius(BorderRadiusType.small),
              ),
            ),
          ),

          // Contenu scrollable pour éviter les débordements
          Expanded(
            child: SingleChildScrollView(
              physics: BouncingScrollPhysics(),
              padding: EdgeInsets.fromLTRB(horizontalPadding, verticalPadding,
                  horizontalPadding, horizontalPadding),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Champ de texte
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.grey[800]
                          ?.withValues(alpha: 0.3), // Couleur plus grisée
                      borderRadius:
                          context.borderRadius(BorderRadiusType.medium),
                      border: Border.all(
                        color: Colors.grey[700]?.withValues(alpha: 0.5) ??
                            Colors.grey, // Bordure grisée
                        width: 1,
                      ),
                    ),
                    child: TextFormField(
                      controller: controller.placeNameController,
                      enabled: false, // Désactiver le champ
                      readOnly: true, // Lecture seule
                      style: context.body1.copyWith(
                        color: context.primaryTextColor.withValues(alpha: 0.8),
                      ),
                      decoration: InputDecoration(
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: context.horizontalPadding,
                          vertical: context.elementSpacing,
                        ),
                        border: InputBorder.none,
                        hintText: 'map.enter_place_name'.tr(),
                        hintStyle: context.body1.copyWith(
                          color:
                              context.primaryTextColor.withValues(alpha: 0.5),
                        ),
                        suffixIcon: Icon(
                          Icons.edit_location_alt_outlined,
                          color:
                              context.primaryTextColor.withValues(alpha: 0.6),
                          size: 22,
                        ),
                      ),
                    ),
                  ),

                  SizedBox(height: context.elementSpacing * 0.75),
                  Obx(() => controller.isOffline.value
                      ? Container(
                          width: double.infinity,
                          padding:
                              EdgeInsets.all(context.elementSpacing * 0.75),
                          decoration: BoxDecoration(
                            color: Colors.grey[900]?.withValues(alpha: 0.3),
                            borderRadius:
                                context.borderRadius(BorderRadiusType.small),
                            border: Border.all(
                              color: Colors.orange.withValues(alpha: 0.3),
                              width: 1,
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(Icons.info_outline,
                                      color: Colors.orange, size: 14),
                                  SizedBox(
                                      width: context.elementSpacing * 0.375),
                                  Text(
                                    'map.offline_mode_coordinates'.tr(),
                                    style: context.caption.copyWith(
                                      color: Colors.orange[300],
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                              SizedBox(height: context.elementSpacing * 0.375),
                              Text(
                                "Lat: ${controller.latitude.toStringAsFixed(6)}, Lng: ${controller.longitude.toStringAsFixed(6)}",
                                style: context.caption.copyWith(
                                  color: Colors.white,
                                  fontFamily: 'Courier',
                                ),
                              ),
                            ],
                          ),
                        )
                      : SizedBox.shrink()),

                  SizedBox(height: context.elementSpacing),
                  Row(
                    children: [
                      Icon(
                        Icons.location_on,
                        color: context.primaryTextColor.withValues(alpha: 0.7),
                        size: 16,
                      ),
                      SizedBox(width: context.elementSpacing * 0.5),
                      Expanded(
                        child: Text(
                          'map.your_shop_or_meeting_place'.tr(),
                          style: context.caption.copyWith(
                            color:
                                context.primaryTextColor.withValues(alpha: 0.6),
                          ),
                        ),
                      ),
                    ],
                  ),

                  // Espace minimum avant le bouton
                  SizedBox(height: size.height * 0.03),
                ],
              ),
            ),
          ),

          // Bouton de confirmation en bas avec padding responsive
          SafeArea(
            // Utilisation de SafeArea pour éviter les débordements sous la barre système
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                  horizontalPadding,
                  0,
                  horizontalPadding,
                  horizontalPadding > 12 ? horizontalPadding : 12),
              child: SizedBox(
                width: double.infinity,
                height: buttonHeight,
                child: ElevatedButton(
                  onPressed: controller.confirmSelection,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppThemeSystem.primaryColor,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius:
                          context.borderRadius(BorderRadiusType.medium),
                    ),
                    elevation: 5,
                    padding: EdgeInsets.symmetric(
                      vertical: size.height * 0.012,
                    ),
                    shadowColor:
                        AppThemeSystem.primaryColor.withValues(alpha: 0.5),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.check_circle,
                        color: Colors.white,
                        size: size.width < 340
                            ? 18
                            : 22, // Taille d'icône responsive
                      ),
                      SizedBox(width: context.elementSpacing * 0.625),
                      Flexible(
                        child: Text(
                          controller.isEditMode.value
                              ? 'map.validate_modification'.tr()
                              : 'map.validate_location'.tr(),
                          overflow:
                              TextOverflow.ellipsis, // Pour les petits écrans
                          style: context.button.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
