import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart' hide Trans;
import 'package:easy_localization/easy_localization.dart';
import '../controllers/pricelist_controller.dart';
import 'package:eachat/app/utils/theme/app_theme_system.dart';
import 'package:eachat/app/data/models/ngoma_package.dart';
import 'package:eachat/app/modules/package/controllers/package_controller.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'dart:io';

class PricelistView extends GetView<PricelistController> {
  const PricelistView({super.key});

  PackageController get packageController => Get.find<PackageController>();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppThemeSystem.getBackgroundColor(context),
      appBar: AppBar(
        automaticallyImplyLeading: false,
        backgroundColor: AppThemeSystem.getSurfaceColor(context),
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: AppThemeSystem.whiteColor),
          onPressed: () => Get.back(),
        ),
        title: Text(
          Platform.isIOS
              ? 'services.title'.tr()
              : 'pricelist.discover_ngoma_pro'.tr(),
          style: AppThemeSystem.getTextStyle(
            context,
            FontSizeType.h5,
            color: AppThemeSystem.whiteColor,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
      ),
      body: Obx(() {
        if (packageController.isLoading.value) {
          return Center(
            child:
                CircularProgressIndicator(color: AppThemeSystem.primaryColor),
          );
        }

        return SingleChildScrollView(
          child: Column(
            children: [
              _buildHeroSection(context),
              SizedBox(height: AppThemeSystem.getSectionSpacing(context)),
              _buildCategoryTabs(context),
              SizedBox(height: AppThemeSystem.getElementSpacing(context) * 2),
              _buildPackageSection(context),
              SizedBox(height: AppThemeSystem.getSectionSpacing(context)),
            ],
          ),
        );
      }),
    );
  }

  Widget _buildHeroSection(BuildContext context) {
    return Container(
      margin: EdgeInsets.symmetric(
          horizontal: AppThemeSystem.getHorizontalPadding(context)),
      padding: EdgeInsets.all(AppThemeSystem.getSectionSpacing(context)),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppThemeSystem.primaryColor.withValues(alpha: 0.8),
            AppThemeSystem.primaryColor.withValues(alpha: 0.9),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(
            AppThemeSystem.getBorderRadius(context, BorderRadiusType.large)),
        border: Border.all(
          color: AppThemeSystem.primaryColor.withValues(alpha: 0.2),
          width: 1,
        ),
      ),
      child: Column(
        children: [
          // User profile photo using local controller
          Obx(() {
            final user = controller.user.value;
            return Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (user != null &&
                    user.profile != null &&
                    user.profile!.isNotEmpty)
                  CircleAvatar(
                    key: ValueKey(user.profile!),
                    radius: 20,
                    backgroundColor:
                        AppThemeSystem.primaryColor.withValues(alpha: 0.1),
                    backgroundImage: CachedNetworkImageProvider(user.profile!),
                  )
                else
                  CircleAvatar(
                    radius: 20,
                    backgroundColor:
                        AppThemeSystem.primaryColor.withValues(alpha: 0.1),
                    child: Icon(Icons.person,
                        color: AppThemeSystem.primaryColor,
                        size: AppThemeSystem.getDeviceType(context) ==
                                DeviceType.mobile
                            ? 24
                            : 28),
                  ),
                SizedBox(width: AppThemeSystem.getElementSpacing(context)),
                Flexible(
                  child: Text(
                    'pricelist.hello_user'
                        .tr(namedArgs: {'username': controller.username.value}),
                    style: AppThemeSystem.getTextStyle(
                      context,
                      FontSizeType.h5,
                      fontWeight: FontWeight.bold,
                      color: AppThemeSystem.whiteColor,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            );
          }),
          SizedBox(height: AppThemeSystem.getElementSpacing(context)),
          Text(
            Platform.isIOS
                ? 'services.explore_features'.tr()
                : 'pricelist.choose_package_according_needs'.tr(),
            style: AppThemeSystem.getTextStyle(
              context,
              FontSizeType.body1,
              color: AppThemeSystem.whiteColor.withValues(alpha: 0.9),
              height: 1.4,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryTabs(BuildContext context) {
    final categories = [
      {
        'id': 'storage',
        'label': 'package_filter_storage'.tr(),
        'icon': Icons.cloud_upload,
        'gradient': [Colors.blue, Colors.blue.shade700]
      },
      {
        'id': 'certification',
        'label': 'package_filter_certification'.tr(),
        'icon': Icons.verified,
        'gradient': [Colors.amber, Colors.orange]
      },
    ];

    return Container(
      margin: EdgeInsets.symmetric(
          horizontal: AppThemeSystem.getHorizontalPadding(context)),
      child: IntrinsicHeight(
        child: Row(
          children: categories.map((category) {
            return Obx(() {
              final isSelected =
                  packageController.selectedCategory.value == category['id'];
              return Expanded(
                child: GestureDetector(
                  onTap: () => packageController
                      .selectCategory(category['id'] as String),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    margin: EdgeInsets.symmetric(
                        horizontal:
                            AppThemeSystem.getElementSpacing(context) / 3),
                    padding: EdgeInsets.symmetric(
                        vertical: AppThemeSystem.getElementSpacing(context),
                        horizontal:
                            AppThemeSystem.getElementSpacing(context) / 1.5),
                    constraints: BoxConstraints(
                        minHeight: AppThemeSystem.getButtonHeight(context)),
                    decoration: BoxDecoration(
                      gradient: isSelected
                          ? LinearGradient(
                              colors: category['gradient'] as List<Color>,
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            )
                          : LinearGradient(
                              colors: [
                                AppThemeSystem.getSurfaceColor(context),
                                AppThemeSystem.getBackgroundColor(context),
                              ],
                            ),
                      borderRadius: BorderRadius.circular(
                          AppThemeSystem.getBorderRadius(
                              context, BorderRadiusType.medium)),
                      border: Border.all(
                        color: isSelected
                            ? (category['gradient'] as List<Color>)[0]
                                .withValues(alpha: 0.5)
                            : AppThemeSystem.getBorderColor(context),
                        width: isSelected ? 2 : 1,
                      ),
                      boxShadow: isSelected
                          ? [
                              BoxShadow(
                                color: (category['gradient'] as List<Color>)[0]
                                    .withValues(alpha: 0.3),
                                blurRadius: AppThemeSystem.getElevation(
                                    context, ElevationType.medium),
                                offset: const Offset(0, 4),
                              ),
                            ]
                          : [],
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          category['icon'] as IconData,
                          color: isSelected
                              ? AppThemeSystem.whiteColor
                              : AppThemeSystem.getSecondaryTextColor(context),
                          size: AppThemeSystem.getDeviceType(context) ==
                                  DeviceType.mobile
                              ? 18
                              : 20,
                        ),
                        SizedBox(
                            height:
                                AppThemeSystem.getElementSpacing(context) / 4),
                        Flexible(
                          child: Text(
                            category['label'] as String,
                            style: AppThemeSystem.getTextStyle(
                              context,
                              FontSizeType.caption,
                              color: isSelected
                                  ? AppThemeSystem.whiteColor
                                  : AppThemeSystem.getSecondaryTextColor(
                                      context),
                              fontWeight: isSelected
                                  ? FontWeight.bold
                                  : FontWeight.w500,
                            ),
                            textAlign: TextAlign.center,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            });
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildPackageSection(BuildContext context) {
    // Sur iOS, afficher les produits StoreKit directement (sans Obx externe)
    if (Platform.isIOS) {
      return _buildIOSStoreKitProducts(context);
    }

    // Sur Android, garder la logique existante avec Obx
    return Obx(() {
      List<Package> filteredPackages;
      if (packageController.selectedCategory.value == 'all' ||
          packageController.selectedCategory.value.isEmpty) {
        filteredPackages = packageController.packages;
      } else {
        filteredPackages = packageController.filteredPackages;
      }

      // Si aucune catégorie n'est sélectionnée, sélectionner la première par défaut
      if (packageController.selectedCategory.value.isEmpty ||
          packageController.selectedCategory.value == 'all') {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          packageController.selectCategory('storage');
        });
        filteredPackages =
            packageController.packages.where((p) => p.isStorage).toList();
      }

      if (filteredPackages.isEmpty) {
        return Container(
          padding: EdgeInsets.all(AppThemeSystem.getSectionSpacing(context)),
          child: Column(
            children: [
              Icon(Icons.inbox,
                  size:
                      AppThemeSystem.getDeviceType(context) == DeviceType.mobile
                          ? 64
                          : 72,
                  color: AppThemeSystem.getSecondaryTextColor(context)),
              SizedBox(height: AppThemeSystem.getElementSpacing(context)),
              Text(
                'pricelist.no_packages_available'.tr(),
                style: AppThemeSystem.getTextStyle(
                  context,
                  FontSizeType.h6,
                  color: AppThemeSystem.getSecondaryTextColor(context),
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        );
      }

      return _PackageCardsWithDescription(
        packages: filteredPackages,
        onPackageSelected: (package) =>
            packageController.onPackageSelected(package),
      );
    });
  }

  /// Construit l'interface iOS avec les produits StoreKit
  Widget _buildIOSStoreKitProducts(BuildContext context) {
    return Obx(() {
      final selectedCategory = packageController.selectedCategory.value;

      // Si aucune catégorie n'est sélectionnée, sélectionner storage par défaut
      if (selectedCategory.isEmpty || selectedCategory == 'all') {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          packageController.selectCategory('storage');
        });
        return Container(); // Widget temporaire pendant la sélection
      }

      // Récupérer les produits StoreKit pour la catégorie sélectionnée (observable)
      // Force l'observation de la liste storeKitProducts
      final _ = controller.storeKitProducts.length; // Force observation
      final storeKitProducts =
          controller.getStoreKitProductsForCategory(selectedCategory);

      if (storeKitProducts.isEmpty) {
        return Container(
          padding: EdgeInsets.all(AppThemeSystem.getSectionSpacing(context)),
          child: Column(
            children: [
              Icon(Icons.apple,
                  size:
                      AppThemeSystem.getDeviceType(context) == DeviceType.mobile
                          ? 64
                          : 72,
                  color: AppThemeSystem.getSecondaryTextColor(context)),
              SizedBox(height: AppThemeSystem.getElementSpacing(context)),
              Text(
                'Aucun produit disponible pour $selectedCategory',
                style: AppThemeSystem.getTextStyle(
                  context,
                  FontSizeType.h6,
                  color: AppThemeSystem.getSecondaryTextColor(context),
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        );
      }

      return _IOSStoreKitProductGrid(
        products: storeKitProducts,
        onProductSelected: (product) =>
            controller.onStoreKitProductSelected(product),
      );
    });
  }
}

/// Widget pour afficher les produits StoreKit iOS en grille
class _IOSStoreKitProductGrid extends StatelessWidget {
  final List<Map<String, dynamic>> products;
  final Function(Map<String, dynamic>) onProductSelected;

  const _IOSStoreKitProductGrid({
    required this.products,
    required this.onProductSelected,
  });

  /// Calcule le ratio d'aspect optimal pour éviter les débordements
  double _getCardAspectRatio(BuildContext context) {
    final deviceType = AppThemeSystem.getDeviceType(context);
    final screenHeight = MediaQuery.of(context).size.height;
    final screenWidth = MediaQuery.of(context).size.width;

    // Calcul adaptatif basé sur le type d'appareil et la taille d'écran
    switch (deviceType) {
      case DeviceType.mobile:
        return (screenWidth / screenHeight * 8).clamp(3.5, 6.0);
      case DeviceType.tablet:
        return (screenWidth / screenHeight * 6).clamp(4.5, 7.0);
      case DeviceType.largeTablet:
        return (screenWidth / screenHeight * 5).clamp(5.0, 8.0);
      case DeviceType.iPadPro13:
        return (screenWidth / screenHeight * 4.5).clamp(5.5, 9.0);
      case DeviceType.desktop:
        return (screenWidth / screenHeight * 4).clamp(6.0, 10.0);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(AppThemeSystem.getSectionSpacing(context)),
      child: GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount:
              AppThemeSystem.getDeviceType(context) == DeviceType.mobile
                  ? 1
                  : 2,
          childAspectRatio: _getCardAspectRatio(context),
          crossAxisSpacing: AppThemeSystem.getElementSpacing(context),
          mainAxisSpacing: AppThemeSystem.getElementSpacing(context),
        ),
        itemCount: products.length,
        itemBuilder: (context, index) {
          final product = products[index];
          return _IOSStoreKitProductCard(
            product: product,
            onTap: () => onProductSelected(product),
          );
        },
      ),
    );
  }
}

/// Widget pour une carte de produit StoreKit iOS
class _IOSStoreKitProductCard extends StatelessWidget {
  final Map<String, dynamic> product;
  final VoidCallback onTap;

  const _IOSStoreKitProductCard({
    required this.product,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final productId = product['productID'] as String;
    final displayName = product['displayName'] as String;
    final description = product['description'] as String;
    final priceFormatted = product['priceFormatted'] as String;

    // Déterminer l'icône selon le type de produit
    IconData icon;
    Color iconColor;
    if (productId.startsWith('STORAGE_')) {
      icon = Icons.storage;
      iconColor = Colors.blue;
    } else if (productId.startsWith('CERTIFICATION_')) {
      icon = Icons.verified;
      iconColor = Colors.green;
    } else if (productId == 'PREMIUM') {
      icon = Icons.rocket_launch;
      iconColor = Colors.orange;
    } else {
      icon = Icons.shopping_cart;
      iconColor = AppThemeSystem.primaryColor;
    }

    return Container(
      decoration: BoxDecoration(
        color: AppThemeSystem.getSurfaceColor(context),
        borderRadius: BorderRadius.circular(
            AppThemeSystem.getBorderRadius(context, BorderRadiusType.medium)),
        border: Border.all(
          color: AppThemeSystem.getBorderColor(context),
          width: 1,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(
              AppThemeSystem.getBorderRadius(context, BorderRadiusType.medium)),
          onTap: onTap,
          child: Padding(
            padding: EdgeInsets.all(
                AppThemeSystem.getAdaptiveSpacing(context, baseSpacing: 12)),
            child: Row(
              children: [
                // Icône
                Container(
                  width:
                      AppThemeSystem.getDeviceType(context) == DeviceType.mobile
                          ? 40
                          : 36,
                  height:
                      AppThemeSystem.getDeviceType(context) == DeviceType.mobile
                          ? 40
                          : 36,
                  decoration: BoxDecoration(
                    color: iconColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    icon,
                    color: iconColor,
                    size: AppThemeSystem.getDeviceType(context) ==
                            DeviceType.mobile
                        ? 20
                        : 18,
                  ),
                ),
                SizedBox(
                    width: AppThemeSystem.getAdaptiveSpacing(context,
                        baseSpacing: 8)),

                // Contenu
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        displayName,
                        style: AppThemeSystem.getTextStyle(
                          context,
                          FontSizeType.body1,
                          color: AppThemeSystem.getPrimaryTextColor(context),
                          fontWeight: FontWeight.w600,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      SizedBox(
                          height: AppThemeSystem.getAdaptiveSpacing(context,
                              baseSpacing: 4)),
                      Text(
                        description,
                        style: AppThemeSystem.getTextStyle(
                          context,
                          AppThemeSystem.getDeviceType(context) ==
                                  DeviceType.mobile
                              ? FontSizeType.caption
                              : FontSizeType.overline,
                          color: AppThemeSystem.getSecondaryTextColor(context),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),

                // Prix
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: AppThemeSystem.primaryColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    priceFormatted,
                    style: AppThemeSystem.getTextStyle(
                      context,
                      FontSizeType.body2,
                      color: AppThemeSystem.primaryColor,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PackageCardsWithDescription extends StatefulWidget {
  final List<Package> packages;
  final Function(Package) onPackageSelected;

  const _PackageCardsWithDescription({
    required this.packages,
    required this.onPackageSelected,
  });

  @override
  State<_PackageCardsWithDescription> createState() =>
      _PackageCardsWithDescriptionState();
}

class _PackageCardsWithDescriptionState
    extends State<_PackageCardsWithDescription> {
  late PageController _pageController;
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(viewportFraction: 0.85);
    _pageController.addListener(_onPageChanged);
  }

  @override
  void dispose() {
    _pageController.removeListener(_onPageChanged);
    _pageController.dispose();
    super.dispose();
  }

  void _onPageChanged() {
    final page = _pageController.page?.round() ?? 0;
    if (page != _currentIndex && page < widget.packages.length) {
      setState(() {
        _currentIndex = page;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    // Si il n'y a qu'un seul package, afficher sans PageView
    if (widget.packages.length == 1) {
      return Column(
        children: [
          // Single card section
          Container(
            height: _getCardHeight(context),
            margin: EdgeInsets.symmetric(horizontal: context.horizontalPadding),
            child: _buildSimplePackageCard(widget.packages[0], false),
          ),

          SizedBox(height: context.elementSpacing * 2),

          // Description section pour le package unique
          _buildDescriptionSectionForSingle(widget.packages[0]),
        ],
      );
    }

    return Column(
      children: [
        // Cards section
        SizedBox(
          height: _getCardHeight(context),
          child: PageView.builder(
            controller: _pageController,
            itemCount: widget.packages.length,
            itemBuilder: (context, index) {
              final package = widget.packages[index];
              bool isFeatured = false;

              isFeatured = index == 1 && widget.packages.length > 2;

              return Container(
                margin: EdgeInsets.symmetric(
                    horizontal: context.elementSpacing / 1.5),
                child: _buildSimplePackageCard(package, isFeatured),
              );
            },
          ),
        ),

        // Page indicator dots
        SizedBox(height: context.elementSpacing),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(
            widget.packages.length,
            (index) => Container(
              margin:
                  EdgeInsets.symmetric(horizontal: context.elementSpacing / 3),
              width: context.deviceType == DeviceType.mobile ? 8 : 10,
              height: context.deviceType == DeviceType.mobile ? 8 : 10,
              decoration: BoxDecoration(
                color: index == _currentIndex
                    ? AppThemeSystem.primaryColor
                    : context.secondaryTextColor,
                borderRadius: BorderRadius.circular(
                    context.deviceType == DeviceType.mobile ? 4 : 5),
              ),
            ),
          ),
        ),

        SizedBox(height: context.elementSpacing * 2),

        // Description section
        _buildDescriptionSection(),
      ],
    );
  }

  Widget _buildSimplePackageCard(Package package, bool isFeatured) {
    Color getPackageColor() {
      if (package.isStorage) return AppThemeSystem.grey500;
      if (package.isPremium) return Colors.purple;
      if (package.isCertifVip) return Colors.amber;
      if (package.isCertifClassic) return AppThemeSystem.successColor;
      if (package.isCertifEco) return AppThemeSystem.infoColor;
      return AppThemeSystem.primaryColor;
    }

    IconData getPackageIcon() {
      if (package.isStorage) return Icons.cloud_upload;
      if (package.isPremium) return Icons.star;
      if (package.isCertifVip) return Icons.verified;
      if (package.isCertifClassic) return Icons.verified;
      if (package.isCertifEco) return Icons.verified;
      return Icons.card_giftcard;
    }

    String getPackageType() {
      if (package.isStorage) return 'storage';
      if (package.isPremium) return 'premium';
      if (package.isCertifVip || package.isCertifClassic || package.isCertifEco) {
        return 'certification';
      }
      return 'other';
    }

    final color = getPackageColor();
    final icon = getPackageIcon();
    final packageType = getPackageType();

    return GestureDetector(
      onTap: () {
        if (kDebugMode) {
          print('🎮 [PricelistView] Sélection du package: ${package.name}');
          print('🎮 [PricelistView] Type de package: $packageType');
          print(
              '🎮 [PricelistView] Plateforme: ${Platform.isIOS ? 'iOS' : 'Android'}');
        }

        // Sur toutes les plateformes : comportement unifié
        widget.onPackageSelected(package);
      },
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              AppThemeSystem.getSurfaceColor(context),
              AppThemeSystem.getBackgroundColor(context),
            ],
          ),
          borderRadius: BorderRadius.circular(
              AppThemeSystem.getBorderRadius(context, BorderRadiusType.large)),
          border: Border.all(
            color: isFeatured
                ? AppThemeSystem.primaryColor
                : AppThemeSystem.getBorderColor(context),
            width: isFeatured ? 2 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: isFeatured
                  ? AppThemeSystem.primaryColor.withValues(alpha: 0.3)
                  : AppThemeSystem.blackColor.withValues(alpha: 0.3),
              blurRadius: AppThemeSystem.getElevation(context,
                  isFeatured ? ElevationType.high : ElevationType.medium),
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Stack(
          children: [
            // Side banner for featured packages
            if (isFeatured)
              Positioned(
                top: 20,
                right: -8,
                child: Transform.rotate(
                  angle: 0.785398, // 45 degrees in radians
                  child: Container(
                    padding: EdgeInsets.symmetric(
                        horizontal:
                            AppThemeSystem.getElementSpacing(context) * 1.3,
                        vertical:
                            AppThemeSystem.getElementSpacing(context) / 3),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          AppThemeSystem.primaryColor,
                          AppThemeSystem.primaryColor.withValues(alpha: 0.8)
                        ],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: AppThemeSystem.primaryColor
                              .withValues(alpha: 0.4),
                          blurRadius: AppThemeSystem.getElevation(
                              context, ElevationType.medium),
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Text(
                      'pricelist.recommended'.tr(),
                      style: AppThemeSystem.getTextStyle(
                        context,
                        FontSizeType.overline,
                        color: AppThemeSystem.whiteColor,
                        fontWeight: FontWeight.bold,
                      ).copyWith(letterSpacing: 0.5),
                    ),
                  ),
                ),
              ),

            Padding(
              padding: EdgeInsets.all(isFeatured
                  ? AppThemeSystem.getElementSpacing(context)
                  : AppThemeSystem.getElementSpacing(context) * 0.8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                      height: AppThemeSystem.getElementSpacing(context) * 0.3),

                  // Icon
                  Container(
                    padding: EdgeInsets.all(
                        AppThemeSystem.getElementSpacing(context) * 0.8),
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(
                          AppThemeSystem.getBorderRadius(
                                  context, BorderRadiusType.medium) +
                              2),
                      border: Border.all(
                          color: color.withValues(alpha: 0.4), width: 1.5),
                    ),
                    child: Icon(icon,
                        color: color,
                        size: AppThemeSystem.getDeviceType(context) ==
                                DeviceType.mobile
                            ? 28
                            : 32),
                  ),

                  SizedBox(
                      height: AppThemeSystem.getElementSpacing(context) * 0.5),

                  // Package name
                  Text(
                    package.name,
                    style: AppThemeSystem.getTextStyle(
                      context,
                      FontSizeType.h5,
                      fontWeight: FontWeight.bold,
                      color: AppThemeSystem.getPrimaryTextColor(context),
                      height: 1.1,
                    ),
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),

                  SizedBox(
                      height: AppThemeSystem.getElementSpacing(context) * 0.5),

                  // Duration badge
                  Container(
                    padding: EdgeInsets.symmetric(
                        horizontal: AppThemeSystem.getElementSpacing(context),
                        vertical:
                            AppThemeSystem.getElementSpacing(context) / 2),
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(
                          AppThemeSystem.getBorderRadius(
                              context, BorderRadiusType.medium)),
                      border: Border.all(
                          color: color.withValues(alpha: 0.4), width: 1),
                    ),
                    child: Text(
                      _getPackageDuration(package),
                      style: AppThemeSystem.getTextStyle(
                        context,
                        FontSizeType.caption,
                        fontWeight: FontWeight.w600,
                        color: color,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),

                  const Spacer(),

                  // Bouton Prix ou Activation selon la plateforme
                  Container(
                    width: double.infinity,
                    padding: EdgeInsets.symmetric(
                        vertical:
                            AppThemeSystem.getElementSpacing(context) * 0.8),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          AppThemeSystem.primaryColor,
                          AppThemeSystem.primaryColor.withValues(alpha: 0.8)
                        ],
                      ),
                      borderRadius: BorderRadius.circular(
                          AppThemeSystem.getBorderRadius(
                              context, BorderRadiusType.medium)),
                      boxShadow: [
                        BoxShadow(
                          color: AppThemeSystem.primaryColor
                              .withValues(alpha: 0.3),
                          blurRadius: AppThemeSystem.getElevation(
                              context, ElevationType.medium),
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Platform.isIOS
                        ? Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.lock,
                                color: AppThemeSystem.whiteColor,
                                size: AppThemeSystem.getDeviceType(context) ==
                                        DeviceType.mobile
                                    ? 16
                                    : 18,
                              ),
                              SizedBox(
                                  width: AppThemeSystem.getElementSpacing(
                                          context) /
                                      2),
                              Text(
                                'coupon.activate_button'.tr(),
                                style: AppThemeSystem.getTextStyle(
                                  context,
                                  FontSizeType.body1,
                                  color: AppThemeSystem.whiteColor,
                                  fontWeight: FontWeight.bold,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ],
                          )
                        : Text(
                            '${package.price.toStringAsFixed(0)} FCFA',
                            style: AppThemeSystem.getTextStyle(
                              context,
                              FontSizeType.h5,
                              color: AppThemeSystem.whiteColor,
                              fontWeight: FontWeight.bold,
                            ),
                            textAlign: TextAlign.center,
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

  Widget _buildDescriptionSection() {
    if (_currentIndex >= widget.packages.length) return const SizedBox.shrink();

    final package = widget.packages[_currentIndex];
    return _buildDescriptionSectionForSingle(package);
  }

  Widget _buildDescriptionSectionForSingle(Package package) {
    final advantages = _getPackageAdvantages(package);
    final description = _getPackageDescription(package);

    return Container(
      margin: EdgeInsets.symmetric(
          horizontal: AppThemeSystem.getHorizontalPadding(context)),
      padding: EdgeInsets.all(AppThemeSystem.getSectionSpacing(context)),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppThemeSystem.getSurfaceColor(context),
            AppThemeSystem.getBackgroundColor(context),
          ],
        ),
        borderRadius: BorderRadius.circular(
            AppThemeSystem.getBorderRadius(context, BorderRadiusType.large)),
        border: Border.all(
          color: AppThemeSystem.primaryColor.withValues(alpha: 0.2),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: AppThemeSystem.blackColor.withValues(alpha: 0.3),
            blurRadius:
                AppThemeSystem.getElevation(context, ElevationType.high),
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Package title with icon
          Row(
            children: [
              Container(
                padding: EdgeInsets.all(
                    AppThemeSystem.getElementSpacing(context) / 1.5),
                decoration: BoxDecoration(
                  color: AppThemeSystem.primaryColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(
                      AppThemeSystem.getBorderRadius(
                          context, BorderRadiusType.small)),
                ),
                child: Icon(
                  Icons.info_outline,
                  color: AppThemeSystem.primaryColor,
                  size:
                      AppThemeSystem.getDeviceType(context) == DeviceType.mobile
                          ? 18
                          : 20,
                ),
              ),
              SizedBox(width: AppThemeSystem.getElementSpacing(context)),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      package.name,
                      style: AppThemeSystem.getTextStyle(
                        context,
                        FontSizeType.h5,
                        fontWeight: FontWeight.bold,
                        color: AppThemeSystem.getPrimaryTextColor(context),
                      ),
                    ),
                    Text(
                      description,
                      style: AppThemeSystem.getTextStyle(
                        context,
                        FontSizeType.body2,
                        color: AppThemeSystem.getSecondaryTextColor(context),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          SizedBox(height: AppThemeSystem.getElementSpacing(context) * 1.5),

          // Advantages title
          Text(
            'pricelist.advantages_included'.tr(),
            style: AppThemeSystem.getTextStyle(
              context,
              FontSizeType.subtitle1,
              fontWeight: FontWeight.bold,
              color: AppThemeSystem.primaryColor,
            ),
          ),

          SizedBox(height: AppThemeSystem.getElementSpacing(context)),

          // Advantages list
          Column(
            children: advantages.map((advantage) {
              return Container(
                margin: EdgeInsets.only(
                    bottom: AppThemeSystem.getElementSpacing(context)),
                child: Row(
                  children: [
                    Container(
                      padding: EdgeInsets.all(
                          AppThemeSystem.getElementSpacing(context) / 2),
                      decoration: BoxDecoration(
                        color:
                            AppThemeSystem.primaryColor.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(
                            AppThemeSystem.getBorderRadius(
                                context, BorderRadiusType.small)),
                      ),
                      child: Icon(
                        advantage['icon'] as IconData,
                        size: AppThemeSystem.getDeviceType(context) ==
                                DeviceType.mobile
                            ? 16
                            : 18,
                        color: AppThemeSystem.primaryColor,
                      ),
                    ),
                    SizedBox(width: AppThemeSystem.getElementSpacing(context)),
                    Expanded(
                      child: Text(
                        advantage['text'] as String,
                        style: AppThemeSystem.getTextStyle(
                          context,
                          FontSizeType.body2,
                          color: AppThemeSystem.getPrimaryTextColor(context),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  String _getPackageDuration(Package package) {
    if (package.isStorage) {
      return tr('duration.days', namedArgs: {'count': '30'});
    }

    if (package.isPremium) {
      return tr('duration.days', namedArgs: {'count': '5'});
    }

    if (package.isCertifEco || package.isCertifClassic || package.isCertifVip) {
      return tr('duration.year', namedArgs: {'count': '1'});
    }

    return tr('duration.limited');
  }

  List<Map<String, dynamic>> _getPackageAdvantages(Package package) {
    if (package.isStorage) {
      return [
        {
          'icon': Icons.security,
          'text': tr('package_advantage.guaranteed_security')
        },
        {
          'icon': Icons.flash_on,
          'text': tr('package_advantage.ultra_fast_access')
        },
        {'icon': Icons.sync, 'text': tr('package_advantage.automatic_sync')},
        {
          'icon': Icons.cloud_done,
          'text': tr('package_advantage.secure_cloud_backup')
        },
        {
          'icon': Icons.support_agent,
          'text': tr('package_advantage.support_24_7')
        },
      ];
    }

    if (package.isCertifEco) {
      return [
        {
          'icon': Icons.verified_user,
          'text': tr('package_advantage.active_24h')
        },
        {
          'icon': Icons.badge,
          'text': tr('package_advantage.seller_verification')
        },
        {
          'icon': Icons.star,
          'text': tr('package_advantage.certification_star')
        },
        {
          'icon': Icons.location_on,
          'text':
              tr('package_advantage.max_locations', namedArgs: {'count': '2'})
        },
        {
          'icon': Icons.map,
          'text': tr('package_advantage.geographic_tracking')
        },
      ];
    }

    if (package.isCertifClassic) {
      return [
        {
          'icon': Icons.verified_user,
          'text': tr('package_advantage.active_24h')
        },
        {
          'icon': Icons.badge,
          'text': tr('package_advantage.seller_verification')
        },
        {
          'icon': Icons.star,
          'text': tr('package_advantage.certification_star')
        },
        {
          'icon': Icons.location_on,
          'text':
              tr('package_advantage.max_locations', namedArgs: {'count': '3'})
        },
        {
          'icon': Icons.trending_up,
          'text':
              tr('package_advantage.boost_coupon', namedArgs: {'count': '1'})
        },
        {
          'icon': Icons.map,
          'text': tr('package_advantage.geographic_tracking')
        },
      ];
    }

    if (package.isCertifVip) {
      return [
        {
          'icon': Icons.verified_user,
          'text': tr('package_advantage.active_24h')
        },
        {
          'icon': Icons.badge,
          'text': tr('package_advantage.seller_verification')
        },
        {
          'icon': Icons.star,
          'text': tr('package_advantage.certification_star')
        },
        {
          'icon': Icons.location_on,
          'text':
              tr('package_advantage.max_locations', namedArgs: {'count': '5'})
        },
        {'icon': Icons.check_box, 'text': tr('package_advantage.field_visit')},
        {
          'icon': Icons.trending_up,
          'text':
              tr('package_advantage.boost_coupon', namedArgs: {'count': '2'})
        },
        {
          'icon': Icons.map,
          'text': tr('package_advantage.geographic_tracking')
        },
      ];
    }

    if (package.isPremium) {
      return [
        {
          'icon': Icons.facebook,
          'text': tr('package_advantage.facebook_boost')
        },
        {
          'icon': Icons.visibility,
          'text': tr('package_advantage.max_visibility')
        },
        {'icon': Icons.group, 'text': tr('package_advantage.extended_reach')},
        {
          'icon': Icons.analytics,
          'text': tr('package_advantage.advanced_analytics')
        },
        {
          'icon': Icons.schedule,
          'text': tr('package_advantage.boost_duration')
        },
      ];
    }

    return [
      {
        'icon': Icons.check_circle,
        'text': tr('package_advantage.premium_advantage')
      },
      {'icon': Icons.star, 'text': tr('package_advantage.quality_performance')},
    ];
  }

  String _getPackageDescription(Package package) {
    if (package.isStorage) {
      if (package.name.toLowerCase().contains('l')) {
        return tr('storage_description.light', namedArgs: {'size': '300 Mo'});
      }
      if (package.name.toLowerCase().contains('m')) {
        return tr('storage_description.medium', namedArgs: {'size': '700 Mo'});
      }
      if (package.name.toLowerCase().contains('s')) {
        return tr('storage_description.extended', namedArgs: {'size': '1 Go'});
      }
    }

    if (package.isCertifEco) {
      return tr('certification_description.eco');
    }

    if (package.isCertifClassic) {
      return tr('certification_description.classic');
    }

    if (package.isCertifVip) {
      return tr('certification_description.vip');
    }

    if (package.isPremium) {
      return tr('premium_description.general');
    }

    return package.summary.isNotEmpty
        ? package.summary
        : tr('premium_description.default');
  }

  double _getCardHeight(BuildContext context) {
    final deviceType = AppThemeSystem.getDeviceType(context);
    final screenHeight = MediaQuery.of(context).size.height;

    switch (deviceType) {
      case DeviceType.mobile:
        return 280;
      case DeviceType.tablet:
        return screenHeight * 0.35; // 35% de la hauteur d'écran pour tablette
      case DeviceType.largeTablet:
        return screenHeight * 0.4; // 40% pour grande tablette
      case DeviceType.iPadPro13:
        return screenHeight * 0.42; // 42% pour iPad Pro 13"
      case DeviceType.desktop:
        return 380;
    }
  }
}
