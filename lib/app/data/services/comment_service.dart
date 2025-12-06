import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:get/get.dart';
import 'package:eachat/app/data/core/api_constants.dart';
import 'package:eachat/app/data/models/ngoma_comment.dart';
import 'package:eachat/app/data/storage/temp_storage_service.dart';

class CommentService extends GetxService {
  final _storage = Get.find<TempStorageService>();

  Future<Map<String, dynamic>> getCommentsByUser({
    required int userId,
    required String type,
    required int page,
  }) async {
    try {
      final token = _storage.getAuthToken();
      if (token == null) {
        throw Exception('Token d\'authentification non trouvé');
      }

      final queryParameters = {
        'user_id': userId.toString(),
        'type': type,
        'page': page.toString(),
        'per_page': '5', // Pagination en groupe de 5
      };

      final uri = Uri.parse(ApiConstants.comments).replace(
        queryParameters: queryParameters,
      );

      print('📤 URL APPEL: $uri');
      print('📤 PARAMS: $queryParameters');
      print('📤 AUTH TOKEN: $token');

      final response = await http.get(
        uri,
        headers: {
          'Authorization': token,
          'Content-Type': 'application/json',
        },
      );

      print('📥 CODE DE STATUT: ${response.statusCode}');

      final truncatedBody = response.body.length > 500
          ? '${response.body.substring(0, 500)}...'
          : response.body;
      print('📥 CORPS DE LA RÉPONSE (tronqué): $truncatedBody');

      if (response.statusCode == 200) {
        final Map<String, dynamic> decodedBody = json.decode(response.body);
        if (decodedBody.containsKey('results')) {
          final List<dynamic> results = decodedBody['results'];

          final bool hasMore = decodedBody['has_more'] ?? (results.length >= 5);
          final int totalCount = decodedBody['total_count'] ?? results.length;

          print('📊 COMMENTAIRES REÇUS: ${results.length}');
          print('📊 NOMBRE TOTAL DE COMMENTAIRES: $totalCount');
          print('📊 HAS MORE: $hasMore');
          return {
            'results': results,
            'has_more': hasMore,
            'total_count': totalCount,
          };
        } else {
          print('⚠️ Format de réponse inattendu: pas de clé "results"');
          return {
            'results': [],
            'has_more': false,
            'total_count': 0,
          };
        }
      } else {
        throw Exception(
          'Échec de la récupération des commentaires: ${response.statusCode}\n${response.body}',
        );
      }
    } catch (e) {
      print('❌ Erreur getCommentsByUser: $e');
      throw Exception('Erreur lors de la récupération des commentaires: $e');
    }
  }

  Future<Comment> submitComment({
    required int receiverId,
    required String content,
    required int rating,
  }) async {
    try {
      final token = _storage.getAuthToken();
      if (token == null) {
        print('❌ Token non trouvé');
        throw Exception('Token d\'authentification non trouvé');
      }

      var request = http.MultipartRequest(
        'POST',
        Uri.parse(ApiConstants.createComment),
      );

      request.headers.addAll({
        'Authorization': token,
      });

      request.fields['receiver'] = receiverId.toString();
      request.fields['content'] = content;
      request.fields['rating'] = rating.toString();

      print('📤 URL APPEL: ${ApiConstants.createComment}');
      print('📤 FORM DATA ENVOYÉES: ${request.fields}');
      print('📤 AUTH TOKEN: $token');

      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      print('📥 CODE DE STATUT: ${response.statusCode}');
      print('📥 CORPS DE LA RÉPONSE: ${response.body}');

      if (response.statusCode == 201) {
        print('✅ Commentaire créé avec succès!');
        final responseData = json.decode(response.body);
        return Comment.fromJson(responseData);
      } else {
        print('❌ Échec de création avec le code ${response.statusCode}');
        print('❌ Message d\'erreur: ${response.body}');
        throw Exception(
          'Échec de l\'envoi du commentaire: ${response.statusCode} - ${response.body}',
        );
      }
    } catch (e) {
      print('❌❌❌ EXCEPTION: $e');
      rethrow;
    }
  }
}
