import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:eachat/app/data/core/api_constants.dart';
import 'package:eachat/app/modules/map/controllers/map_controller.dart';
import 'package:eachat/app/utils/theme/ngoma_theme.dart';

class CustomMarkerWidget extends StatelessWidget {
  final VendorMarker vendor;
  final bool isCurrentUser;

  const CustomMarkerWidget({
    super.key,
    required this.vendor,
    this.isCurrentUser = false,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 85,
      height: 105,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Photo ou icône selon certification
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: _getBorderColor(),
                width: 2.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: _getShadowColor(),
                  blurRadius: 6,
                  spreadRadius: 1,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: ClipOval(
              child: _buildProfileContent(),
            ),
          ),

          const SizedBox(height: 4),

          // Nom du vendor dans une bulle
          Container(
            constraints: const BoxConstraints(maxWidth: 75),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: _getBorderColor(),
                width: 1.2,
              ),
              boxShadow: [
                BoxShadow(
                  color: _getShadowColor().withValues(alpha: 0.3),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  _getDisplayName(),
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                // Badge de certification si applicable
                if (vendor.isCertified)
                  Container(
                    margin: const EdgeInsets.only(top: 2),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: _getCertificationGradient(),
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(6),
                      boxShadow: [
                        BoxShadow(
                          color: vendor.markerColor.withValues(alpha: 0.4),
                          blurRadius: 2,
                          offset: const Offset(0, 1),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          _getCertificationIcon(),
                          size: 8,
                          color: Colors.white,
                        ),
                        const SizedBox(width: 2),
                        Text(
                          vendor.certificationLabel ?? 'Certifié',
                          style: const TextStyle(
                            fontSize: 7,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                            letterSpacing: 0.3,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),

          // Petite flèche pour pointer vers la position exacte
          SizedBox(
            width: 0,
            height: 0,
            child: CustomPaint(
              painter: _TrianglePainter(_getBorderColor()),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProfileContent() {
    // Si c'est l'utilisateur actuel - toujours une icône spéciale
    if (isCurrentUser) {
      return Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              const Color(0xFFE91E63),
              const Color(0xFFE91E63).withValues(alpha: 0.8),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: const Icon(
          Icons.person_pin_circle,
          color: Colors.white,
          size: 24,
        ),
      );
    }

    // Si certifié ET a une photo - afficher la photo
    if (vendor.isCertified &&
        vendor.imageUrl != null &&
        vendor.imageUrl!.isNotEmpty) {
      return Image.network(
        vendor.imageUrl!,
        fit: BoxFit.cover,
        width: 40,
        height: 40,
        cacheWidth: 80,
        cacheHeight: 80,
        errorBuilder: (context, error, stackTrace) => _buildStoreIcon(),
        loadingBuilder: (context, child, loadingProgress) {
          if (loadingProgress == null) return child;
          // Pendant le chargement, afficher l'icône
          return _buildStoreIcon();
        },
      );
    }

    // Sinon - afficher une icône store stylée
    return _buildStoreIcon();
  }

  Widget _buildStoreIcon() {
    // Design moderne pour les non-certifiés
    if (!vendor.isCertified) {
      // Essayer de trouver le logo de la catégorie
      final categoryLogo = _getCategoryLogo(vendor.category);

      return Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              ngoma.primaryColor,
              ngoma.primaryColor.withValues(alpha: 0.8),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Logo de la catégorie ou icône par défaut
            categoryLogo != null
                ? Padding(
                    padding: const EdgeInsets.all(6),
                    child: SvgPicture.network(
                      categoryLogo.startsWith('http')
                          ? categoryLogo
                          : "${ApiConstants.mediaBaseUrl}$categoryLogo",
                      width: 22,
                      height: 22,
                      fit: BoxFit.contain,
                      color: Colors.white,
                      placeholderBuilder: (context) => const Icon(
                        Icons.storefront,
                        color: Colors.white,
                        size: 22,
                      ),
                    ),
                  )
                : Icon(
                    _getDefaultIcon(),
                    color: Colors.white,
                    size: 22,
                  ),
            // Petit badge en bas à droite pour indiquer le type
            Positioned(
              bottom: 2,
              right: 2,
              child: Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  color: Colors.red[400],
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Colors.white,
                    width: 1,
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }

    // Design pour les certifiés sans photo
    final categoryLogo = _getCategoryLogo(vendor.category);

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: _getCertificationGradient(),
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: categoryLogo != null
          ? Padding(
              padding: const EdgeInsets.all(6),
              child: SvgPicture.network(
                categoryLogo.startsWith('http')
                    ? categoryLogo
                    : "${ApiConstants.mediaBaseUrl}$categoryLogo",
                width: 24,
                height: 24,
                fit: BoxFit.contain,
                color: Colors.white,
                placeholderBuilder: (context) => Icon(
                  _getCertificationIcon(),
                  color: Colors.white,
                  size: 24,
                ),
              ),
            )
          : Icon(
              _getCertificationIcon(),
              color: Colors.white,
              size: 24,
            ),
    );
  }

  String? _getCategoryLogo(String categoryName) {
    final categoryLogos = {
      'alimentation': '/media/config/productcategories/Alimentation.png',
      'informatique': '/media/config/productcategories/Informatique.png',
      'bazard': '/media/config/productcategories/Bazard.png',
      'beauté': '/media/categories/beauty-svgrepo-com.svg',
      'construction': '/media/config/productcategories/Construction.png',
      'electroménager':
          '/media/config/productcategories/Electrom%C3%A9nager.png',
      'electronique': '/media/config/productcategories/Electronique.png',
      'emploi': null,
      'evènements': '/media/config/productcategories/Ev%C3%A8nements.png',
      'événements': '/media/config/productcategories/Ev%C3%A8nements.png',
      'industries': '/media/config/productcategories/Industries.png',
      'logement': '/media/config/productcategories/Logement.png',
      'meubles': '/media/config/productcategories/Meubles.png',
      'shopping': '/media/config/productcategories/Shopping.png',
      'voyage': '/media/config/productcategories/Voyage.png',
      'loisir': '/media/config/productcategories/loisir.png',
      'adulte': null,
      'automobile': '/media/config/productcategories/Automobile.png',
      'autres': '/media/categories/beaute.svg',
    };

    // Normaliser le nom de la catégorie
    final normalizedCategory = categoryName.toLowerCase().trim();

    // Chercher une correspondance exacte
    if (categoryLogos.containsKey(normalizedCategory)) {
      return categoryLogos[normalizedCategory];
    }

    // Chercher une correspondance partielle
    for (final entry in categoryLogos.entries) {
      if (normalizedCategory.contains(entry.key) ||
          entry.key.contains(normalizedCategory)) {
        return entry.value;
      }
    }

    // Pas de logo trouvé
    return null;
  }

// Fonction pour obtenir une icône par défaut si pas de logo
  IconData _getDefaultIcon() {
    final categoryLower = vendor.category.toLowerCase();

    if (categoryLower.contains('alimentation') ||
        categoryLower.contains('restaurant')) {
      return Icons.restaurant;
    } else if (categoryLower.contains('informatique') ||
        categoryLower.contains('tech')) {
      return Icons.computer;
    } else if (categoryLower.contains('beauté')) {
      return Icons.spa;
    } else if (categoryLower.contains('construction')) {
      return Icons.construction;
    } else if (categoryLower.contains('electroménager') ||
        categoryLower.contains('électro')) {
      return Icons.kitchen;
    } else if (categoryLower.contains('logement')) {
      return Icons.home;
    } else if (categoryLower.contains('meubles')) {
      return Icons.chair;
    } else if (categoryLower.contains('shopping')) {
      return Icons.shopping_bag;
    } else if (categoryLower.contains('voyage')) {
      return Icons.flight;
    } else if (categoryLower.contains('loisir')) {
      return Icons.sports_esports;
    } else if (categoryLower.contains('automobile')) {
      return Icons.directions_car;
    } else {
      return Icons.storefront;
    }
  }

  IconData _getCertificationIcon() {
    switch (vendor.certificationType) {
      case CertificationType.vip:
        return Icons.workspace_premium;
      case CertificationType.eco:
        return Icons.eco;
      case CertificationType.classic:
        return Icons.verified;
      default:
        return Icons.storefront;
    }
  }

  List<Color> _getCertificationGradient() {
    switch (vendor.certificationType) {
      case CertificationType.vip:
        return [Colors.amber[600]!, Colors.amber[800]!];
      case CertificationType.eco:
        return [Colors.green[600]!, Colors.green[800]!];
      case CertificationType.classic:
        return [Colors.blue[600]!, Colors.blue[800]!];
      default:
        return [ngoma.primaryColor, ngoma.primaryColor.withValues(alpha: 0.8)];
    }
  }

  Color _getBorderColor() {
    if (isCurrentUser) {
      return const Color.fromARGB(
          222, 0, 29, 191); // Rose pour l'utilisateur actuel
    }

    if (vendor.isCertified) {
      return vendor.markerColor;
    }

    // Bordure rouge pour les non-certifiés
    return const Color.fromARGB(197, 188, 187, 187);
  }

  Color _getShadowColor() {
    if (isCurrentUser) {
      return const Color.fromARGB(129, 87, 56, 202);
    }

    if (vendor.isCertified) {
      return vendor.markerColor;
    }

    return const Color.fromARGB(121, 229, 56, 53);
  }

  String _getDisplayName() {
    if (isCurrentUser) {
      return "Moi";
    }

    // Limiter le nom à 12 caractères pour l'affichage
    String name = vendor.name;
    if (name.length > 12) {
      return '${name.substring(0, 10)}..';
    }
    return name;
  }
}

// Painter pour dessiner une petite flèche pointant vers le bas
class _TrianglePainter extends CustomPainter {
  final Color color;

  _TrianglePainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    final path = Path();
    path.moveTo(0, 0); // Point central en haut
    path.lineTo(-6, -8); // Point gauche
    path.lineTo(6, -8); // Point droit
    path.close();

    // Ajouter une petite ombre
    canvas.drawShadow(path, Colors.black.withValues(alpha: 0.3), 2, false);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(CustomPainter oldDelegate) => false;
}

// Widget pour la position actuelle avec animation
class CurrentLocationMarkerWidget extends StatelessWidget {
  const CurrentLocationMarkerWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 60,
      height: 90,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Stack pour l'animation de pulsation
          Stack(
            alignment: Alignment.center,
            children: [
              // Cercle de pulsation externe
              Container(
                width: 45,
                height: 45,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.blue.withValues(alpha: 0.15),
                ),
              ),
              // Cercle de pulsation interne
              Container(
                width: 35,
                height: 35,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.blue.withValues(alpha: 0.25),
                ),
              ),
              // Icône principale
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(
                    colors: [Colors.blue, Color(0xFF1976D2)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  border: Border.all(
                    color: Colors.white,
                    width: 3,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.blue.withValues(alpha: 0.4),
                      blurRadius: 8,
                      spreadRadius: 2,
                    ),
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.2),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.navigation,
                  color: Colors.white,
                  size: 16,
                ),
              ),
            ],
          ),

          const SizedBox(height: 4),

          // Label "Ma position"
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Colors.white, Colors.grey[50]!],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: Colors.blue,
                width: 1.2,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.blue.withValues(alpha: 0.2),
                  blurRadius: 3,
                  offset: const Offset(0, 1),
                ),
              ],
            ),
            child: const Text(
              'Ma position',
              style: TextStyle(
                fontSize: 9,
                fontWeight: FontWeight.bold,
                color: Colors.blue,
                letterSpacing: 0.3,
              ),
            ),
          ),

          // Petite flèche
          SizedBox(
            width: 0,
            height: 0,
            child: CustomPaint(
              painter: _TrianglePainter(Colors.blue),
            ),
          ),
        ],
      ),
    );
  }
}
