import 'package:flutter/material.dart';
import 'package:get/get.dart' hide Trans;
import 'package:easy_localization/easy_localization.dart';
import 'package:eachat/app/data/models/ngoma_product.dart';
import 'package:eachat/app/data/provider/product_provider_paginated.dart';
import 'package:eachat/app/modules/index/controllers/home_controller.dart';
import 'package:eachat/app/utils/shimmerLoading.dart';
import 'package:eachat/app/utils/theme/app_theme_system.dart';
import 'package:eachat/app/utils/widgets/bottom_sheet_product_card.dart';

class ProductsBottomSheet extends StatefulWidget {
  final String title;
  final List<Product> initialProducts;
  final HomeController controller;
  final String type; // 'recent', 'nearby', 'favorite'

  const ProductsBottomSheet({
    super.key,
    required this.title,
    required this.initialProducts,
    required this.controller,
    required this.type,
  });

  @override
  State<ProductsBottomSheet> createState() => _ProductsBottomSheetState();
}

class _ProductsBottomSheetState extends State<ProductsBottomSheet> {
  final ScrollController _scrollController = ScrollController();
  final RxList<Product> products = <Product>[].obs;
  final RxBool isLoading = false.obs;
  final RxInt currentPage = 2.obs; // On démarre à 2 car page 1 déjà chargée
  final RxBool hasMoreData = true.obs;
  final ProductProviderPaginated _productProvider = Get.find();

  @override
  void initState() {
    super.initState();
    // Charger les produits initiaux (remplace les 6 par la page 1 complète)
    products.value = widget.initialProducts;
    _scrollController.addListener(_scrollListener);

    // Charger immédiatement la première page complète
    _loadInitialData();
  }

  @override
  void dispose() {
    _scrollController.removeListener(_scrollListener);
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollListener() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      _loadMoreData();
    }
  }

  /// Charge la première page complète depuis l'API paginée
  Future<void> _loadInitialData() async {
    if (isLoading.value) return;

    isLoading.value = true;
    try {
      Response? response;

      // Choisir l'endpoint selon le type
      switch (widget.type) {
        case 'recent':
          response = await _productProvider.getRecentProductsPaginated(
            page: 1,
            pageSize: 20,
          );
          break;
        case 'favorite':
          response = await _productProvider.getFavoriteProductsPaginated(
            page: 1,
            pageSize: 20,
          );
          break;
        case 'nearby':
          // Pour nearby, on a besoin des coordonnées - utiliser celles du controller si disponibles
          final latitude = widget.controller.userLatitude.value;
          final longitude = widget.controller.userLongitude.value;
          if (latitude != 0.0 && longitude != 0.0) {
            response = await _productProvider.getNearbyProductsPaginated(
              latitude: latitude,
              longitude: longitude,
              page: 1,
              pageSize: 20,
            );
          }
          break;
      }

      if (response?.statusCode == 200) {
        final paginatedResponse = response!.body as PaginatedResponse;
        products.value = paginatedResponse.products;
        hasMoreData.value = paginatedResponse.hasNext;

        if (mounted) {
          debugPrint('✅ ${widget.type} products loaded: ${products.length}');
          debugPrint('📊 Has more data: ${hasMoreData.value}');
        }
      } else {
        // En cas d'erreur, garder les produits initiaux
        if (mounted) {
          debugPrint(
              '⚠️ Failed to load ${widget.type} products, keeping initial data');
        }
      }
    } catch (e) {
      if (mounted) {
        debugPrint('❌ Error loading initial ${widget.type} products: $e');
      }
    } finally {
      if (mounted) {
        isLoading.value = false;
      }
    }
  }

  Future<void> _loadMoreData() async {
    if (isLoading.value || !hasMoreData.value) return;

    isLoading.value = true;
    try {
      Response? response;

      // Choisir l'endpoint selon le type
      switch (widget.type) {
        case 'recent':
          response = await _productProvider.getRecentProductsPaginated(
            page: currentPage.value,
            pageSize: 20,
          );
          break;
        case 'favorite':
          response = await _productProvider.getFavoriteProductsPaginated(
            page: currentPage.value,
            pageSize: 20,
          );
          break;
        case 'nearby':
          final latitude = widget.controller.userLatitude.value;
          final longitude = widget.controller.userLongitude.value;
          if (latitude != 0.0 && longitude != 0.0) {
            response = await _productProvider.getNearbyProductsPaginated(
              latitude: latitude,
              longitude: longitude,
              page: currentPage.value,
              pageSize: 20,
            );
          }
          break;
      }

      if (response?.statusCode == 200) {
        final paginatedResponse = response!.body as PaginatedResponse;

        if (paginatedResponse.products.isEmpty) {
          hasMoreData.value = false;
        } else {
          products.addAll(paginatedResponse.products);
          currentPage.value++;
          hasMoreData.value = paginatedResponse.hasNext;
        }

        if (mounted) {
          debugPrint(
              '✅ More ${widget.type} products loaded: ${paginatedResponse.products.length}');
          debugPrint('📊 Total products: ${products.length}');
        }
      } else {
        hasMoreData.value = false;
      }
    } catch (e) {
      if (mounted) {
        debugPrint('❌ Error loading more ${widget.type} products: $e');
      }
      hasMoreData.value = false;
    } finally {
      if (mounted) {
        isLoading.value = false;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.85,
      decoration: BoxDecoration(
        color: context.backgroundColor,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(24),
          topRight: Radius.circular(24),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.2),
            blurRadius: 10,
            spreadRadius: 0,
          ),
        ],
      ),
      child: Column(
        children: [
          // Handle indicator and header
          _buildHeader(context),

          // Products grid
          Expanded(
            child: Obx(() {
              if (products.isEmpty && !isLoading.value) {
                return _buildEmptyState(context);
              }

              return LayoutBuilder(
                builder: (context, constraints) {
                  // Calculer l'espace disponible réel
                  final availableHeight = constraints.maxHeight -
                      60; // -60 pour le loading indicator
                  final padding = 16.0;
                  final availableWidth = constraints.maxWidth - (padding * 2);

                  // Déterminer le nombre de colonnes selon la largeur
                  int crossAxisCount;
                  double itemWidth;
                  if (availableWidth < 600) {
                    crossAxisCount = 2;
                    itemWidth = (availableWidth - context.elementSpacing) / 2;
                  } else if (availableWidth < 900) {
                    crossAxisCount = 2;
                    itemWidth = (availableWidth - context.elementSpacing) / 2;
                  } else if (availableWidth < 1200) {
                    crossAxisCount = 3;
                    itemWidth =
                        (availableWidth - (context.elementSpacing * 2)) / 3;
                  } else {
                    crossAxisCount = 3;
                    itemWidth =
                        (availableWidth - (context.elementSpacing * 2)) / 3;
                  }

                  // Hauteur de carte plus généreuse pour plus d'espace
                  final itemHeight = itemWidth * 1.25;

                  return CustomScrollView(
                    controller: _scrollController,
                    physics: const AlwaysScrollableScrollPhysics(),
                    slivers: [
                      SliverPadding(
                        padding: EdgeInsets.all(padding),
                        sliver: SliverGrid(
                          gridDelegate:
                              SliverGridDelegateWithMaxCrossAxisExtent(
                            maxCrossAxisExtent:
                                itemWidth + context.elementSpacing,
                            childAspectRatio: itemWidth / itemHeight,
                            crossAxisSpacing: context.elementSpacing,
                            mainAxisSpacing: context.elementSpacing,
                          ),
                          delegate: SliverChildBuilderDelegate(
                            (context, index) {
                              if (index < products.length) {
                                return BottomSheetProductCard(
                                  product: products[index],
                                  heroTag: 'bottom-sheet-${products[index].id}',
                                  showCertification: true,
                                  showDistance: false,
                                  showFavorite: false,
                                  onTap: () => widget.controller
                                      .navigateToProductDetail(products[index]),
                                  margin: EdgeInsets.zero,
                                );
                              } else {
                                return null;
                              }
                            },
                            childCount: products.length,
                          ),
                        ),
                      ),

                      // Loading indicator at bottom
                      SliverToBoxAdapter(
                        child: Obx(() => isLoading.value
                            ? Container(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 16),
                                alignment: Alignment.center,
                                child: CircularProgressIndicator(
                                  color: AppThemeSystem.primaryColor,
                                ),
                              )
                            : hasMoreData.value
                                ? const SizedBox(height: 60)
                                : Padding(
                                    padding: const EdgeInsets.symmetric(
                                        vertical: 16),
                                    child: Text(
                                      'all_products_loaded'.tr(),
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        color: context.secondaryTextColor,
                                        fontSize: context.deviceType ==
                                                DeviceType.mobile
                                            ? 14
                                            : context.deviceType ==
                                                    DeviceType.tablet
                                                ? 16
                                                : context.deviceType ==
                                                        DeviceType.largeTablet
                                                    ? 17
                                                    : context.deviceType ==
                                                            DeviceType.iPadPro13
                                                        ? 18
                                                        : 17,
                                      ),
                                    ),
                                  )),
                      ),
                    ],
                  );
                },
              );
            }),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
      decoration: BoxDecoration(
        color: context.surfaceColor,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(24),
          topRight: Radius.circular(24),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          // Handle indicator
          Container(
            width: 40,
            height: 5,
            decoration: BoxDecoration(
              color: context.primaryTextColor.withValues(alpha: 0.3),
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          const SizedBox(height: 16),

          // Title, refresh and close button
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                widget.title,
                style: TextStyle(
                  color: context.primaryTextColor,
                  fontSize: context.deviceType == DeviceType.mobile
                      ? 20
                      : context.deviceType == DeviceType.tablet
                          ? 22
                          : context.deviceType == DeviceType.largeTablet
                              ? 24
                              : context.deviceType == DeviceType.iPadPro13
                                  ? 26
                                  : 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Row(
                children: [
                  const SizedBox(width: 16),
                  // Bouton de fermeture
                  IconButton(
                    onPressed: () => Get.back(),
                    icon: Icon(
                      Icons.close,
                      color: context.primaryTextColor,
                    ),
                    constraints: const BoxConstraints(),
                    padding: EdgeInsets.zero,
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    String message = '';
    IconData icon = Icons.search_off_rounded;

    switch (widget.type) {
      case 'recent':
        message = 'no_recent_products_available'.tr();
        icon = Icons.update_disabled;
        break;
      case 'nearby':
        message = 'no_nearby_products_available'.tr();
        icon = Icons.location_off;
        break;
      case 'favorite':
        message = 'no_favorite_products_available'.tr();
        icon = Icons.favorite_border;
        break;
      default:
        message = 'no_products_available'.tr();
    }

    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            icon,
            size: 80,
            color: context.secondaryTextColor.withValues(alpha: 0.3),
          ),
          const SizedBox(height: 24),
          Text(
            message,
            style: TextStyle(
              fontSize: context.deviceType == DeviceType.mobile
                  ? 20
                  : context.deviceType == DeviceType.tablet
                      ? 22
                      : context.deviceType == DeviceType.largeTablet
                          ? 24
                          : context.deviceType == DeviceType.iPadPro13
                              ? 26
                              : 24,
              fontWeight: FontWeight.bold,
              color: context.primaryTextColor,
            ),
          ),
          const SizedBox(height: 16),
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 32),
            child: Text(
              'try_modify_filters_preferences'.tr(),
              style: TextStyle(
                fontSize: context.deviceType == DeviceType.mobile
                    ? 16
                    : context.deviceType == DeviceType.tablet
                        ? 18
                        : context.deviceType == DeviceType.largeTablet
                            ? 19
                            : context.deviceType == DeviceType.iPadPro13
                                ? 20
                                : 19,
                color: context.secondaryTextColor,
              ),
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }
}

// Widget pour afficher un shimmer de chargement
class ProductGridShimmer extends StatelessWidget {
  const ProductGridShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    return ShimmerLoading(
      isLoading: true,
      child: GridView.builder(
        padding: const EdgeInsets.all(16),
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          childAspectRatio: 0.7,
          crossAxisSpacing: 16,
          mainAxisSpacing: 16,
        ),
        itemCount: 6,
        itemBuilder: (context, index) {
          return Container(
            decoration: BoxDecoration(
              color: Colors.grey[850],
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 3,
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.grey[800],
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(20),
                        topRight: Radius.circular(20),
                      ),
                    ),
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Container(
                          width: double.infinity,
                          height: 14,
                          color: Colors.grey[800],
                        ),
                        Container(
                          width: 100,
                          height: 10,
                          color: Colors.grey[800],
                        ),
                        Container(
                          width: 80,
                          height: 14,
                          color: Colors.grey[800],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
