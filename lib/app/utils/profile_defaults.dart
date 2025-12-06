// Créer un nouveau fichier dans lib/app/utils/profile_defaults.dart

import 'package:flutter/material.dart';

class ProfileDefaults {
  /// Renvoie le chemin de l'image de profil par défaut en fonction du genre
  static String getDefaultProfileImagePath(String gender) {
    // Les chemins d'accès aux images de profil par défaut
    // Assurez-vous que ces fichiers existent dans votre dossier assets
    if (gender.toLowerCase() == 'masculin' || gender.toLowerCase() == 'male') {
      return 'assets/images/default_male_profile.png';
    } else {
      return 'assets/images/default_female_profile.png';
    }
  }

  /// Obtient la couleur d'avatar par défaut en fonction du genre (pour les placeholders)
  static Color getDefaultAvatarColor(String gender) {
    if (gender.toLowerCase() == 'masculin' || gender.toLowerCase() == 'male') {
      return Colors.blue.shade700;
    } else {
      return Colors.pink.shade300;
    }
  }

  /// Crée un widget d'avatar par défaut basé sur le genre
  static Widget getDefaultAvatar(String gender, {double radius = 40}) {
    final String initial =
        gender.toLowerCase() == 'masculin' || gender.toLowerCase() == 'male'
            ? 'H'
            : 'F';
    final Color bgColor = getDefaultAvatarColor(gender);

    return CircleAvatar(
      radius: radius,
      backgroundColor: bgColor,
      child: Text(
        initial,
        style: TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.bold,
          fontSize: radius * 0.8,
        ),
      ),
    );
  }
}
