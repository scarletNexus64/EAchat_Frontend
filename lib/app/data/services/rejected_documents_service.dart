import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart' hide Trans;
import 'package:http/http.dart' as http;
import 'package:eachat/app/data/models/rejected_documents_model.dart';
import 'package:eachat/app/data/core/api_constants.dart';
import 'package:eachat/app/data/storage/temp_storage_service.dart';

class RejectedDocumentsService extends GetxService {
  static RejectedDocumentsService get to => Get.find();

  final _tempStorage = Get.find<TempStorageService>();

  Future<RejectedDocumentsResponse?> checkRejectedDocuments(
      String userId) async {
    try {
      final token = _tempStorage.getAuthToken();

      if (token == null) {
        if (kDebugMode) {
          print('⚠️ Token d\'authentification non trouvé');
        }
        return null;
      }

      final url = '${ApiConstants.rejectedDocuments}?user_id=$userId';

      if (kDebugMode) {
        print('🌐 Appel API rejected documents: $url');
      }

      final response = await http.get(
        Uri.parse(url),
        headers: {
          'Authorization': token,
          'Content-Type': 'application/json',
        },
      );

      if (kDebugMode) {
        print('📊 Statut réponse rejected documents: ${response.statusCode}');
        print('📄 Contenu: ${response.body}');
      }

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final rejectedDocuments = RejectedDocumentsResponse.fromJson(data);

        if (kDebugMode) {
          print(
              '✅ Documents rejetés récupérés: ${rejectedDocuments.totalRejected} documents');
        }

        return rejectedDocuments;
      } else {
        if (kDebugMode) {
          print('⚠️ Aucun document rejeté trouvé ou erreur API');
        }
        return null;
      }
    } catch (e, stackTrace) {
      if (kDebugMode) {
        print('❌ Erreur lors de la vérification des documents rejetés: $e');
        print('📍 Stack trace: $stackTrace');
      }
      return null;
    }
  }

  Future<bool> hasRejectedDocuments(String userId) async {
    try {
      final rejectedDocs = await checkRejectedDocuments(userId);
      return rejectedDocs != null && rejectedDocs.totalRejected > 0;
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur lors de la vérification des documents rejetés: $e');
      }
      return false;
    }
  }
}
