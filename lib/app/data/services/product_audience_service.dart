import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:get/get.dart';
import 'package:eachat/app/data/core/api_constants.dart';
import 'package:eachat/app/data/models/product_audience.dart';
import 'package:eachat/app/data/storage/temp_storage_service.dart';

class ProductAudienceService extends GetxService {
  static ProductAudienceService get to => Get.find();

  final _storage = Get.find<TempStorageService>();

  /// Récupère les audiences des produits pour un utilisateur spécifique
  Future<ProductAudienceResponse?> getProductAudiencesByUserId(
      int userId) async {
    try {
      final token = _storage.getAuthToken();
      if (token == null) {
        throw Exception('Token d\'authentification non trouvé');
      }

      final uri = Uri.parse(ApiConstants.productAudienceByUser(userId));

      print('📤 GET Product Audiences URL: $uri');
      print('📤 AUTH TOKEN: $token');

      final response = await http.get(
        uri,
        headers: {
          'Authorization': token,
          'Content-Type': 'application/json',
        },
      );

      print('📥 Product Audiences STATUS: ${response.statusCode}');
      print('📥 Product Audiences BODY: ${response.body}');

      if (response.statusCode == 200) {
        final Map<String, dynamic> jsonData = json.decode(response.body);
        return ProductAudienceResponse.fromJson(jsonData);
      } else {
        print(
            '❌ Erreur lors de la récupération des audiences: ${response.statusCode}');
        return null;
      }
    } catch (e) {
      print('❌ Exception lors de la récupération des audiences: $e');
      return null;
    }
  }

  /// Enregistre une interaction d'audience (vue ou clic)
  Future<CreateAudienceResponse?> createAudienceInteraction(
    CreateAudienceRequest request,
  ) async {
    try {
      final token = _storage.getAuthToken();
      if (token == null) {
        throw Exception('Token d\'authentification non trouvé');
      }

      final uri = Uri.parse(ApiConstants.createAudience);

      print('📤 POST Create Audience URL: $uri');
      print('📤 POST Create Audience DATA: ${request.toJson()}');
      print('📤 AUTH TOKEN: $token');

      final response = await http.post(
        uri,
        headers: {
          'Authorization': token,
          'Content-Type': 'application/json',
        },
        body: json.encode(request.toJson()),
      );

      print('📥 Create Audience STATUS: ${response.statusCode}');
      print('📥 Create Audience BODY: ${response.body}');

      if (response.statusCode == 200) {
        final Map<String, dynamic> jsonData = json.decode(response.body);
        return CreateAudienceResponse.fromJson(jsonData);
      } else {
        print(
            '❌ Erreur lors de l\'enregistrement de l\'interaction: ${response.statusCode}');
        return null;
      }
    } catch (e) {
      print('❌ Exception lors de l\'enregistrement de l\'interaction: $e');
      return null;
    }
  }

  /// Enregistre une vue de produit
  Future<CreateAudienceResponse?> recordProductView({
    required int productId,
    int? userId,
    String? sessionId,
  }) async {
    final request = CreateAudienceRequest(
      productId: productId,
      action: 'view',
      userId: userId,
      sessionId: sessionId,
    );

    return await createAudienceInteraction(request);
  }

  /// Enregistre un clic sur un produit
  Future<CreateAudienceResponse?> recordProductClick({
    required int productId,
    int? userId,
    String? sessionId,
  }) async {
    final request = CreateAudienceRequest(
      productId: productId,
      action: 'click',
      userId: userId,
      sessionId: sessionId,
    );

    return await createAudienceInteraction(request);
  }

  /// Méthode utilitaire pour enregistrer une vue de produit de manière silencieuse
  /// (sans gérer les erreurs pour ne pas perturber l'UX)
  Future<void> trackProductViewSilently({
    required int productId,
    int? userId,
    String? sessionId,
  }) async {
    try {
      await recordProductView(
        productId: productId,
        userId: userId,
        sessionId: sessionId,
      );
    } catch (e) {
      // Log l'erreur mais ne la remonte pas pour ne pas perturber l'UX
      print('ProductAudienceService: Erreur lors du tracking de vue: $e');
    }
  }

  /// Méthode utilitaire pour enregistrer un clic de produit de manière silencieuse
  Future<void> trackProductClickSilently({
    required int productId,
    int? userId,
    String? sessionId,
  }) async {
    try {
      await recordProductClick(
        productId: productId,
        userId: userId,
        sessionId: sessionId,
      );
    } catch (e) {
      // Log l'erreur mais ne la remonte pas pour ne pas perturber l'UX
      print('ProductAudienceService: Erreur lors du tracking de clic: $e');
    }
  }

  /// Formatage des statistiques pour l'affichage
  String formatViewsCount(int count) {
    if (count < 1000) {
      return count.toString();
    } else if (count < 1000000) {
      return '${(count / 1000).toStringAsFixed(1)}K';
    } else {
      return '${(count / 1000000).toStringAsFixed(1)}M';
    }
  }

  /// Formatage du taux de clic pour l'affichage
  String formatClickThroughRate(double ctr) {
    return '${ctr.toStringAsFixed(1)}%';
  }

  /// Obtient la couleur selon le taux de performance
  String getPerformanceColor(double ctr) {
    if (ctr >= 5.0) {
      return 'success'; // Vert
    } else if (ctr >= 2.0) {
      return 'warning'; // Orange
    } else {
      return 'danger'; // Rouge
    }
  }

  /// Obtient le texte de performance selon le taux de clic
  String getPerformanceText(double ctr) {
    if (ctr >= 5.0) {
      return 'Excellent';
    } else if (ctr >= 2.0) {
      return 'Bon';
    } else if (ctr >= 1.0) {
      return 'Moyen';
    } else {
      return 'Faible';
    }
  }

  /// Calcule le temps écoulé depuis la dernière activité
  String getTimeSinceLastActivity(DateTime? lastActivity) {
    if (lastActivity == null) return 'Jamais';

    final now = DateTime.now();
    final difference = now.difference(lastActivity);

    if (difference.inDays > 0) {
      return 'Il y a ${difference.inDays} jour(s)';
    } else if (difference.inHours > 0) {
      return 'Il y a ${difference.inHours}h';
    } else if (difference.inMinutes > 0) {
      return 'Il y a ${difference.inMinutes}min';
    } else {
      return 'À l\'instant';
    }
  }
}
