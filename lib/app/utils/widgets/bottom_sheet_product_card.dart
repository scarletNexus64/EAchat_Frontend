import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:eachat/app/data/models/ngoma_product.dart';
import 'package:eachat/app/utils/string_utils.dart';
import 'package:eachat/app/utils/theme/app_theme_system.dart';
import 'package:shimmer/shimmer.dart';

/// Card produit spécialement optimisée pour les bottom sheets
/// Sans overflow sur tous les types d'écrans
class BottomSheetProductCard extends StatefulWidget {
  final Product product;
  final VoidCallback? onTap;
  final EdgeInsets? margin;
  final String? heroTag;
  final bool showDistance;
  final bool showCertification;
  final bool showFavorite;
  final VoidCallback? onFavoriteTap;

  const BottomSheetProductCard({
    super.key,
    required this.product,
    this.onTap,
    this.margin,
    this.heroTag,
    this.showDistance = false,
    this.showCertification = true,
    this.showFavorite = false,
    this.onFavoriteTap,
  });

  @override
  State<BottomSheetProductCard> createState() => _BottomSheetProductCardState();
}

class _BottomSheetProductCardState extends State<BottomSheetProductCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _scaleAnimation;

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
            margin: widget.margin,
            child: Material(
              elevation: 2,
              borderRadius: BorderRadius.circular(12),
              shadowColor: Colors.black.withValues(alpha: 0.1),
              child: GestureDetector(
                onTapDown: (_) => _animationController.forward(),
                onTapUp: (_) {
                  _animationController.reverse();
                  widget.onTap?.call();
                },
                onTapCancel: () => _animationController.reverse(),
                child: Container(
                  decoration: BoxDecoration(
                    color: AppThemeSystem.getSurfaceColor(context),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: AppThemeSystem.getBorderColor(context)
                          .withValues(alpha: 0.1),
                      width: 1,
                    ),
                  ),
                  child: Column(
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
    return Expanded(
      flex: 3, // Image prend 60% de l'espace
      child: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          color: _getImageBackgroundColor(context),
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(12),
            topRight: Radius.circular(12),
          ),
        ),
        child: Stack(
          children: [
            // Image principale
            ClipRRect(
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(12),
                topRight: Radius.circular(12),
              ),
              child: Hero(
                tag: widget.heroTag ??
                    'bottomsheet-product-${widget.product.id}',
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
                      color: _getShimmerBaseColor(context),
                    ),
                  ),
                  errorWidget: (context, url, error) => Container(
                    color: _getErrorBackgroundColor(context),
                    child: Center(
                      child: Icon(
                        Icons.image_not_supported_outlined,
                        color: _getErrorIconColor(context),
                        size: _getErrorIconSize(context),
                      ),
                    ),
                  ),
                ),
              ),
            ),

            // Badge de certification
            if (widget.showCertification && widget.product.isCertified)
              Positioned(
                top: 6,
                left: 6,
                child: Container(
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.6),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.verified,
                    color: widget.product.getCertificationColor(),
                    size: _getCertificationIconSize(context),
                  ),
                ),
              ),

            // Bouton favoris
            if (widget.showFavorite)
              Positioned(
                bottom: 6,
                right: 6,
                child: GestureDetector(
                  onTap: widget.onFavoriteTap,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.6),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      _isFavorite() ? Icons.favorite : Icons.favorite_border,
                      color: _isFavorite() ? Colors.red : Colors.white,
                      size: _getFavoriteIconSize(context),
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
    return Expanded(
      flex: 3,
      child: Padding(
        padding: EdgeInsets.all(
            context.elementSpacing), // Plus d'espace pour respirer
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            // Nom du produit
            Text(
              StringUtils.decodeString(widget.product.name),
              style: context.textStyle(
                FontSizeType.subtitle2,
                fontWeight: FontWeight.w600,
                shadows: [],
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),

            // Localisation
            Row(
              children: [
                Icon(
                  Icons.location_on_outlined,
                  color: context.secondaryTextColor,
                  size: context.textStyle(FontSizeType.caption, shadows: []).fontSize,
                ),
                SizedBox(width: context.elementSpacing * 0.3),
                Expanded(
                  child: Text(
                    _getLocationText(),
                    style: context.textStyle(FontSizeType.caption, shadows: [],),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),

            // Prix
            Text(
              widget.product.getPriceDisplay(),
              style: context.textStyle(
                FontSizeType.body2,
                fontWeight: FontWeight.bold,
                color: AppThemeSystem.primaryColor,
                shadows: [],
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  double _getCertificationIconSize(BuildContext context) {
    final deviceType = AppThemeSystem.getDeviceType(context);
    switch (deviceType) {
      case DeviceType.mobile:
        return 12;
      case DeviceType.tablet:
        return 13;
      case DeviceType.largeTablet:
        return 14;
      case DeviceType.iPadPro13:
        return 15;
      case DeviceType.desktop:
        return 16;
    }
  }

  double _getFavoriteIconSize(BuildContext context) {
    final deviceType = AppThemeSystem.getDeviceType(context);
    switch (deviceType) {
      case DeviceType.mobile:
        return 14;
      case DeviceType.tablet:
        return 15;
      case DeviceType.largeTablet:
        return 16;
      case DeviceType.iPadPro13:
        return 17;
      case DeviceType.desktop:
        return 18;
    }
  }

  double _getErrorIconSize(BuildContext context) {
    final deviceType = AppThemeSystem.getDeviceType(context);
    switch (deviceType) {
      case DeviceType.mobile:
        return 24;
      case DeviceType.tablet:
        return 26;
      case DeviceType.largeTablet:
        return 28;
      case DeviceType.iPadPro13:
        return 30;
      case DeviceType.desktop:
        return 32;
    }
  }

  // Méthodes utilitaires
  Color _getImageBackgroundColor(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return isDark ? Colors.grey[800]! : Colors.grey[200]!;
  }

  Color _getShimmerBaseColor(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return isDark ? Colors.grey[800]! : Colors.grey[300]!;
  }

  Color _getShimmerHighlightColor(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return isDark ? Colors.grey[600]! : Colors.grey[100]!;
  }

  Color _getErrorBackgroundColor(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return isDark ? Colors.grey[800]! : Colors.grey[200]!;
  }

  Color _getErrorIconColor(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return isDark ? Colors.grey[500]! : Colors.grey[600]!;
  }

  bool _isFavorite() {
    // Logique pour savoir si le produit est en favoris
    // À remplacer par ta logique métier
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
}
