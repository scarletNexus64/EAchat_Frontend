import 'package:flutter/material.dart';
import 'package:get/get.dart' hide Trans;
import 'package:easy_localization/easy_localization.dart';
import 'package:eachat/app/data/models/ngoma_profile.dart';
import 'package:eachat/app/modules/profile/controllers/profile_controller.dart';
import 'package:eachat/app/utils/frozen_effect_widget.dart';

class PostGalleryView extends StatefulWidget {
  final List<GalleryItem> posts;
  final int initialPostIndex;

  const PostGalleryView({
    super.key,
    required this.posts,
    required this.initialPostIndex,
  });

  @override
  State<PostGalleryView> createState() => _PostGalleryViewState();
}

class _PostGalleryViewState extends State<PostGalleryView> {
  late PageController _verticalPageController;
  late List<PageController> _horizontalPageControllers;
  int _currentIndex = 0;
  final Map<int, int> _currentImageIndices = {};

  final Map<int, bool> _expandedDescriptions = {};
  final ProfileController controller = Get.find<ProfileController>();

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialPostIndex;
    _verticalPageController =
        PageController(initialPage: widget.initialPostIndex);
    _horizontalPageControllers = List.generate(
      widget.posts.length,
      (index) => PageController(),
    );

    for (var i = 0; i < widget.posts.length; i++) {
      _currentImageIndices[i] = 0;
      _expandedDescriptions[i] = false; // Initialiser comme non-développé
    }
  }

  void _toggleDescriptionExpanded(int itemIndex) {
    setState(() {
      _expandedDescriptions[itemIndex] =
          !(_expandedDescriptions[itemIndex] ?? false);
    });
  }

  @override
  void dispose() {
    _verticalPageController.dispose();
    for (var controller in _horizontalPageControllers) {
      controller.dispose();
    }
    super.dispose();
  }

  bool shouldShowCertification() {
    // Vérifier si l'utilisateur a une certification active
    return controller.hasActiveCertification.value;
  }

// Modifier la méthode build dans PostGalleryView (profile_gallery_view.dart)
// Ajouter le FrozenEffectWidget autour du contenu de la page

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.black.withValues(alpha: 0.5),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close, color: Colors.white),
          onPressed: () => Get.back(),
        ),
      ),
      body: PageView.builder(
        controller: _verticalPageController,
        scrollDirection: Axis.vertical,
        physics: const BouncingScrollPhysics(),
        itemCount: widget.posts.length,
        onPageChanged: (index) => setState(() => _currentIndex = index),
        itemBuilder: (context, itemIndex) {
          final item = widget.posts[itemIndex];
          final isItemFrozen = controller.isItemFrozen(item);
          final frozenBadgeText = controller.getFrozenBadgeText(item);

          return FrozenEffectWidget(
            isFrozen: isItemFrozen,
            showBadge: false, // On va afficher un badge personnalisé
            child: Column(
              children: [
                // Images carousel
                Expanded(
                  child: Stack(
                    children: [
                      item.images.isEmpty
                          ? Container(
                              color: Colors.grey[900],
                              child: const Center(
                                child: Icon(
                                  Icons.broken_image,
                                  color: Colors.white,
                                  size: 50,
                                ),
                              ),
                            )
                          : PageView.builder(
                              controller: _horizontalPageControllers[itemIndex],
                              onPageChanged: (index) {
                                setState(() {
                                  _currentImageIndices[itemIndex] = index;
                                });
                              },
                              itemCount: item.images.length,
                              itemBuilder: (context, imageIndex) {
                                // Validation de sécurité pour éviter les erreurs de données
                                if (imageIndex >= item.images.length) {
                                  return Container(
                                    color: Colors.grey[900],
                                    child: const Center(
                                      child: Icon(
                                        Icons.broken_image,
                                        color: Colors.white,
                                        size: 50,
                                      ),
                                    ),
                                  );
                                }

                                final imageUrl =
                                    item.images[imageIndex].imageUrl;
                                if (imageUrl.isEmpty) {
                                  return Container(
                                    color: Colors.grey[900],
                                    child: const Center(
                                      child: Icon(
                                        Icons.broken_image,
                                        color: Colors.white,
                                        size: 50,
                                      ),
                                    ),
                                  );
                                }

                                return InteractiveViewer(
                                  minScale: 1.0,
                                  maxScale: 3.0,
                                  child: GestureDetector(
                                    onTap: () => Get.back(),
                                    child: Center(
                                      child: AspectRatio(
                                        aspectRatio: 1,
                                        child: Image.network(
                                          imageUrl,
                                          fit: BoxFit.contain,
                                          loadingBuilder: (context, child,
                                              loadingProgress) {
                                            if (loadingProgress == null) {
                                              return child;
                                            }
                                            return Container(
                                              color: Colors.grey[900],
                                              child: Center(
                                                child:
                                                    CircularProgressIndicator(
                                                  value: loadingProgress
                                                              .expectedTotalBytes !=
                                                          null
                                                      ? loadingProgress
                                                              .cumulativeBytesLoaded /
                                                          loadingProgress
                                                              .expectedTotalBytes!
                                                      : null,
                                                  color: Colors.white,
                                                  strokeWidth: 2,
                                                ),
                                              ),
                                            );
                                          },
                                          errorBuilder:
                                              (context, error, stackTrace) {
                                            // Debug: Afficher l'URL qui pose problème
                                            print(
                                                '❌ Erreur image dans gallery: ${item.images[imageIndex].imageUrl}');
                                            print('❌ Erreur: $error');
                                            return Container(
                                              color: Colors.grey[900],
                                              child: const Center(
                                                child: Icon(
                                                  Icons.broken_image,
                                                  color: Colors.white,
                                                  size: 50,
                                                ),
                                              ),
                                            );
                                          },
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),

                      // Badge frozen personnalisé en haut à droite
                      if (isItemFrozen)
                        Positioned(
                          top: 100,
                          right: 16,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  Colors.blue[400]!.withValues(alpha: 0.95),
                                  Colors.blue[600]!.withValues(alpha: 0.95),
                                ],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              borderRadius: BorderRadius.circular(20),
                              boxShadow: [
                                BoxShadow(
                                  color:
                                      Colors.blue[900]!.withValues(alpha: 0.4),
                                  blurRadius: 12,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.3),
                                width: 1.5,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.ac_unit,
                                  size: 20,
                                  color: Colors.white,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  frozenBadgeText,
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),

                      // Indicateurs de pages si plusieurs images
                      if (item.images.length > 1)
                        Positioned(
                          bottom: 20,
                          left: 0,
                          right: 0,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: List.generate(
                              item.images.length,
                              (index) => Container(
                                margin:
                                    const EdgeInsets.symmetric(horizontal: 4),
                                width: 8,
                                height: 8,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color:
                                      _currentImageIndices[itemIndex] == index
                                          ? Colors.white
                                          : Colors.white.withValues(alpha: 0.4),
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),

                // Section des métadonnées (nom, prix, description)
                _buildDescriptionSection(item, itemIndex),
              ],
            ),
          );
        },
      ),
    );
  }

  String getCertificationType() {
    return controller.certificationType.value;
    return 'classic'; // Valeur par défaut
  }

// Méthode pour obtenir la couleur de certification
  Color getCertificationColor() {
    final certificationType = getCertificationType();
    switch (certificationType) {
      case 'eco':
        return Colors.blue;
      case 'vip':
        return Colors.amber;
      case 'classic':
      default:
        return Colors.green;
    }
  }

  Widget _buildImageView(GalleryItem item, int itemIndex, int imageIndex) {
    final image = item.images[imageIndex];

    return Stack(
      children: [
        GestureDetector(
          onTap: () {}, // Consomme les taps pour éviter les conflits
          child: InteractiveViewer(
            minScale: 1.0,
            maxScale: 2.5,
            panEnabled: false, // Désactiver le pan pour éviter les conflits
            scaleEnabled: true,
            constrained: true,
            child: Center(
              child: Hero(
                tag: 'item_${item.id}_${image.id}',
                child: Image.network(
                  image.imageUrl,
                  fit: BoxFit.contain,
                  loadingBuilder: (context, child, loadingProgress) {
                    if (loadingProgress == null) return child;
                    return Center(
                      child: CircularProgressIndicator(
                        value: loadingProgress.expectedTotalBytes != null
                            ? loadingProgress.cumulativeBytesLoaded /
                                loadingProgress.expectedTotalBytes!
                            : null,
                        color: Colors.white,
                      ),
                    );
                  },
                  errorBuilder: (context, error, stackTrace) {
                    print('❌ Erreur chargement image: $error');
                    return Container(
                      color: Colors.grey[800],
                      child: const Icon(
                        Icons.image_not_supported,
                        color: Colors.white54,
                        size: 48,
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        ),

        // Badge de certification en haut à droite
        // if (shouldShowCertification())
        //   Positioned(
        //     top: MediaQuery.of(context).padding.top + 14,
        //     right: 16,
        //     child: Container(
        //       padding: const EdgeInsets.all(6),
        //       decoration: BoxDecoration(
        //         color: Colors.black54,
        //         shape: BoxShape.circle,
        //       ),
        //       child: Icon(
        //         Icons.verified,
        //         color: getCertificationColor(),
        //         size: 28,
        //       ),
        //     ),
        //   ),

        if (item.images.length > 1)
          Positioned(
            top: MediaQuery.of(context).padding.top + 16,
            left: 0,
            right: 0,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                item.images.length,
                (index) => Container(
                  width: 8,
                  height: 8,
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: index == imageIndex
                        ? Colors.white
                        : Colors.white.withValues(alpha: 0.5),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildDescriptionSection(GalleryItem item, int itemIndex) {
    // Vérifier si le produit a une description (après mise à jour de la classe GalleryItem)
    final bool hasDescription =
        item.description != null && item.description!.isNotEmpty;
    final bool isExpanded = _expandedDescriptions[itemIndex] ?? false;

    return Container(
      color: Colors.black.withValues(alpha: 0.7),
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).padding.bottom + 16,
        left: 16,
        right: 16,
        top: 16,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          // Afficher le nom du produit si disponible
          if (item.name != null && item.name!.isNotEmpty)
            Text(
              item.name!,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),

          // Afficher le prix si disponible
          if (item.price != null &&
              item.price != 'null' &&
              item.price!.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8.0),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.green.withValues(alpha: 0.7),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  'gallery_view.price_label'
                      .tr(namedArgs: {'price': _formatPrice(item.price)}),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),

          // Nouvelle section pour la description avec expansion
          if (hasDescription)
            Padding(
              padding: const EdgeInsets.only(top: 12.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'gallery_view.description_label'.tr(),
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 6),
                  GestureDetector(
                    onTap: () => _toggleDescriptionExpanded(itemIndex),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.black26,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.description!,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 14,
                            ),
                            maxLines: isExpanded ? null : 2,
                            overflow: isExpanded
                                ? TextOverflow.visible
                                : TextOverflow.ellipsis,
                          ),
                          if (item.description!.length > 80)
                            Align(
                              alignment: Alignment.centerRight,
                              child: Padding(
                                padding: const EdgeInsets.only(top: 4.0),
                                child: Text(
                                  isExpanded
                                      ? 'gallery_view.see_less'.tr()
                                      : 'gallery_view.see_more'.tr(),
                                  style: TextStyle(
                                    color: Colors.blue,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),

          const SizedBox(height: 12),
          _buildAuthorRow(item),
        ],
      ),
    );
  }

  Widget _buildAuthorRow(GalleryItem item) {
    bool isPremium = item.packages.isNotEmpty;
    // Déterminer le type de souscription
    String subscriptionType = "gallery_view.standard".tr();
    if (item.subscriptionId != null) {
      // Vérifier si c'est un essai gratuit ou un package premium
      final package = item.packages.isNotEmpty ? item.packages.first : null;
      if (package != null) {
        subscriptionType = package.name;
      } else if (item.subscriptionId! > 0) {
        // C'est une souscription premium sans package défini
        subscriptionType = "gallery_view.premium".tr();
      }
    }

    return Row(
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _getTimeAgo(item.createdAt),
              style: TextStyle(
                color: Colors.grey[400],
                fontSize: 12,
              ),
            ),
          ],
        ),
        const Spacer(),
        if (isPremium)
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 6,
            ),
            decoration: BoxDecoration(
              color: Colors.amber[400],
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                const Icon(Icons.star, size: 16, color: Colors.black87),
                const SizedBox(width: 4),
                Text(
                  subscriptionType,
                  style: const TextStyle(
                    color: Colors.black87,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  String _formatPrice(String? price) {
    if (price == null || price.isEmpty || price == 'null') {
      return 'gallery_view.not_specified'.tr();
    }

    final priceValue = double.tryParse(price);
    if (priceValue == null || priceValue <= 0) {
      return 'gallery_view.not_specified'.tr();
    }

    final formatter = NumberFormat('#,##0', 'fr_FR');
    return '${formatter.format(priceValue)} FCFA';
  }

  String _getTimeAgo(DateTime dateTime) {
    final difference = DateTime.now().difference(dateTime);
    if (difference.inDays > 365) {
      return '${(difference.inDays / 365).floor()} an${difference.inDays >= 730 ? 's' : ''}';
    } else if (difference.inDays > 30) {
      return '${(difference.inDays / 30).floor()} mois';
    } else if (difference.inDays > 0) {
      return '${difference.inDays} jour${difference.inDays > 1 ? 's' : ''}';
    } else if (difference.inHours > 0) {
      return '${difference.inHours}h';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes}min';
    } else {
      return 'time.just_now'.tr();
    }
  }
}
