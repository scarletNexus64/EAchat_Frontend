import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:eachat/app/data/models/ngoma_product.dart';
import 'package:eachat/app/utils/string_utils.dart';
import 'package:eachat/app/utils/theme/app_theme_system.dart';
import 'package:shimmer/shimmer.dart';

enum ProductCardVariant {
  normal,
  premium,
  compact,
  bottomSheet,
}

enum ProductCardSize {
  small,
  medium,
  large,
}

class ProductCard extends StatefulWidget {
  final Product product;
  final ProductCardVariant variant;
  final ProductCardSize size;
  final VoidCallback? onTap;
  final EdgeInsets? margin;
  final String? heroTag;
  final bool showDistance;
  final bool showCertification;
  final bool showFavorite;
  final bool showDiscount;
  final bool isExplorer;
  final VoidCallback? onFavoriteTap;
  final bool showCartIcon;
  final VoidCallback? onCartTap;

  const ProductCard({
    super.key,
    required this.product,
    this.variant = ProductCardVariant.normal,
    this.size = ProductCardSize.medium,
    this.onTap,
    this.margin,
    this.heroTag,
    this.showDistance = false,
    this.showCertification = true,
    this.showFavorite = false,
    this.showDiscount = false,
    this.isExplorer = false,
    this.onFavoriteTap,
    this.showCartIcon = false,
    this.onCartTap,
  });

  @override
  State<ProductCard> createState() => _ProductCardState();
}

class _ProductCardState extends State<ProductCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _scaleAnimation;
  bool _isPressed = false;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 150),
      vsync: this,
    );
    _scaleAnimation = Tween<double>(
      begin: 1.0,
      end: 0.95,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOut,
    ));
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _scaleAnimation,
      builder: (context, child) {
        return Transform.scale(
          scale: _scaleAnimation.value,
          child: Container(
            width: _getCardWidth(context),
            margin: widget.margin ??
                EdgeInsets.only(right: _getElementSpacing(context)),
            child: Material(
              elevation: _getElevation(),
              borderRadius: BorderRadius.circular(_getBorderRadius()),
              shadowColor: Colors.black.withValues(alpha: 0.15),
              child: GestureDetector(
                onTapDown: (_) {
                  setState(() => _isPressed = true);
                  _animationController.forward();
                },
                onTapUp: (_) {
                  setState(() => _isPressed = false);
                  _animationController.reverse();
                  widget.onTap?.call();
                },
                onTapCancel: () {
                  setState(() => _isPressed = false);
                  _animationController.reverse();
                },
                child: Container(
                  decoration: BoxDecoration(
                    color: _getBackgroundColor(context),
                    borderRadius: BorderRadius.circular(_getBorderRadius()),
                    border: _getBorder(context),
                    gradient: widget.variant == ProductCardVariant.premium
                        ? LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              _getBackgroundColor(context),
                              _getBackgroundColor(context)
                                  .withValues(alpha: 0.9),
                            ],
                          )
                        : null,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildImageSection(context),
                      _buildContentSection(context),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildImageSection(BuildContext context) {
    return Flexible(
      flex: 3,
      child: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          color: _getImageBackgroundColor(context),
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(_getBorderRadius()),
            topRight: Radius.circular(_getBorderRadius()),
          ),
        ),
        child: Stack(
          children: [
            // Image principale
            ClipRRect(
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(_getBorderRadius()),
                topRight: Radius.circular(_getBorderRadius()),
              ),
              child: Hero(
                tag: widget.heroTag ??
                    'product-${widget.product.id}-${widget.variant.name}',
                child: CachedNetworkImage(
                  imageUrl: widget.product.images.isNotEmpty
                      ? widget.product.images[0].imageUrl
                      : '',
                  width: double.infinity,
                  height: double.infinity,
                  fit: BoxFit.cover,
                  placeholder: (context, url) => Shimmer.fromColors(
                    baseColor: _getShimmerBaseColor(context),
                    highlightColor: _getShimmerHighlightColor(context),
                    child: Container(
                      width: double.infinity,
                      height: double.infinity,
                      decoration: BoxDecoration(
                        color: _getShimmerBaseColor(context),
                        borderRadius: BorderRadius.only(
                          topLeft: Radius.circular(_getBorderRadius()),
                          topRight: Radius.circular(_getBorderRadius()),
                        ),
                      ),
                    ),
                  ),
                  errorWidget: (context, url, error) => Container(
                    color: _getErrorBackgroundColor(context),
                    child: Center(
                      child: Icon(
                        Icons.image_not_supported_outlined,
                        color: _getErrorIconColor(context),
                        size: _getErrorIconSize(),
                      ),
                    ),
                  ),
                ),
              ),
            ),

            // Dégradé overlay pour premium
            if (widget.variant == ProductCardVariant.premium)
              Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(_getBorderRadius()),
                    topRight: Radius.circular(_getBorderRadius()),
                  ),
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      AppThemeSystem.primaryColor.withValues(alpha: 0.2),
                      Colors.transparent,
                      Colors.black.withValues(alpha: 0.4),
                    ],
                    stops: const [0.0, 0.5, 1.0],
                  ),
                ),
              ),

            // Badge Premium
            if (widget.variant == ProductCardVariant.premium)
              Positioned(
                top: 8,
                right: 8,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.7),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: AppThemeSystem.primaryColor,
                      width: 1,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.workspace_premium,
                        color: AppThemeSystem.primaryColor,
                        size: 12,
                      ),
                      const SizedBox(width: 2),
                      Text(
                        'P',
                        style: TextStyle(
                          color: AppThemeSystem.primaryColor,
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

            // Badge de certification
            if (widget.showCertification && widget.product.isCertified)
              Positioned(
                top: 8,
                left: 8,
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.6),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.verified,
                    color: widget.product.getCertificationColor(),
                    size: 14,
                  ),
                ),
              ),

            // Badge de promotion/discount
            if (widget.showDiscount && _hasDiscount())
              Positioned(
                top: 8,
                left: widget.showCertification && widget.product.isCertified
                    ? 50
                    : 8,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.red,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '-${_getDiscountPercentage()}%',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),

            // Bouton favoris
            if (widget.showFavorite)
              Positioned(
                bottom: 8,
                right: 8,
                child: GestureDetector(
                  onTap: widget.onFavoriteTap,
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.6),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      _isFavorite() ? Icons.favorite : Icons.favorite_border,
                      color: _isFavorite() ? Colors.red : Colors.white,
                      size: 16,
                    ),
                  ),
                ),
              ),

            // Bouton panier
            if (widget.showCartIcon)
              Positioned(
                bottom: 8,
                right: widget.showFavorite ? 50 : 8,
                child: GestureDetector(
                  onTap: widget.onCartTap,
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.6),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.shopping_cart_outlined,
                      color: Colors.white,
                      size: 16,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildContentSection(BuildContext context) {
    return Flexible(
      flex: 2,
      child: Padding(
        padding: EdgeInsets.all(_getContentPadding()),
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: constraints.maxHeight,
                ),
                child: IntrinsicHeight(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // Nom du produit
                      Flexible(
                        child: Text(
                          StringUtils.decodeString(widget.product.name),
                          style: TextStyle(
                            color: _getTextColor(context),
                            fontSize: _getTitleFontSize(),
                            fontWeight: FontWeight.w600,
                            height: 1.1,
                          ),
                          maxLines: _getTitleMaxLines(),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),

                      // Espacement flexible
                      if (_getContentSpacing() > 0)
                        SizedBox(height: _getContentSpacing()),

                      // Localisation
                      Flexible(
                        child: Row(
                          children: [
                            Icon(
                              Icons.location_on_outlined,
                              color: _getSecondaryTextColor(context),
                              size: _getLocationIconSize(),
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                _getLocationText(),
                                style: TextStyle(
                                  color: _getSecondaryTextColor(context),
                                  fontSize: _getLocationFontSize(),
                                  height: 1.0,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),

                      // Espacement flexible
                      if (_getContentSpacing() > 0)
                        SizedBox(height: _getContentSpacing()),

                      // Prix avec style approprié
                      Container(
                        padding: widget.variant == ProductCardVariant.premium
                            ? const EdgeInsets.symmetric(horizontal: 6, vertical: 2)
                            : EdgeInsets.zero,
                        decoration: widget.variant == ProductCardVariant.premium
                            ? BoxDecoration(
                                color: AppThemeSystem.primaryColor.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(6),
                              )
                            : null,
                        child: Text(
                          widget.product.getPriceDisplay(),
                          style: TextStyle(
                            color: AppThemeSystem.primaryColor,
                            fontSize: _getPriceFontSize(),
                            fontWeight: FontWeight.bold,
                            height: 1.0,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  // Méthodes helper pour les dimensions responsives
  double _getCardWidth(BuildContext context) {
    final deviceType = _getDeviceType(context);
    switch (widget.size) {
      case ProductCardSize.small:
        switch (deviceType) {
          case _ProductCardDeviceType.mobile:
            return 160;
          case _ProductCardDeviceType.tablet:
            return 180;
          case _ProductCardDeviceType.largeTablet:
            return 200;
          case _ProductCardDeviceType.iPadPro13:
            return 220;
          case _ProductCardDeviceType.desktop:
            return 240;
        }
      case ProductCardSize.medium:
        switch (deviceType) {
          case _ProductCardDeviceType.mobile:
            return 200;
          case _ProductCardDeviceType.tablet:
            return 240;
          case _ProductCardDeviceType.largeTablet:
            return 280;
          case _ProductCardDeviceType.iPadPro13:
            return 320;
          case _ProductCardDeviceType.desktop:
            return 360;
        }
      case ProductCardSize.large:
        switch (deviceType) {
          case _ProductCardDeviceType.mobile:
            return 240;
          case _ProductCardDeviceType.tablet:
            return 280;
          case _ProductCardDeviceType.largeTablet:
            return 320;
          case _ProductCardDeviceType.iPadPro13:
            return 360;
          case _ProductCardDeviceType.desktop:
            return 400;
        }
    }
  }

  double _getElementSpacing(BuildContext context) {
    final deviceType = _getDeviceType(context);
    switch (deviceType) {
      case _ProductCardDeviceType.mobile:
        return 12;
      case _ProductCardDeviceType.tablet:
        return 16;
      case _ProductCardDeviceType.largeTablet:
        return 18;
      case _ProductCardDeviceType.iPadPro13:
        return 20;
      case _ProductCardDeviceType.desktop:
        return 24;
    }
  }

  double _getBorderRadius() {
    if (widget.variant == ProductCardVariant.premium) return 20;
    if (widget.variant == ProductCardVariant.bottomSheet) return 12;
    return 16;
  }

  double _getElevation() {
    if (widget.variant == ProductCardVariant.premium) return 12;
    if (widget.variant == ProductCardVariant.bottomSheet) return 4;
    return 8;
  }

  Color _getBackgroundColor(BuildContext context) {
    return Theme.of(context).colorScheme.surface;
  }

  Border? _getBorder(BuildContext context) {
    if (widget.variant == ProductCardVariant.premium) {
      return Border.all(
        color: AppThemeSystem.primaryColor.withValues(alpha: 0.3),
        width: 1.5,
      );
    }
    return Border.all(
      color: Theme.of(context).dividerColor.withValues(alpha: 0.1),
      width: 1,
    );
  }

  Color _getTextColor(BuildContext context) {
    return Theme.of(context).colorScheme.onSurface;
  }

  Color _getSecondaryTextColor(BuildContext context) {
    return Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7);
  }

  // Couleurs adaptatives pour shimmer et états de chargement
  Color _getShimmerBaseColor(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return isDark ? Colors.grey[800]! : Colors.grey[300]!;
  }

  Color _getShimmerHighlightColor(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return isDark ? Colors.grey[600]! : Colors.grey[100]!;
  }

  Color _getImageBackgroundColor(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return isDark ? Colors.grey[800]! : Colors.grey[200]!;
  }

  Color _getErrorBackgroundColor(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return isDark ? Colors.grey[800]! : Colors.grey[200]!;
  }

  Color _getErrorIconColor(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return isDark ? Colors.grey[500]! : Colors.grey[600]!;
  }

  double _getTitleFontSize() {
    // Utilise le système de thème responsive pour les tailles de police
    if (widget.variant == ProductCardVariant.bottomSheet) {
      return AppThemeSystem.getFontSize(context, FontSizeType.subtitle2);
    }

    switch (widget.size) {
      case ProductCardSize.small:
        return AppThemeSystem.getFontSize(context, FontSizeType.body2);
      case ProductCardSize.medium:
        return AppThemeSystem.getFontSize(context, FontSizeType.subtitle2);
      case ProductCardSize.large:
        return AppThemeSystem.getFontSize(context, FontSizeType.subtitle1);
    }
  }

  double _getLocationFontSize() {
    // Utilise le système de thème responsive pour les tailles de police
    if (widget.variant == ProductCardVariant.bottomSheet) {
      return AppThemeSystem.getFontSize(context, FontSizeType.caption);
    }

    switch (widget.size) {
      case ProductCardSize.small:
        return AppThemeSystem.getFontSize(context, FontSizeType.caption);
      case ProductCardSize.medium:
        return AppThemeSystem.getFontSize(context, FontSizeType.body2);
      case ProductCardSize.large:
        return AppThemeSystem.getFontSize(context, FontSizeType.body2);
    }
  }

  double _getPriceFontSize() {
    // Utilise le système de thème responsive pour les tailles de police
    if (widget.variant == ProductCardVariant.bottomSheet) {
      return AppThemeSystem.getFontSize(context, FontSizeType.subtitle2);
    }

    switch (widget.size) {
      case ProductCardSize.small:
        return AppThemeSystem.getFontSize(context, FontSizeType.body2);
      case ProductCardSize.medium:
        return AppThemeSystem.getFontSize(context, FontSizeType.subtitle2);
      case ProductCardSize.large:
        return AppThemeSystem.getFontSize(context, FontSizeType.subtitle1);
    }
  }

  double _getLocationIconSize() {
    final deviceType = _getDeviceType(context);
    switch (widget.size) {
      case ProductCardSize.small:
        switch (deviceType) {
          case _ProductCardDeviceType.mobile:
            return 11;
          case _ProductCardDeviceType.tablet:
            return 13;
          case _ProductCardDeviceType.largeTablet:
            return 14;
          case _ProductCardDeviceType.iPadPro13:
            return 15;
          case _ProductCardDeviceType.desktop:
            return 16;
        }
      case ProductCardSize.medium:
        switch (deviceType) {
          case _ProductCardDeviceType.mobile:
            return 12;
          case _ProductCardDeviceType.tablet:
            return 14;
          case _ProductCardDeviceType.largeTablet:
            return 15;
          case _ProductCardDeviceType.iPadPro13:
            return 16;
          case _ProductCardDeviceType.desktop:
            return 17;
        }
      case ProductCardSize.large:
        switch (deviceType) {
          case _ProductCardDeviceType.mobile:
            return 13;
          case _ProductCardDeviceType.tablet:
            return 15;
          case _ProductCardDeviceType.largeTablet:
            return 16;
          case _ProductCardDeviceType.iPadPro13:
            return 17;
          case _ProductCardDeviceType.desktop:
            return 18;
        }
    }
  }

  double _getContentPadding() {
    final deviceType = _getDeviceType(context);

    // Padding optimisé pour explorer (plus compact pour tablettes)
    if (widget.isExplorer) {
      switch (deviceType) {
        case _ProductCardDeviceType.mobile:
          return 6;
        case _ProductCardDeviceType.tablet:
          return 8;
        case _ProductCardDeviceType.largeTablet:
          return 8;
        case _ProductCardDeviceType.iPadPro13:
          return 10;
        case _ProductCardDeviceType.desktop:
          return 12;
      }
    }

    // Padding optimisé pour bottomSheet (plus compact)
    if (widget.variant == ProductCardVariant.bottomSheet) {
      switch (deviceType) {
        case _ProductCardDeviceType.mobile:
          return 6;
        case _ProductCardDeviceType.tablet:
          return 8;
        case _ProductCardDeviceType.largeTablet:
          return 10;
        case _ProductCardDeviceType.iPadPro13:
          return 12;
        case _ProductCardDeviceType.desktop:
          return 14;
      }
    }

    switch (widget.size) {
      case ProductCardSize.small:
        switch (deviceType) {
          case _ProductCardDeviceType.mobile:
            return 6;
          case _ProductCardDeviceType.tablet:
            return 8;
          case _ProductCardDeviceType.largeTablet:
            return 8;
          case _ProductCardDeviceType.iPadPro13:
            return 10;
          case _ProductCardDeviceType.desktop:
            return 12;
        }
      case ProductCardSize.medium:
        switch (deviceType) {
          case _ProductCardDeviceType.mobile:
            return 10;
          case _ProductCardDeviceType.tablet:
            return 14;
          case _ProductCardDeviceType.largeTablet:
            return 16;
          case _ProductCardDeviceType.iPadPro13:
            return 18;
          case _ProductCardDeviceType.desktop:
            return 20;
        }
      case ProductCardSize.large:
        switch (deviceType) {
          case _ProductCardDeviceType.mobile:
            return 12;
          case _ProductCardDeviceType.tablet:
            return 16;
          case _ProductCardDeviceType.largeTablet:
            return 18;
          case _ProductCardDeviceType.iPadPro13:
            return 20;
          case _ProductCardDeviceType.desktop:
            return 22;
        }
    }
  }

  double _getContentSpacing() {
    final deviceType = _getDeviceType(context);

    // Espacement optimisé pour bottomSheet (plus compact)
    if (widget.variant == ProductCardVariant.bottomSheet) {
      switch (deviceType) {
        case _ProductCardDeviceType.mobile:
          return 2;
        case _ProductCardDeviceType.tablet:
          return 3;
        case _ProductCardDeviceType.largeTablet:
          return 3;
        case _ProductCardDeviceType.iPadPro13:
          return 3;
        case _ProductCardDeviceType.desktop:
          return 4;
      }
    }

    // Espacement optimisé pour explorer (ultra compact)
    if (widget.isExplorer) {
      switch (deviceType) {
        case _ProductCardDeviceType.mobile:
          return 0;
        case _ProductCardDeviceType.tablet:
          return 0;
        case _ProductCardDeviceType.largeTablet:
          return 1;
        case _ProductCardDeviceType.iPadPro13:
          return 1;
        case _ProductCardDeviceType.desktop:
          return 2;
      }
    }

    switch (widget.size) {
      case ProductCardSize.small:
        switch (deviceType) {
          case _ProductCardDeviceType.mobile:
            return 2;
          case _ProductCardDeviceType.tablet:
            return 2;
          case _ProductCardDeviceType.largeTablet:
            return 2;
          case _ProductCardDeviceType.iPadPro13:
            return 3;
          case _ProductCardDeviceType.desktop:
            return 3;
        }
      case ProductCardSize.medium:
        switch (deviceType) {
          case _ProductCardDeviceType.mobile:
            return 4;
          case _ProductCardDeviceType.tablet:
            return 5;
          case _ProductCardDeviceType.largeTablet:
            return 6;
          case _ProductCardDeviceType.iPadPro13:
            return 7;
          case _ProductCardDeviceType.desktop:
            return 8;
        }
      case ProductCardSize.large:
        switch (deviceType) {
          case _ProductCardDeviceType.mobile:
            return 8;
          case _ProductCardDeviceType.tablet:
            return 9;
          case _ProductCardDeviceType.largeTablet:
            return 10;
          case _ProductCardDeviceType.iPadPro13:
            return 11;
          case _ProductCardDeviceType.desktop:
            return 12;
        }
    }
  }

  int _getTitleMaxLines() {
    return widget.variant == ProductCardVariant.compact ? 1 : 1;
  }

  double _getErrorIconSize() {
    return widget.size == ProductCardSize.small ? 30 : 40;
  }

  bool _hasDiscount() {
    // Ici tu peux ajouter la logique pour détecter si le produit a une promotion
    // Par exemple si le produit a un prix original différent du prix actuel
    return false; // À remplacer par ta logique métier
  }

  int _getDiscountPercentage() {
    // Calcul du pourcentage de réduction
    // À remplacer par ta logique métier
    return 20;
  }

  bool _isFavorite() {
    // Logique pour savoir si le produit est en favoris
    // À remplacer par ta logique métier (check en base de données, état global, etc.)
    return false;
  }

  String _getLocationText() {
    String location = StringUtils.decodeString(widget.product.location.name);
    if (widget.showDistance && widget.product.distance > 0) {
      return '$location (${_formatDistance(widget.product.distance)})';
    }
    return location;
  }

  String _formatDistance(double distance) {
    if (distance < 1) {
      return '${(distance * 1000).round()}m';
    } else {
      return '${distance.toStringAsFixed(1)}km';
    }
  }

  _ProductCardDeviceType _getDeviceType(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    if (width < 600) return _ProductCardDeviceType.mobile;
    if (width < 900) return _ProductCardDeviceType.tablet;
    if (width < 1366) return _ProductCardDeviceType.largeTablet;
    if (width < 1500) return _ProductCardDeviceType.iPadPro13;
    return _ProductCardDeviceType.desktop;
  }
}

enum _ProductCardDeviceType {
  mobile,
  tablet,
  largeTablet,
  iPadPro13,
  desktop,
}
