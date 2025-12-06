import 'package:flutter/material.dart';
import 'package:eachat/app/data/models/product_audience.dart';
import 'package:eachat/app/utils/theme/app_theme_system.dart';

class AudienceCardWidget extends StatelessWidget {
  final ProductAudience audience;
  final Size size;

  const AudienceCardWidget({
    super.key,
    required this.audience,
    required this.size,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: _getCardWidth(context, size), // Responsive width optimized
      margin: EdgeInsets.only(right: context.elementSpacing),
      padding: EdgeInsets.all(_getCardPadding(context)), // Responsive padding
      decoration: BoxDecoration(
        color: context.surfaceColor,
        borderRadius: BorderRadius.circular(16),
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
        mainAxisSize: MainAxisSize.min, // Important: taille minimale
        children: [
          // En-tête avec nom du produit
          Row(
            children: [
              Container(
                padding: EdgeInsets.all(context.elementSpacing / 2),
                decoration: BoxDecoration(
                  color: AppThemeSystem.primaryColor.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  Icons.trending_up,
                  color: AppThemeSystem.primaryColor,
                  size: context.deviceType == DeviceType.mobile ? 16 : 18,
                ),
              ),
              SizedBox(width: context.elementSpacing / 2),
              Expanded(
                child: Text(
                  audience.productName,
                  style: context.body2.copyWith(
                    color: context.primaryTextColor,
                    fontWeight: FontWeight.bold,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),

          SizedBox(height: _getVerticalSpacing(context, 0.8)),

          // Statistiques principales - Layout amélioré
          Container(
            padding: EdgeInsets.symmetric(
              vertical: _getVerticalSpacing(context, 0.5),
              horizontal: context.elementSpacing * 0.8,
            ),
            decoration: BoxDecoration(
              color: context.surfaceColor,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _buildStatItem(
                    context,
                    'Vues',
                    audience.seenPersons.toString(),
                    Icons.visibility_outlined,
                    AppThemeSystem.infoColor,
                  ),
                ),
                Container(
                  width: 1,
                  height: _getDividerHeight(context),
                  color: Theme.of(context).brightness == Brightness.dark
                      ? AppThemeSystem.grey700
                      : AppThemeSystem.grey300,
                ),
                Expanded(
                  child: _buildStatItem(
                    context,
                    'Clics',
                    audience.clickedPersons.toString(),
                    Icons.touch_app_outlined,
                    AppThemeSystem.successColor,
                  ),
                ),
              ],
            ),
          ),

          SizedBox(height: _getVerticalSpacing(context, 0.4)),

          // Taux de clic - Design amélioré
          Container(
            width: double.infinity,
            padding: EdgeInsets.symmetric(
              horizontal: context.elementSpacing * 0.8,
              vertical: _getVerticalSpacing(context, 0.25),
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
              borderRadius: BorderRadius.circular(10),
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
                    style: _getClickRateTextStyle(context),
                  ),
                ),
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: context.elementSpacing / 2,
                    vertical: context.elementSpacing / 8,
                  ),
                  decoration: BoxDecoration(
                    color: _getPerformanceColor(audience.clickThroughRate),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    '${audience.clickThroughRate.toStringAsFixed(1)}%',
                    style: _getClickRateValueStyle(context),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem(BuildContext context, String label, String value,
      IconData icon, Color color) {
    return Flexible(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  icon,
                  color: color,
                  size: _getIconSize(context),
                ),
                SizedBox(width: context.elementSpacing / 6),
                Flexible(
                  child: Text(
                    value,
                    style: _getStatValueStyle(context),
                    textAlign: TextAlign.center,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: _getVerticalSpacing(context, 0.15)),
          Flexible(
            child: Text(
              label,
              style: context.caption.copyWith(
                color: context.secondaryTextColor,
                fontWeight: FontWeight.w500,
                fontSize: context.deviceType == DeviceType.mobile ? 9 : null,
              ),
              textAlign: TextAlign.center,
              overflow: TextOverflow.ellipsis,
              maxLines: 1,
            ),
          ),
        ],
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

  // Helper methods for responsive design
  double _getCardWidth(BuildContext context, Size size) {
    switch (context.deviceType) {
      case DeviceType.mobile:
        // Adaptation pour les très petits écrans iPhone
        if (size.width < 375) {
          return size.width * 0.88; // Plus large pour petits écrans
        }
        return size.width * 0.84;
      case DeviceType.tablet:
        return size.width * 0.48; // Augmenté de 0.45 à 0.48
      case DeviceType.largeTablet:
        return size.width * 0.44; // Augmenté de 0.42 à 0.44
      case DeviceType.iPadPro13:
        return size.width * 0.40; // Augmenté de 0.38 à 0.40
      case DeviceType.desktop:
        return size.width * 0.37; // Augmenté de 0.35 à 0.37
    }
  }

  double _getDividerHeight(BuildContext context) {
    switch (context.deviceType) {
      case DeviceType.mobile:
        return context.elementSpacing * 1.5;
      case DeviceType.tablet:
        return context.elementSpacing * 1.8;
      case DeviceType.largeTablet:
      case DeviceType.iPadPro13:
      case DeviceType.desktop:
        return context.elementSpacing * 2;
    }
  }

  double _getIconSize(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    switch (context.deviceType) {
      case DeviceType.mobile:
        // Plus petit pour les très petits écrans
        return screenWidth < 375 ? 12 : 14;
      case DeviceType.tablet:
        return 16;
      case DeviceType.largeTablet:
        return 18;
      case DeviceType.iPadPro13:
      case DeviceType.desktop:
        return 20;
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

  TextStyle _getClickRateTextStyle(BuildContext context) {
    switch (context.deviceType) {
      case DeviceType.mobile:
        return context.caption.copyWith(
          color: context.primaryTextColor.withValues(alpha: 0.8),
          fontWeight: FontWeight.w500,
        );
      case DeviceType.tablet:
      case DeviceType.largeTablet:
      case DeviceType.iPadPro13:
      case DeviceType.desktop:
        return context.body2.copyWith(
          color: context.primaryTextColor.withValues(alpha: 0.8),
          fontWeight: FontWeight.w500,
        );
    }
  }

  TextStyle _getClickRateValueStyle(BuildContext context) {
    switch (context.deviceType) {
      case DeviceType.mobile:
        return context.caption.copyWith(
          color: AppThemeSystem.whiteColor,
          fontWeight: FontWeight.bold,
        );
      case DeviceType.tablet:
      case DeviceType.largeTablet:
      case DeviceType.iPadPro13:
      case DeviceType.desktop:
        return context.body2.copyWith(
          color: AppThemeSystem.whiteColor,
          fontWeight: FontWeight.bold,
        );
    }
  }

  // Helper method for responsive vertical spacing
  double _getVerticalSpacing(BuildContext context, double factor) {
    switch (context.deviceType) {
      case DeviceType.mobile:
        return context.elementSpacing * factor;
      case DeviceType.tablet:
        return context.elementSpacing *
            factor *
            0.6; // Réduit de 0.7 à 0.6 pour plus d'espace
      case DeviceType.largeTablet:
        return context.elementSpacing * factor * 0.75; // Réduit de 0.8 à 0.75
      case DeviceType.iPadPro13:
      case DeviceType.desktop:
        return context.elementSpacing * factor * 0.85; // Réduit de 0.9 à 0.85
    }
  }

  // Helper method for responsive card padding
  double _getCardPadding(BuildContext context) {
    switch (context.deviceType) {
      case DeviceType.mobile:
        return context.horizontalPadding * 0.8;
      case DeviceType.tablet:
        return context.horizontalPadding *
            0.55; // Réduit de 0.6 à 0.55 pour plus d'espace
      case DeviceType.largeTablet:
        return context.horizontalPadding * 0.65; // Réduit de 0.7 à 0.65
      case DeviceType.iPadPro13:
      case DeviceType.desktop:
        return context.horizontalPadding * 0.7; // Réduit de 0.75 à 0.7
    }
  }
}

class AudiencesSection extends StatelessWidget {
  final List<ProductAudience> audiences;
  final Size size;
  final bool isLoading;
  final VoidCallback? onRefresh;

  const AudiencesSection({
    super.key,
    required this.audiences,
    required this.size,
    this.isLoading = false,
    this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    // TOUJOURS afficher la section, même si vide
    // if (audiences.isEmpty && !isLoading) {
    //   return const SizedBox.shrink();
    // }

    return Container(
      padding: EdgeInsets.all(context.horizontalPadding),
      decoration: BoxDecoration(
        color: context.surfaceColor,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.2),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // En-tête de section
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: EdgeInsets.all(context.elementSpacing),
                    decoration: BoxDecoration(
                      color: AppThemeSystem.primaryColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      Icons.analytics_outlined,
                      color: AppThemeSystem.primaryColor,
                      size: context.deviceType == DeviceType.mobile ? 18 : 22,
                    ),
                  ),
                  SizedBox(width: context.elementSpacing / 2),
                  Text(
                    'Audience des produits',
                    style: context.h5.copyWith(
                      color: context.primaryTextColor,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              if (onRefresh != null)
                GestureDetector(
                  onTap: onRefresh,
                  child: Container(
                    padding: EdgeInsets.all(context.elementSpacing),
                    decoration: BoxDecoration(
                      color: AppThemeSystem.primaryColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      Icons.refresh,
                      color: AppThemeSystem.primaryColor,
                      size: context.deviceType == DeviceType.mobile ? 16 : 20,
                    ),
                  ),
                ),
            ],
          ),

          SizedBox(height: context.elementSpacing),

          // Contenu
          if (isLoading)
            _buildLoadingState(context)
          else if (audiences.isEmpty)
            _buildEmptyState(context)
          else
            _buildAudiencesList(),
        ],
      ),
    );
  }

  Widget _buildLoadingState(BuildContext context) {
    return SizedBox(
      height: _getLoadingHeight(context),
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
      height: _getEmptyStateHeight(context),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.trending_up_outlined,
              color: AppThemeSystem.primaryColor.withValues(alpha: 0.5),
              size: context.deviceType == DeviceType.mobile ? 28 : 36,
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

  Widget _buildAudiencesList() {
    return Builder(
      builder: (context) {
        // Hauteur dynamique basée sur le type d'appareil
        final double listHeight = _getListHeight(context);

        return SizedBox(
          height: listHeight,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            itemCount: audiences.length,
            itemBuilder: (context, index) {
              return AudienceCardWidget(
                audience: audiences[index],
                size: size,
              );
            },
          ),
        );
      },
    );
  }

  // Helper methods for responsive design
  double _getListHeight(BuildContext context) {
    switch (context.deviceType) {
      case DeviceType.mobile:
        return 200; // Plus de hauteur pour mobile
      case DeviceType.tablet:
        return 250; // Augmenté de 240 à 250 pour éviter l'overflow
      case DeviceType.largeTablet:
        return 240; // Augmenté de 230 à 240
      case DeviceType.iPadPro13:
        return 235; // Augmenté de 225 à 235
      case DeviceType.desktop:
        return 230; // Augmenté de 220 à 230
    }
  }

  double _getLoadingHeight(BuildContext context) {
    switch (context.deviceType) {
      case DeviceType.mobile:
        return 120;
      case DeviceType.tablet:
        return 140;
      case DeviceType.largeTablet:
      case DeviceType.iPadPro13:
      case DeviceType.desktop:
        return 150;
    }
  }

  double _getEmptyStateHeight(BuildContext context) {
    switch (context.deviceType) {
      case DeviceType.mobile:
        return 100;
      case DeviceType.tablet:
        return 120;
      case DeviceType.largeTablet:
      case DeviceType.iPadPro13:
      case DeviceType.desktop:
        return 130;
    }
  }
}
