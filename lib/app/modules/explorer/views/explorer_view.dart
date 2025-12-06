import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart' hide Trans;
import 'package:easy_localization/easy_localization.dart';
import 'package:eachat/app/data/core/api_constants.dart';
import 'package:eachat/app/modules/explorer/views/filter_view.dart';
import 'package:eachat/app/routes/app_pages.dart';
import 'package:eachat/app/utils/theme/app_theme_system.dart';
import 'package:eachat/app/utils/translation_helper.dart';
import 'package:eachat/app/utils/widgets/explorer_product_card.dart';
import '../controllers/explorer_controller.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:eachat/app/data/services/cart_service.dart';
import 'package:eachat/app/data/services/auth_service.dart';

class ExplorerView extends GetView<ExplorerController> {
  const ExplorerView({super.key});

  @override
  Widget build(BuildContext context) {
    // Check if filter should be opened after the widget is built
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (controller.shouldOpenFilterOnReady()) {
        _showFilterBottomSheet();
      }
    });

    return Scaffold(
      backgroundColor: context.backgroundColor,
      appBar: AppBar(
        title: Text('explorer'.tr(),
            style: TextStyle(color: context.primaryTextColor)),
        backgroundColor: context.surfaceColor,
      ),
      body: _buildExplorerContent(context),
    );
  }

  /// 🔹 **Contenu de l'Explorer avec layout Alibaba/Amazon**
  Widget _buildExplorerContent(BuildContext context) {
    return SafeArea(
      child: Column(
        children: [
          // Barre de recherche en haut
          _buildSearchBar(context),
          // Catégories horizontales en haut
          _buildTopCategories(context),
          // Corps principal avec sous-catégories à gauche et produits à droite
          Expanded(
            child: Row(
              children: [
                // Colonne des sous-catégories (style sidebar)
                _buildSidebarCategories(context),
                // Zone des produits avec scroll infini
                Expanded(
                  child: NotificationListener<ScrollNotification>(
                    onNotification: (ScrollNotification scrollInfo) {
                      if (scrollInfo is ScrollUpdateNotification &&
                          scrollInfo.metrics.pixels >=
                              scrollInfo.metrics.maxScrollExtent * 0.95 &&
                          controller.hasMore.value &&
                          !controller.isLoadingMore.value) {
                        controller.loadMoreProductsDebounced();
                      }
                      return true;
                    },
                    child: RefreshIndicator(
                      onRefresh: () => controller.loadMoreProducts(reset: true),
                      color: AppThemeSystem.primaryColor,
                      backgroundColor: context.surfaceColor,
                      child: _buildProductGrid(context),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Catégories principales en haut (style Alibaba/Amazon)
  Widget _buildTopCategories(BuildContext context) {
    return Container(
      height: 60,
      color: context.surfaceColor,
      child: Obx(() {
        final isCategoriesLoading = controller.isCategoriesLoading.value;
        final categories = controller.categories;
        final selectedCategory = controller.selectedCategory.value;

        if (kDebugMode) {
          print('🎨 Vue Explorer: Rendu des catégories');
          print('🎨 Loading: $isCategoriesLoading');
          print('🎨 Nombre de catégories: ${categories.length}');
          if (categories.isNotEmpty) {
            print('🎨 Catégories: ${categories.map((c) => c.name).join(', ')}');
          }
        }

        return isCategoriesLoading
            ? Center(
                child: SizedBox(
                  height: 20,
                  width: 20,
                  child: CircularProgressIndicator(
                    color: AppThemeSystem.primaryColor,
                    strokeWidth: 2,
                  ),
                ),
              )
            : categories.isEmpty
                ? Center(
                    child: Text(
                      'No categories available',
                      style: TextStyle(
                        color: context.primaryTextColor.withValues(alpha: 0.6),
                        fontSize: 12,
                      ),
                    ),
                  )
                : ListView.builder(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    itemCount: categories.length,
                    itemBuilder: (context, index) {
                      final category = categories[index];
                      final translatedName =
                          TranslationHelper.getCategoryDisplayName(category);
                      final isSelected = selectedCategory == translatedName;

                  return Container(
                    margin: const EdgeInsets.only(right: 12),
                    child: InkWell(
                      onTap: () {
                        if (kDebugMode) {
                          print('🏷️ Category selected: $translatedName');
                        }
                        controller.changeCategory(translatedName);
                      },
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? AppThemeSystem.primaryColor
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: isSelected
                                ? AppThemeSystem.primaryColor
                                : context.primaryTextColor.withValues(alpha: 0.3),
                            width: 1,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (category.logo.isNotEmpty)
                              SizedBox(
                                width: 20,
                                height: 20,
                                child: SvgPicture.network(
                                  category.logo.startsWith('http')
                                      ? category.logo
                                      : "${ApiConstants.mediaBaseUrl}${category.logo}",
                                  width: 20,
                                  height: 20,
                                  colorFilter: ColorFilter.mode(
                                    isSelected
                                        ? Colors.white
                                        : context.primaryTextColor,
                                    BlendMode.srcIn,
                                  ),
                                  placeholderBuilder: (context) => Icon(
                                    Icons.category_outlined,
                                    color: isSelected
                                        ? Colors.white
                                        : context.primaryTextColor,
                                    size: 20,
                                  ),
                                ),
                              ),
                            if (category.logo.isNotEmpty) const SizedBox(width: 8),
                            Text(
                              translatedName,
                              style: TextStyle(
                                color: isSelected
                                    ? Colors.white
                                    : context.primaryTextColor,
                                fontWeight: isSelected
                                    ? FontWeight.w600
                                    : FontWeight.w500,
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                });
      }),
    );
  }

  /// Sidebar des sous-catégories (style Amazon)
  Widget _buildSidebarCategories(BuildContext context) {
    return Container(
      width: 150,
      color: context.surfaceColor,
      child: Column(
        children: [
          // En-tête "Sous-catégories"
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppThemeSystem.primaryColor.withValues(alpha: 0.1),
              border: Border(
                bottom: BorderSide(
                  color: context.primaryTextColor.withValues(alpha: 0.1),
                ),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.category_outlined,
                  color: AppThemeSystem.primaryColor,
                  size: 16,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Sub-categories',
                    style: TextStyle(
                      color: AppThemeSystem.primaryColor,
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
          ),
          // Liste des sous-catégories basée sur la catégorie sélectionnée
          Expanded(
            child: Obx(() {
              final selectedCategory = controller.selectedCategory.value;
              
              // Nous utilisons directement selectedCategory pour obtenir les sous-catégories
              
              // Récupérer les vraies sous-catégories depuis l'API
              final subCategories = _getSubCategoriesForCategory(selectedCategory);
              
              if (subCategories.isEmpty) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Text(
                      'No sub-categories',
                      style: TextStyle(
                        color: context.primaryTextColor.withValues(alpha: 0.6),
                        fontSize: 12,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                );
              }
              
              return ListView.builder(
                padding: EdgeInsets.zero,
                itemCount: subCategories.length,
                itemBuilder: (context, index) {
                  final subCategoryData = subCategories[index];
                  final subCategoryName = subCategoryData['name'] as String;
                  return _buildSubCategoryItem(context, subCategoryName);
                },
              );
            }),
          ),
          // Bouton filtres en bas
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              border: Border(
                top: BorderSide(
                  color: context.primaryTextColor.withValues(alpha: 0.1),
                ),
              ),
            ),
            child: InkWell(
              onTap: () => _showFilterBottomSheet(),
              borderRadius: BorderRadius.circular(8),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
                decoration: BoxDecoration(
                  color: AppThemeSystem.primaryColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: AppThemeSystem.primaryColor.withValues(alpha: 0.3),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.filter_list,
                      color: AppThemeSystem.primaryColor,
                      size: 14,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'Filters',
                      style: TextStyle(
                        color: AppThemeSystem.primaryColor,
                        fontWeight: FontWeight.w500,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Méthode pour obtenir les vraies sous-catégories depuis l'API
  List<Map<String, dynamic>> _getSubCategoriesForCategory(String categoryName) {
    // Trouver la catégorie sélectionnée dans les données du contrôleur
    try {
      final selectedCat = controller.categories.firstWhere(
        (cat) => TranslationHelper.getCategoryDisplayName(cat) == categoryName,
      );

      // Pour la catégorie "All" (id == 0), retourner quelques options génériques
      if (selectedCat.id == 0) {
        return [
          {'id': 0, 'name': 'All Items', 'parent_id': 0},
          {'id': 0, 'name': 'Popular', 'parent_id': 0},
          {'id': 0, 'name': 'New Arrivals', 'parent_id': 0},
          {'id': 0, 'name': 'Featured', 'parent_id': 0},
        ];
      }

      // Récupérer les sous-catégories depuis les données du contrôleur
      final subcategories = controller.getSubcategoriesForCategory(selectedCat.id);

      if (kDebugMode) {
        print('🏷️ Sous-catégories trouvées pour ${selectedCat.name}: ${subcategories.length}');
      }

      return subcategories;
    } catch (e) {
      // Si la catégorie n'est pas trouvée, retourner une liste vide
      if (kDebugMode) {
        print('⚠️ Catégorie non trouvée: $categoryName');
        print('⚠️ Erreur: $e');
      }
      return [];
    }
  }

  // Widget pour afficher un élément de sous-catégorie
  Widget _buildSubCategoryItem(BuildContext context, String subCategory) {
    return InkWell(
      onTap: () {
        // Ici vous pouvez filtrer par sous-catégorie
        if (kDebugMode) {
          print('🏷️ Sub-category selected: $subCategory');
        }
        // Vous pouvez étendre le contrôleur pour gérer les sous-catégories
        // controller.changeSubCategory(subCategory);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: context.primaryTextColor.withValues(alpha: 0.05),
            ),
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 4,
              height: 4,
              decoration: BoxDecoration(
                color: context.primaryTextColor.withValues(alpha: 0.4),
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                subCategory,
                style: TextStyle(
                  color: context.primaryTextColor.withValues(alpha: 0.8),
                  fontSize: 12,
                  fontWeight: FontWeight.w400,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchBar(BuildContext context) {
    final textController =
        TextEditingController(text: controller.searchText.value);

    return Container(
      padding: const EdgeInsets.all(16),
      color: context.backgroundColor,
      child: Container(
        height: 50,
        decoration: BoxDecoration(
          color: context.surfaceColor,
          borderRadius: BorderRadius.circular(25),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: TextField(
          controller: textController,
          onChanged: (value) => controller.searchProducts(value),
          onSubmitted: (value) => controller.searchProducts(value),
          textInputAction: TextInputAction.search,
          textAlignVertical: TextAlignVertical.center,
          style: TextStyle(
            color: context.primaryTextColor,
            fontSize: 14,
          ),
          decoration: InputDecoration(
            isDense: true,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 20, vertical: 0),
            hintText: 'what_are_you_looking_for'.tr(),
            hintStyle: TextStyle(
              color: context.primaryTextColor.withValues(alpha: 0.5),
              fontSize: 14,
            ),
            prefixIcon: Container(
              padding: const EdgeInsets.all(12),
              child: Icon(
                Icons.search,
                color: context.primaryTextColor.withValues(alpha: 0.7),
                size: 22,
              ),
            ),
            suffixIcon: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Clear button
                if (controller.searchText.value.isNotEmpty)
                  IconButton(
                    icon: Icon(
                      Icons.clear,
                      color: context.primaryTextColor.withValues(alpha: 0.7),
                      size: 20,
                    ),
                    onPressed: () {
                      textController.clear();
                      controller.searchProducts('');
                    },
                  ),
                // Camera
                Container(
                  margin: const EdgeInsets.only(right: 8),
                  child: InkWell(
                    onTap: () {
                      if (controller.isUserLoggedIn()) {
                        Get.toNamed(Routes.IMAGE_SEARCH);
                      } else {
                        controller.showLoginDialog();
                      }
                    },
                    borderRadius: BorderRadius.circular(20),
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      child: Icon(
                        Icons.camera_alt,
                        color: context.primaryTextColor.withValues(alpha: 0.7),
                        size: 20,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            border: InputBorder.none,
          ),
        ),
      ),
    );
  }

  Widget _buildProductGrid(BuildContext context) {
    return Obx(() {
      // Capturer les valeurs réactives d'abord
      final isLoading = controller.isLoading.value;
      final isLoadingMore = controller.isLoadingMore.value;
      final products = controller.products;

      // Chargement initial seulement si aucun produit
      if (isLoading && products.isEmpty) {
        return Center(
          child: Padding(
            padding: const EdgeInsets.all(32.0),
            child: CircularProgressIndicator(
              color: AppThemeSystem.primaryColor,
            ),
          ),
        );
      }

      if (products.isEmpty && !isLoading) {
        // Afficher l'état vide lorsqu'aucun produit n'est trouvé
        return _buildEmptyState(context);
      }

      return CustomScrollView(
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.all(16),
            sliver: SliverLayoutBuilder(
              builder: (context, constraints) {
                // Calculer le nombre de colonnes selon la largeur disponible
                final availableWidth = constraints.crossAxisExtent;
                final crossAxisCount = availableWidth < 350
                    ? 2
                    : availableWidth < 550
                        ? 3
                        : availableWidth < 800
                            ? 4
                            : 5;

                return SliverGrid(
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: crossAxisCount,
                    childAspectRatio: 0.75,
                    mainAxisSpacing: 12.0,
                    crossAxisSpacing: 12.0,
                  ),
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final product = products[index];
                      final cartService = Get.find<CartService>();
                      final authService = Get.find<AuthService>();
                      
                      return ExplorerProductCard(
                        product: product,
                        onTap: () => controller.navigateToProductDetail(product),
                        heroTag: 'explorer-product-${product.id}',
                        showDistance: true,
                        showCertification: true,
                        showFavorite: false,
                        showCartIcon: true,
                        onCartTap: () async {
                          try {
                            if (authService.currentUser == null) {
                              Get.snackbar(
                                'Connexion requise',
                                'Veuillez vous connecter pour ajouter des produits au panier',
                                snackPosition: SnackPosition.BOTTOM,
                                backgroundColor: Get.theme.colorScheme.error,
                                colorText: Get.theme.colorScheme.onError,
                              );
                              return;
                            }
                            
                            final success = await cartService.addToCart(product.id);
                            if (success) {
                              // Le service affiche déjà un snackbar de succès
                              if (kDebugMode) {
                                print('✅ Produit ${product.name} ajouté au panier avec succès');
                              }
                            }
                          } catch (e) {
                            if (kDebugMode) {
                              print('❌ Erreur lors de l\'ajout au panier: $e');
                            }
                            Get.snackbar(
                              'Erreur',
                              'Impossible d\'ajouter le produit au panier',
                              snackPosition: SnackPosition.BOTTOM,
                              backgroundColor: Get.theme.colorScheme.error,
                              colorText: Get.theme.colorScheme.onError,
                            );
                          }
                        },
                      );
                    },
                    childCount: products.length,
                  ),
                );
              },
            ),
          ),
          // Indicateur de chargement pour plus de produits (en bas de la liste)
          if (controller.hasMore.value && isLoadingMore)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        color: AppThemeSystem.primaryColor,
                        strokeWidth: 2,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      'loading'.tr(),
                      style: TextStyle(
                        color: context.primaryTextColor.withValues(alpha: 0.7),
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          // Message de fin si plus de produits à charger
          if (!controller.hasMore.value && products.isNotEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Text(
                  'all_products_loaded'.tr(),
                  style: TextStyle(
                    color: context.primaryTextColor.withValues(alpha: 0.6),
                    fontSize: 14,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
        ],
      );
    });
  }

  Widget _buildEmptyState(BuildContext context) {
    return Container(
      height: 300,
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.search_off_rounded,
            size: 80,
            color: context.primaryTextColor.withValues(alpha: 0.3),
          ),
          const SizedBox(height: 16),
          Text(
            'no_results'.tr(),
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: context.primaryTextColor,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            controller.searchText.value.isEmpty
                ? 'try_modify_filters'.tr()
                : '${'no_products_match'.tr()} "${controller.searchText.value}"',
            style: TextStyle(
              fontSize: 16,
              color: context.primaryTextColor.withValues(alpha: 0.7),
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }


  void _showFilterBottomSheet() {
    Get.bottomSheet(
      FilterBottomSheet(
        initialFilters: controller.filters.value,
        onApplyFilters: (filters) {
          controller.updateFilters(filters);
          controller.applyFilters();
        },
        cities: controller.allCities, // ✅ Utilisation des villes dynamiques
      ),
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
    );
  }
}
