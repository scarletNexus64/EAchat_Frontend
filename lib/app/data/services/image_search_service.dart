// lib/app/data/services/image_search_service.dart

import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:get/get.dart';
import 'package:eachat/app/data/core/api_constants.dart';
import 'package:eachat/app/data/models/ngoma_similar_image.dart';
import 'package:eachat/app/data/storage/temp_storage_service.dart';
import 'package:image_picker/image_picker.dart';

class ImageSearchService extends GetxService {
  final TempStorageService _tempStorage = Get.find<TempStorageService>();
  final ImagePicker _picker = ImagePicker();

  Future<File?> pickImageFromGallery() async {
    try {
      final XFile? pickedFile = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 70,
      );

      if (pickedFile != null) {
        return File(pickedFile.path);
      }
      return null;
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur lors de la sélection de l\'image: $e');
      }
      return null;
    }
  }

  Future<File?> takePhoto() async {
    try {
      final XFile? pickedFile = await _picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 70,
      );

      if (pickedFile != null) {
        return File(pickedFile.path);
      }
      return null;
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur lors de la prise de photo: $e');
      }
      return null;
    }
  }

  Future<List<SimilarImage>> searchSimilarImages(File imageFile) async {
    try {
      final token = _tempStorage.getAuthToken();
      if (token == null) {
        throw Exception('Token d\'authentification non trouvé');
      }

      var request = http.MultipartRequest(
        'POST',
        Uri.parse('${ApiConstants.baseUrl}/image-search/'),
      );

      request.headers.addAll({
        'Authorization': token,
      });

      request.files.add(
        await http.MultipartFile.fromPath('image', imageFile.path),
      );

      if (kDebugMode) {
        print('🔍 Envoi de la requête de recherche d\'images similaires');
        print('🔗 URL: ${ApiConstants.baseUrl}/image-search/');
      }

      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      if (kDebugMode) {
        print('📥 Code de statut: ${response.statusCode}');
        print('📥 Corps de la réponse: ${response.body}');
      }

      if (response.statusCode == 200) {
        final List<dynamic> jsonData = json.decode(response.body);

        return jsonData.map((item) => SimilarImage.fromJson(item)).toList();
      } else if (response.statusCode == 400) {
        throw Exception('Aucune image fournie');
      } else if (response.statusCode == 404) {
        throw Exception('Aucune image similaire trouvée');
      } else {
        throw Exception('Erreur lors de la recherche: ${response.statusCode}');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur lors de la recherche d\'images similaires: $e');
      }
      rethrow;
    }
  }
}
