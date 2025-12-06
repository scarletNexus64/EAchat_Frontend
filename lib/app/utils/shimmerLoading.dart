// lib/app/widgets/shimmer_loading.dart
import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';
import 'package:eachat/app/utils/theme/app_theme_system.dart';

// ================================
// COULEURS SHIMMER ADAPTATIVES
// ================================

/// Couleurs de shimmer qui s'adaptent au thème
class ShimmerColors {
  static Color getBaseColor(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return isDark ? AppThemeSystem.grey800 : AppThemeSystem.grey300;
  }

  static Color getHighlightColor(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return isDark ? AppThemeSystem.grey700 : AppThemeSystem.grey200;
  }

  static Color getPlaceholderColor(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return isDark ? AppThemeSystem.grey700 : AppThemeSystem.grey400;
  }

  static Color getCardColor(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return isDark ? AppThemeSystem.darkCardColor : AppThemeSystem.cardColor;
  }

  static Color getBorderColor(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return isDark ? AppThemeSystem.grey700 : AppThemeSystem.grey300;
  }
}

// Widget shimmer ultra rapide avec animation minimale
class UltraFastShimmerLoading extends StatelessWidget {
  final Widget child;
  final bool isLoading;

  const UltraFastShimmerLoading({
    super.key,
    required this.child,
    required this.isLoading,
  });

  @override
  Widget build(BuildContext context) {
    if (!isLoading) {
      return child;
    }

    return Shimmer.fromColors(
      baseColor: ShimmerColors.getBaseColor(context),
      highlightColor: ShimmerColors.getHighlightColor(context),
      period: const Duration(milliseconds: 800), // Très rapide
      child: child,
    );
  }
}

// Version statique (sans animation) pour performance maximale
class StaticShimmerLoading extends StatelessWidget {
  final Widget child;
  final bool isLoading;

  const StaticShimmerLoading({
    super.key,
    required this.child,
    required this.isLoading,
  });

  @override
  Widget build(BuildContext context) {
    if (!isLoading) {
      return child;
    }

    // Pas d'animation, juste les placeholders statiques
    return child;
  }
}

// Widget shimmer optimisé et rapide
class FastShimmerLoading extends StatelessWidget {
  final Widget child;
  final bool isLoading;

  const FastShimmerLoading({
    super.key,
    required this.child,
    required this.isLoading,
  });

  @override
  Widget build(BuildContext context) {
    if (!isLoading) {
      return child;
    }

    return Shimmer.fromColors(
      baseColor: ShimmerColors.getBaseColor(context),
      highlightColor: ShimmerColors.getHighlightColor(context),
      period: const Duration(milliseconds: 1200), // Plus rapide
      child: child,
    );
  }
}

// Widget shimmer original (maintenu pour compatibilité)
class ShimmerLoading extends StatelessWidget {
  final Widget child;
  final bool isLoading;
  final Widget? placeholder;

  const ShimmerLoading({
    super.key,
    required this.child,
    required this.isLoading,
    this.placeholder,
  });

  @override
  Widget build(BuildContext context) {
    if (!isLoading) {
      return child;
    }

    return Shimmer.fromColors(
      baseColor: ShimmerColors.getBaseColor(context),
      highlightColor: ShimmerColors.getHighlightColor(context),
      period: const Duration(seconds: 2),
      child: placeholder ?? child,
    );
  }
}

// Widget ultra optimisé pour placeholder de catégorie
class CategoryShimmerPlaceholder extends StatelessWidget {
  const CategoryShimmerPlaceholder({super.key});

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: Container(
        margin: const EdgeInsets.only(right: 8),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: ShimmerColors.getCardColor(context),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: ShimmerColors.getBorderColor(context),
            width: 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Icône placeholder simplifié
            Container(
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                color: ShimmerColors.getPlaceholderColor(context),
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 6),
            // Texte placeholder simplifié
            Container(
              width: 60,
              height: 13,
              decoration: BoxDecoration(
                color: ShimmerColors.getPlaceholderColor(context),
                borderRadius: BorderRadius.circular(6),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Version statique pré-générée pour performance maximale
  static Widget buildFastList({int count = 5}) {
    return Builder(
      builder: (context) => RepaintBoundary(
        child: SizedBox(
          height: 45,
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            scrollDirection: Axis.horizontal,
            children: List.generate(
              count,
              (index) => const CategoryShimmerPlaceholder(),
            ),
          ),
        ),
      ),
    );
  }

  // Version pour liste horizontale optimisée
  static Widget buildList({int count = 5}) {
    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      scrollDirection: Axis.horizontal,
      itemCount: count,
      itemBuilder: (context, index) => const CategoryShimmerPlaceholder(),
    );
  }
}

// Widget ultra optimisé pour placeholder de produit
class ProductShimmerPlaceholder extends StatelessWidget {
  const ProductShimmerPlaceholder({super.key});

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: Container(
        width: 200,
        margin: const EdgeInsets.only(right: 16),
        decoration: BoxDecoration(
          color: ShimmerColors.getCardColor(context),
          borderRadius: const BorderRadius.all(Radius.circular(20)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 3,
              child: Container(
                decoration: BoxDecoration(
                  color: ShimmerColors.getPlaceholderColor(context),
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
                    // Nom du produit
                    Container(
                      width: 140,
                      height: 16,
                      decoration: BoxDecoration(
                        color: ShimmerColors.getPlaceholderColor(context),
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    // Localisation
                    Container(
                      width: 100,
                      height: 12,
                      decoration: BoxDecoration(
                        color: ShimmerColors.getPlaceholderColor(context),
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                    // Prix
                    Container(
                      width: 80,
                      height: 17,
                      decoration: BoxDecoration(
                        color: ShimmerColors.getPlaceholderColor(context),
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Version statique pré-générée pour performance maximale
  static Widget buildFastList({int count = 3}) {
    return Builder(
      builder: (context) => RepaintBoundary(
        child: SizedBox(
          height: 280,
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            scrollDirection: Axis.horizontal,
            children: List.generate(
              count,
              (index) => const ProductShimmerPlaceholder(),
            ),
          ),
        ),
      ),
    );
  }

  // Version pour liste horizontale optimisée
  static Widget buildList({int count = 3}) {
    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      scrollDirection: Axis.horizontal,
      itemCount: count,
      itemBuilder: (context, index) => const ProductShimmerPlaceholder(),
    );
  }
}

// Widget pour créer un placeholder de bannière
class BannerShimmerPlaceholder extends StatelessWidget {
  const BannerShimmerPlaceholder({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: ShimmerColors.getCardColor(context),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.2),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Stack(
        children: [
          // Background shape
          Container(
            width: double.infinity,
            height: double.infinity,
            decoration: BoxDecoration(
              color: ShimmerColors.getPlaceholderColor(context),
              borderRadius: BorderRadius.circular(16),
            ),
          ),

          // Content placeholders
          Positioned(
            bottom: 20,
            left: 20,
            right: 20,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Title placeholder
                Container(
                  width: 200,
                  height: 20,
                  decoration: BoxDecoration(
                    color: ShimmerColors.getBaseColor(context),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                const SizedBox(height: 8),
                // Description placeholder
                Container(
                  width: 150,
                  height: 14,
                  decoration: BoxDecoration(
                    color: ShimmerColors.getBaseColor(context),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ],
            ),
          ),

          // Premium badge placeholder (top right)
          Positioned(
            top: 15,
            right: 15,
            child: Container(
              width: 80,
              height: 24,
              decoration: BoxDecoration(
                color: ShimmerColors.getBaseColor(context),
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
