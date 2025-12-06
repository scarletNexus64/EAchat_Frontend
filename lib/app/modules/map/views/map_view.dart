import 'package:flutter/material.dart';
import 'package:get/get.dart' hide Trans;
import 'package:easy_localization/easy_localization.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:eachat/app/data/core/api_constants.dart';
import 'package:eachat/app/modules/map/controllers/map_controller.dart';
import 'package:eachat/app/routes/app_pages.dart';
import 'package:eachat/app/utils/theme/app_theme_system.dart';
import 'package:eachat/app/utils/translation_helper.dart';
import 'package:flutter_svg/flutter_svg.dart';

class MapView extends GetView<NgomaMapController> {
  const MapView({super.key});

  @override
  Widget build(BuildContext context) {
    // Important: use GetBuilder instead of Obx
    return GetBuilder<NgomaMapController>(
      builder: (_) {
        // First check if user is logged in - non-reactive check
        if (!controller.isUserLoggedIn) {
          return _buildLoginPrompt();
        }

        return Scaffold(
          body: Stack(
            children: [
              // Map layer
              _buildMap(),

              // UI overlay layers
              Positioned(
                top: 50,
                left: 10,
                right: 10,
                child: Column(
                  children: [
                    _buildSearchBar(context),
                    const SizedBox(height: 5),
                    _buildCategoryFilter(),
                  ],
                ),
              ),

              // Route stop button
              if (controller.showRoute) _buildStopRouteButton(),

              // Loading indicator
              if (controller.isLoading) _buildLoadingIndicator(),

              // Selected vendor bottom sheet
              if (controller.selectedVendor != null)
                _buildVendorBottomSheet(context),

              // My location button (moved higher)
              Positioned(
                bottom: 300, // Position higher up from the bottom
                right: 16,
                child: FloatingActionButton(
                  heroTag: "location",
                  backgroundColor: AppThemeSystem.primaryColor,
                  onPressed: controller.getCurrentLocation,
                  child: const Icon(Icons.my_location, color: Colors.white),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildMap() {
    return GoogleMap(
      initialCameraPosition: controller.initialCameraPosition,
      onMapCreated: controller.onMapCreated,
      mapType: MapType.normal,
      myLocationEnabled: false,
      myLocationButtonEnabled: false,
      compassEnabled: true,
      zoomControlsEnabled: false,
      markers: controller.markers,
      polylines: controller.polylines,
      onTap: (position) {
        // Close bottom sheet if open and tap is on map
        if (controller.selectedVendor != null) {
          controller.selectedVendor = null;
          controller.update();
        }

        // Also hide autocomplete if open
        if (controller.showAutocomplete) {
          controller.showAutocomplete = false;
          controller.update();
        }

        // And hide keyboard if open
        FocusManager.instance.primaryFocus?.unfocus();
      },
    );
  }

  Widget _buildSearchBar(BuildContext context) {
    return Column(
      children: [
        // Search input
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: Theme.of(context).brightness == Brightness.dark
                ? AppThemeSystem.darkCardColor
                : Colors.white,
            borderRadius: BorderRadius.circular(25),
            boxShadow: [
              BoxShadow(
                color: Colors.black26,
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: TextField(
            controller: controller.searchController,
            style: TextStyle(
              color: Theme.of(context).brightness == Brightness.dark
                  ? Colors.white
                  : Colors.black,
            ),
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: 'search_user'.tr(),
              hintStyle: TextStyle(
                  color: context.secondaryTextColor.withValues(alpha: 0.7)),
              prefixIcon: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12.0),
                child: Icon(Icons.search, color: context.secondaryTextColor),
              ),
              suffixIcon: ValueListenableBuilder<TextEditingValue>(
                valueListenable: controller.searchController,
                builder: (context, value, child) {
                  return value.text.isNotEmpty
                      ? IconButton(
                          icon: Icon(Icons.clear,
                              color: context.secondaryTextColor),
                          onPressed: () {
                            controller.searchController.clear();
                            controller.filteredVendors = controller.vendors;
                            controller.showAutocomplete = false;
                            controller.update();
                            FocusScope.of(context).unfocus();
                          },
                        )
                      : const SizedBox.shrink();
                },
              ),
              border: InputBorder.none,
            ),
            onChanged: (value) {
              controller.searchVendors(value);
            },
            onSubmitted: (value) {
              if (value.isNotEmpty) {
                controller.searchVendors(value);
                controller.showAutocomplete = false;
                controller.update();
                FocusScope.of(context).unfocus();
              }
            },
          ),
        ),

        // Autocomplete suggestions
        if (controller.showAutocomplete) _buildAutocompleteResults(context),
      ],
    );
  }

  Widget _buildAutocompleteResults(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 4),
      constraints: const BoxConstraints(maxHeight: 200),
      decoration: BoxDecoration(
        color: Theme.of(context).brightness == Brightness.dark
            ? AppThemeSystem.darkCardColor
            : Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.2),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: controller.isSearching
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(12.0),
                child: CircularProgressIndicator(),
              ),
            )
          : controller.autocompleteResults.isEmpty
              ? Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: Text(
                    'no_results'.tr(),
                    style: TextStyle(color: context.secondaryTextColor),
                    textAlign: TextAlign.center,
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  shrinkWrap: true,
                  itemCount: controller.autocompleteResults.length,
                  separatorBuilder: (context, index) => Divider(
                    color: context.borderColor,
                    height: 1,
                    indent: 12,
                    endIndent: 12,
                  ),
                  itemBuilder: (context, index) {
                    final suggestion = controller.autocompleteResults[index];
                    final bool isUsername = suggestion.startsWith('@');

                    return ListTile(
                      dense: true,
                      leading: Icon(
                        isUsername ? Icons.person : Icons.category,
                        color: AppThemeSystem.primaryColor,
                        size: 20,
                      ),
                      title: Text(
                        suggestion,
                        style: TextStyle(
                          color: Theme.of(context).brightness == Brightness.dark
                              ? Colors.white
                              : Colors.black,
                          fontWeight:
                              isUsername ? FontWeight.bold : FontWeight.normal,
                        ),
                      ),
                      onTap: () async {
                        await controller.selectAutocompleteResult(suggestion);
                        FocusScope.of(context).unfocus();
                      },
                    );
                  },
                ),
    );
  }

  Widget _buildCategoryFilter() {
    return SizedBox(
      height: 46,
      child: Obx(() => controller.isCategoriesLoading.value
          ? Center(
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(
                      3,
                      (index) => Container(
                            width: 80,
                            height: 30,
                            margin: const EdgeInsets.symmetric(horizontal: 4),
                            decoration: BoxDecoration(
                              color: Colors.grey[800]!.withValues(alpha: 0.5),
                              borderRadius: BorderRadius.circular(20),
                            ),
                          )),
                ),
              ),
            )
          : AnimatedOpacity(
              opacity: controller.isLoading ? 0.5 : 1.0,
              duration: const Duration(milliseconds: 300),
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: controller.categories.length + 1,
                itemBuilder: (context, index) {
                  // Votre code existant...
                  if (index == controller.categories.length) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Obx(() => Container(
                            margin: const EdgeInsets.symmetric(vertical: 3),
                            child: controller.isOfflineMode.value
                                ? FilterChip(
                                    avatar: const Icon(
                                      Icons.cloud_off,
                                      size: 16,
                                      color: Colors.white70,
                                    ),
                                    label: Text('offline'.tr()),
                                    backgroundColor:
                                        Colors.grey.withValues(alpha: 0.7),
                                    onSelected: (_) {
                                      Get.snackbar(
                                        'offline_mode'.tr(),
                                        'login_to_modify_categories'.tr(),
                                        backgroundColor: Colors.orange,
                                        colorText: Colors.white,
                                      );
                                    },
                                    labelStyle:
                                        const TextStyle(color: Colors.white70),
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8, vertical: 8),
                                    elevation: 1,
                                    shadowColor:
                                        Colors.grey.withValues(alpha: 0.3),
                                  )
                                : FilterChip(
                                    avatar: const Icon(
                                      Icons.add,
                                      size: 16,
                                      color: Colors.white,
                                    ),
                                    label: Text('add'.tr()),
                                    backgroundColor: AppThemeSystem.primaryColor
                                        .withValues(alpha: 0.7),
                                    onSelected: (_) => controller.openTagView(),
                                    labelStyle:
                                        const TextStyle(color: Colors.white),
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8, vertical: 8),
                                    elevation: 2,
                                    shadowColor: AppThemeSystem.primaryColor
                                        .withValues(alpha: 0.3),
                                  ),
                          )),
                    );
                  }

                  // Regular category chip
                  final category = controller.categories[index];
                  final translatedName =
                      TranslationHelper.getCategoryDisplayName(category);
                  final isSelected =
                      controller.selectedCategory == translatedName;

                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: TweenAnimationBuilder<double>(
                      tween: Tween<double>(begin: 0.8, end: 1.0),
                      duration: Duration(milliseconds: 200 + (index * 50)),
                      builder: (context, scale, child) {
                        return Transform.scale(
                          scale: scale,
                          child: child,
                        );
                      },
                      child: Container(
                        margin: const EdgeInsets.symmetric(vertical: 3),
                        child: FilterChip(
                          selected: isSelected,
                          showCheckmark: false,
                          label: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              // Icône
                              SizedBox(
                                width: 16,
                                height: 16,
                                child: category.logo.isNotEmpty
                                    ? SvgPicture.network(
                                        category.logo.startsWith('http')
                                            ? category.logo
                                            : "${ApiConstants.mediaBaseUrl}${category.logo}",
                                        width: 16,
                                        height: 16,
                                        fit: BoxFit.contain,
                                        colorFilter: ColorFilter.mode(
                                          isSelected
                                              ? Colors.white
                                              : const Color.fromARGB(
                                                  255, 233, 230, 230),
                                          BlendMode.srcIn,
                                        ),
                                        placeholderBuilder: (context) =>
                                            SizedBox(
                                          width: 16,
                                          height: 16,
                                          child: CircularProgressIndicator(
                                            color: AppThemeSystem.primaryColor,
                                            strokeWidth: 1,
                                          ),
                                        ),
                                      )
                                    : Icon(
                                        Icons.circle,
                                        color: isSelected
                                            ? Colors.white
                                            : const Color.fromARGB(
                                                255, 233, 230, 230),
                                        size: 16,
                                      ),
                              ),
                              const SizedBox(width: 6),
                              // Texte
                              Text(translatedName),
                              const SizedBox(width: 1),
                            ],
                          ),
                          onSelected: (_) async =>
                              await controller.filterByCategory(translatedName),
                          backgroundColor: AppThemeSystem.darkCardColor,
                          selectedColor: AppThemeSystem.primaryColor,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 8),
                          labelStyle: TextStyle(
                            color: isSelected
                                ? Colors.white
                                : const Color.fromARGB(255, 233, 230, 230),
                            fontWeight: isSelected
                                ? FontWeight.bold
                                : FontWeight.normal,
                          ),
                          elevation: isSelected ? 3 : 1,
                          shadowColor: isSelected
                              ? AppThemeSystem.primaryColor
                                  .withValues(alpha: 0.4)
                              : Colors.black.withValues(alpha: 0.2),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                            side: BorderSide(
                              color: isSelected
                                  ? AppThemeSystem.primaryColor
                                  : Colors.transparent,
                              width: 1,
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            )),
    );
  }

  Widget _buildStopRouteButton() {
    return Positioned(
      top: 150,
      right: 10,
      child: FloatingActionButton.small(
        heroTag: "stopRoute",
        backgroundColor: const Color.fromARGB(255, 134, 59, 53),
        onPressed: controller.stopRoute,
        child: const Icon(Icons.close, color: Colors.white),
      ),
    );
  }

  Widget _buildLoadingIndicator() {
    return Container(
      color: Colors.black.withValues(alpha: 0.3),
      child: Center(
        child: CircularProgressIndicator(
          color: AppThemeSystem.primaryColor,
        ),
      ),
    );
  }

  Widget _buildVendorBottomSheet(BuildContext context) {
    final vendor = controller.selectedVendor!;
    final isCurrentUser = controller.isCurrentUserVendor(vendor.id);

    return Positioned(
      bottom: 0,
      left: 0,
      right: 0,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutQuint,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Theme.of(context).brightness == Brightness.dark
              ? AppThemeSystem.darkCardColor
              : Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.4),
              blurRadius: 15,
              offset: const Offset(0, -3),
              spreadRadius: 2,
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Handle
            Center(
              child: Container(
                width: 40,
                height: 5,
                margin: const EdgeInsets.only(bottom: 18),
                decoration: BoxDecoration(
                  color: context.borderColor,
                  borderRadius: BorderRadius.circular(2.5),
                ),
              ),
            ),

            // Vendor header
            Row(
              children: [
                // Profile picture with colored border
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: vendor.isCertified
                          ? vendor.markerColor
                          : context.secondaryTextColor,
                      width: 2.5,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: vendor.isCertified
                            ? vendor.markerColor.withValues(alpha: 0.3)
                            : Colors.black.withValues(alpha: 0.2),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: ClipOval(
                    child: controller.isLoadingProfileImage
                        // Indicateur de chargement pour la photo
                        ? Center(
                            child: SizedBox(
                              width: 30,
                              height: 30,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  vendor.isCertified
                                      ? vendor.markerColor
                                      : context.secondaryTextColor,
                                ),
                              ),
                            ),
                          )
                        // Image du profil ou icône par défaut
                        : vendor.imageUrl != null
                            ? Image.network(
                                vendor.imageUrl!,
                                fit: BoxFit.cover,
                                width: 56,
                                height: 56,
                                loadingBuilder:
                                    (context, child, loadingProgress) {
                                  if (loadingProgress == null) return child;
                                  return Center(
                                    child: SizedBox(
                                      width: 30,
                                      height: 30,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        value: loadingProgress
                                                    .expectedTotalBytes !=
                                                null
                                            ? loadingProgress
                                                    .cumulativeBytesLoaded /
                                                loadingProgress
                                                    .expectedTotalBytes!
                                            : null,
                                        valueColor:
                                            AlwaysStoppedAnimation<Color>(
                                          vendor.isCertified
                                              ? vendor.markerColor
                                              : context.secondaryTextColor,
                                        ),
                                      ),
                                    ),
                                  );
                                },
                                errorBuilder: (context, error, stackTrace) {
                                  return Container(
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: vendor.isCertified
                                          ? vendor.markerColor
                                              .withValues(alpha: 0.1)
                                          : Theme.of(context).brightness ==
                                                  Brightness.dark
                                              ? Colors.grey[800]
                                              : Colors.grey[200],
                                    ),
                                    child: Icon(
                                      isCurrentUser
                                          ? Icons.person_pin_circle
                                          : Icons.person,
                                      color: vendor.isCertified
                                          ? vendor.markerColor
                                          : context.secondaryTextColor,
                                      size: 32,
                                    ),
                                  );
                                },
                              )
                            : Container(
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: vendor.isCertified
                                      ? vendor.markerColor
                                          .withValues(alpha: 0.1)
                                      : context.surfaceColor
                                          .withValues(alpha: 0.5),
                                ),
                                child: Icon(
                                  isCurrentUser
                                      ? Icons.person_pin_circle
                                      : Icons.person,
                                  color: vendor.isCertified
                                      ? vendor.markerColor
                                      : Colors.grey[400],
                                  size: 32,
                                ),
                              ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              isCurrentUser ? 'your_shop'.tr() : vendor.name,
                              style: TextStyle(
                                color: context.primaryTextColor,
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 0.2,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          // Certification badge
                          if (vendor.isCertified)
                            Container(
                              margin: const EdgeInsets.only(left: 8),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: vendor.markerColor,
                                borderRadius: BorderRadius.circular(10),
                                boxShadow: [
                                  BoxShadow(
                                    color: vendor.markerColor
                                        .withValues(alpha: 0.3),
                                    blurRadius: 4,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    vendor.certificationType ==
                                            CertificationType.vip
                                        ? Icons.workspace_premium
                                        : vendor.certificationType ==
                                                CertificationType.eco
                                            ? Icons.eco
                                            : Icons.check_circle,
                                    color: Colors.white,
                                    size: 12,
                                  ),
                                  const SizedBox(width: 3),
                                  Text(
                                    vendor.certificationLabel ??
                                        'certified'.tr(),
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 5),
                      Text(
                        isCurrentUser
                            ? 'current_position'.tr()
                            : vendor.category,
                        style: TextStyle(
                          color: context.secondaryTextColor,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            // Divider
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Container(
                height: 1,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Colors.transparent,
                      vendor.isCertified
                          ? vendor.markerColor.withValues(alpha: 0.3)
                          : context.borderColor,
                      vendor.isCertified
                          ? vendor.markerColor.withValues(alpha: 0.3)
                          : context.borderColor,
                      Colors.transparent,
                    ],
                    stops: const [0.0, 0.2, 0.8, 1.0],
                  ),
                ),
              ),
            ),

            // Specific content depending on marker type
            isCurrentUser
                ? _buildCurrentUserBottomSheetContent(context)
                : _buildRegularVendorBottomSheetContent(context, vendor),
          ],
        ),
      ),
    );
  }

  // Content for current user's location
  Widget _buildCurrentUserBottomSheetContent(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Informative message in a design frame
        Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            color: Colors.blue.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: Colors.blue.withValues(alpha: 0.3),
              width: 1,
            ),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.blue.withValues(alpha: 0.2),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.info_outline,
                  color: Colors.blue,
                  size: 22,
                ),
              ),
              const SizedBox(width: 15),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'modify_this_location'.tr(),
                      style: TextStyle(
                        color: context.primaryTextColor,
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      'can_modify_in_settings'.tr(),
                      style: TextStyle(
                        color: context.secondaryTextColor,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // Content for regular vendors
  Widget _buildRegularVendorBottomSheetContent(
      BuildContext context, VendorMarker vendor) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Vendor information
        if (vendor.isCertified)
          Container(
            margin: const EdgeInsets.only(bottom: 16),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: vendor.markerColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: vendor.markerColor.withValues(alpha: 0.3),
                width: 1,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  vendor.certificationType == CertificationType.vip
                      ? Icons.workspace_premium
                      : vendor.certificationType == CertificationType.eco
                          ? Icons.eco
                          : Icons.verified_user,
                  color: vendor.markerColor,
                  size: 22,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    vendor.certificationType == CertificationType.vip
                        ? 'premium_certified_seller'.tr()
                        : vendor.certificationType == CertificationType.eco
                            ? 'eco_certified_seller'.tr()
                            : 'secure_certified_seller'.tr(),
                    style: TextStyle(
                      color: context.primaryTextColor.withValues(alpha: 0.9),
                      fontSize: 13,
                    ),
                  ),
                ),
              ],
            ),
          ),

        // Action buttons - First row
        Row(
          children: [
            Expanded(
              child: ElevatedButton.icon(
                onPressed: () => controller.calculateRoute(vendor.location),
                icon: const Icon(Icons.directions, color: Colors.white),
                label: Text('itinerary'.tr()),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppThemeSystem.primaryColor,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  elevation: 2,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
          ],
        ),

        const SizedBox(height: 12),

        // Contact buttons - Second row
        Row(
          children: [
            Expanded(
              child: ElevatedButton.icon(
                onPressed: () => controller.contactVendorCall(vendor.id),
                icon: const Icon(Icons.call, color: Colors.white),
                label: const Text('Phone'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppThemeSystem.primaryColor,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  elevation: 2,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ElevatedButton.icon(
                onPressed: () => controller.contactVendorWhatsApp(vendor.id),
                icon: SvgPicture.asset(
                  'assets/icons/whatsapp.svg',
                  width: 20,
                  height: 20,
                  colorFilter: const ColorFilter.mode(
                    Colors.white,
                    BlendMode.srcIn,
                  ),
                ),
                label: const Text('WhatsApp'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF25D366),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  elevation: 2,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
          ],
        ),

        const SizedBox(height: 12),

        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: () => controller.viewVendorProfile(vendor.id),
            icon: const Icon(Icons.person, color: Colors.white),
            label: Text('view_profile'.tr()),
            style: ElevatedButton.styleFrom(
              backgroundColor: Theme.of(context).brightness == Brightness.dark
                  ? Colors.grey[800]
                  : Colors.grey[400],
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
              elevation: 1,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ),
      ],
    );
  }

  // Login prompt for non-logged in users
  Widget _buildLoginPrompt() {
    return Builder(builder: (context) {
      return Scaffold(
        backgroundColor: context.backgroundColor,
        body: Stack(
          children: [
            // Map background (limited version)
            GoogleMap(
              initialCameraPosition: CameraPosition(
                target: controller.currentLocation,
                zoom: 11.0,
              ),
              zoomControlsEnabled: false,
              zoomGesturesEnabled: false,
              rotateGesturesEnabled: false,
              scrollGesturesEnabled: false,
              tiltGesturesEnabled: false,
              myLocationEnabled: false,
              myLocationButtonEnabled: false,
              markers: {}, // No markers in login prompt
              liteModeEnabled: true, // Use lite mode for better performance
            ),

            // Overlay to dim the map
            Container(
              color: (Theme.of(context).brightness == Brightness.dark
                      ? AppThemeSystem.blackColor
                      : AppThemeSystem.grey900)
                  .withValues(alpha: 0.5),
            ),

            // Login content
            Center(
              child: Container(
                margin: EdgeInsets.all(context.horizontalPadding),
                padding: EdgeInsets.all(context.horizontalPadding),
                decoration: BoxDecoration(
                  color: context.surfaceColor.withValues(alpha: 0.95),
                  borderRadius: context.borderRadius(BorderRadiusType.large),
                  boxShadow: [
                    BoxShadow(
                      color: (Theme.of(context).brightness == Brightness.dark
                              ? AppThemeSystem.blackColor
                              : AppThemeSystem.grey900)
                          .withValues(alpha: 0.3),
                      blurRadius: 15,
                      offset: const Offset(0, 8),
                      spreadRadius: 2,
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: EdgeInsets.all(context.elementSpacing * 1.5),
                      decoration: BoxDecoration(
                        color:
                            AppThemeSystem.primaryColor.withValues(alpha: 0.1),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.map_rounded,
                        size: context.deviceType == DeviceType.mobile ? 50 : 60,
                        color: AppThemeSystem.primaryColor,
                      ),
                    ),
                    SizedBox(height: context.elementSpacing * 2),
                    Text(
                      'explore_interactive_map'.tr(),
                      style: context.textStyle(
                        context.deviceType == DeviceType.mobile
                            ? FontSizeType.h3
                            : FontSizeType.h2,
                        fontWeight: FontWeight.bold,
                        color: context.primaryTextColor,
                        shadows: [],
                      ),
                      textAlign: TextAlign.center,
                    ),
                    SizedBox(height: context.elementSpacing),
                    Text(
                      'discover_sellers_around'.tr(),
                      style: context.textStyle(
                        FontSizeType.body1,
                        color: context.secondaryTextColor,
                        shadows: [],
                      ),
                      textAlign: TextAlign.center,
                    ),
                    SizedBox(height: context.elementSpacing),
                    _buildFeaturesList(),
                    SizedBox(height: context.elementSpacing * 3),
                    ElevatedButton(
                      onPressed: () => Get.toNamed(Routes.LOGIN),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppThemeSystem.primaryColor,
                        foregroundColor: Colors.white,
                        padding: EdgeInsets.symmetric(
                          horizontal: context.horizontalPadding * 1.5,
                          vertical: context.elementSpacing,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius:
                              context.borderRadius(BorderRadiusType.medium),
                        ),
                        minimumSize: Size(0, context.buttonHeight * 0.9),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.login,
                            size: context.deviceType == DeviceType.mobile
                                ? 20
                                : 22,
                            color: Colors.white,
                          ),
                          SizedBox(width: context.elementSpacing * 0.5),
                          Text(
                            'sign_in'.tr(),
                            style: context.textStyle(
                              FontSizeType.button,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                              shadows: [],
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: context.elementSpacing),
                    TextButton(
                      onPressed: () => Get.toNamed(Routes.REGISTER),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.person_add_outlined,
                            color: AppThemeSystem.primaryColor,
                            size: context.deviceType == DeviceType.mobile
                                ? 20
                                : 22,
                          ),
                          SizedBox(width: context.elementSpacing * 0.5),
                          Text(
                            'create_account'.tr(),
                            style: context.textStyle(
                              FontSizeType.button,
                              fontWeight: FontWeight.w500,
                              color: AppThemeSystem.primaryColor,
                              shadows: [],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    });
  }

  // Features list for login prompt
  Widget _buildFeaturesList() {
    return Builder(builder: (context) {
      final features = [
        {'icon': Icons.location_on, 'text': 'locate_nearby_sellers'.tr()},
        {'icon': Icons.navigation, 'text': 'get_detailed_routes'.tr()},
        {'icon': Icons.search, 'text': 'search_by_category'.tr()},
      ];

      return Column(
        children: features
            .map((feature) => Padding(
                  padding: EdgeInsets.symmetric(
                      vertical: context.elementSpacing * 0.5),
                  child: Row(
                    children: [
                      Container(
                        padding: EdgeInsets.all(context.elementSpacing * 0.5),
                        decoration: BoxDecoration(
                          color: AppThemeSystem.primaryColor
                              .withValues(alpha: 0.1),
                          borderRadius:
                              context.borderRadius(BorderRadiusType.small),
                        ),
                        child: Icon(
                          feature['icon'] as IconData,
                          color: AppThemeSystem.primaryColor,
                          size:
                              context.deviceType == DeviceType.mobile ? 20 : 22,
                        ),
                      ),
                      SizedBox(width: context.elementSpacing),
                      Expanded(
                        child: Text(
                          feature['text'] as String,
                          style: context.textStyle(
                            FontSizeType.body2,
                            color: context.secondaryTextColor,
                            shadows: [],
                          ),
                        ),
                      ),
                    ],
                  ),
                ))
            .toList(),
      );
    });
  }
}
