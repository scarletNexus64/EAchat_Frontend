import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:eachat/app/data/models/ngoma_paymentrequest.dart';
import 'package:eachat/app/data/services/cni_verification_service.dart';
import '../core/api_constants.dart';
import 'package:eachat/app/data/storage/temp_storage_service.dart';

class PaymentProvider extends GetxService {
  final TempStorageService _storageService = Get.find<TempStorageService>();

  Future<Response> initiatePayment(PaymentRequest request) async {
    try {
      if (kDebugMode) {
        print('🌐 Initiating payment: ${request.toJson()}');
      }

      final token = _storageService.getAuthToken();

      if (token == null) {
        if (kDebugMode) {
          print('❌ Auth token is null');
        }
        return Response(
          statusCode: 401,
          body: {'error': 'Authentication token is missing'},
        );
      }

      final headers = {
        ...ApiConstants.defaultHeaders,
        'Authorization': token,
      };

      final url = Uri.parse(ApiConstants.paymentComplete);

      if (kDebugMode) {
        print('🔍 Payment URL: $url');
        print('🔑 Using headers: $headers');
      }

      final response = await http.post(
        url,
        headers: headers,
        body: json.encode(request.toJson()),
      );

      if (kDebugMode) {
        print('📥 Payment response status code: ${response.statusCode}');
        print('📥 Payment response body: ${response.body}');
      }

      if (response.statusCode == 200) {
        final decodedBody = json.decode(response.body);
        // ignore: unused_local_variable
        final paymentResponse = PaymentResponse.fromJson(decodedBody);

        return Response(
          statusCode: response.statusCode,
          body: decodedBody,
        );
      } else {
        return Response(
          statusCode: response.statusCode,
          body: json.decode(response.body),
        );
      }
    } catch (e, stackTrace) {
      if (kDebugMode) {
        print('❌ Error in PaymentProvider.initiatePayment: $e');
        print('📍 Stack trace: $stackTrace');
      }
      return Response(
        statusCode: 500,
        body: {'error': 'An error occurred: ${e.toString()}'},
      );
    }
  }

  Future<Response> checkPaymentStatus(String reference) async {
    try {
      if (kDebugMode) {
        print('🌐 Checking payment status for reference: $reference');
      }

      final token = _storageService.getAuthToken();

      if (token == null) {
        if (kDebugMode) {
          print('❌ Auth token is null');
        }
        return Response(
          statusCode: 401,
          body: {'error': 'Authentication token is missing'},
        );
      }

      final headers = {
        ...ApiConstants.defaultHeaders,
        'Authorization': token,
      };

      final url = Uri.parse('${ApiConstants.paymentStatus}$reference/');

      if (kDebugMode) {
        print('🔍 Status check URL: $url');
      }

      final response = await http.get(
        url,
        headers: headers,
      );

      if (kDebugMode) {
        print('📥 Status check response code: ${response.statusCode}');
        print('📥 Status check response body: ${response.body}');
      }

      if (response.statusCode == 200) {
        final decodedBody = json.decode(response.body);
        return Response(
          statusCode: response.statusCode,
          body: decodedBody,
        );
      } else {
        return Response(
          statusCode: response.statusCode,
          body: json.decode(response.body),
        );
      }
    } catch (e, stackTrace) {
      if (kDebugMode) {
        print('❌ Error in PaymentProvider.checkPaymentStatus: $e');
        print('📍 Stack trace: $stackTrace');
      }
      return Response(
        statusCode: 500,
        body: {'error': 'An error occurred: ${e.toString()}'},
      );
    }
  }

  Future<Response> uploadCNI(CNIUploadRequest cniRequest) async {
    try {
      if (kDebugMode) {
        print('🌐 Uploading CNI images');
        print('🔍 CNI Recto path: ${cniRequest.cniRecto}');
        print('🔍 CNI Verso path: ${cniRequest.cniVerso}');
      }

      final token = _storageService.getAuthToken();

      if (token == null) {
        if (kDebugMode) {
          print('❌ Auth token is null');
        }
        return Response(
          statusCode: 401,
          body: {'error': 'Authentication token is missing'},
        );
      }

      final url = Uri.parse(ApiConstants.cniUpload);
      var multipartRequest = http.MultipartRequest('POST', url);

      multipartRequest.headers.addAll({
        'Authorization': token,
      });

      multipartRequest.files.add(
        await http.MultipartFile.fromPath('cni_recto', cniRequest.cniRecto),
      );
      multipartRequest.files.add(
        await http.MultipartFile.fromPath('cni_verso', cniRequest.cniVerso),
      );

      if (kDebugMode) {
        print('📤 Sending multipart request to: $url');
        print('📤 Files attached: ${multipartRequest.files.length}');
      }
      var streamedResponse = await multipartRequest.send();
      var response = await http.Response.fromStream(streamedResponse);

      if (kDebugMode) {
        print('📥 CNI upload response code: ${response.statusCode}');
        print('📥 CNI upload response body: ${response.body}');
      }

      if (response.statusCode == 200 || response.statusCode == 201) {
        final decodedBody = json.decode(response.body);
        return Response(
          statusCode: response.statusCode,
          body: decodedBody,
        );
      } else {
        return Response(
          statusCode: response.statusCode,
          body: json.decode(response.body),
        );
      }
    } catch (e, stackTrace) {
      if (kDebugMode) {
        print('❌ Error in PaymentProvider.uploadCNI: $e');
        print('📍 Stack trace: $stackTrace');
      }
      return Response(
        statusCode: 500,
        body: {'error': 'An error occurred: ${e.toString()}'},
      );
    }
  }

  // lib/app/data/provider/paymentProvider.dart - Méthode uploadDocuments mise à jour

  Future<Response> uploadDocuments(DocumentUploadRequest request) async {
    try {
      if (kDebugMode) {
        print('🌐 Uploading documents');
        print('🔍 Document type: ${request.documentType}');
        print('🔍 Recto path: ${request.rectoPath}');
        print('🔍 Verso path: ${request.versoPath ?? "Not provided"}');
      }

      final token = _storageService.getAuthToken();

      if (token == null) {
        if (kDebugMode) {
          print('❌ Auth token is null');
        }
        return Response(
          statusCode: 401,
          body: {'error': 'Authentication token is missing'},
        );
      }

      final url = Uri.parse(ApiConstants.cniUpload);
      var multipartRequest = http.MultipartRequest('POST', url);

      // Headers
      multipartRequest.headers['Authorization'] = token;

      // Ajouter le type de document
      multipartRequest.fields['document_type'] = request.documentType;

      // Ajouter le fichier recto
      try {
        var rectoFile = await http.MultipartFile.fromPath(
          'cni_recto',
          request.rectoPath,
        );
        multipartRequest.files.add(rectoFile);
      } catch (e) {
        if (kDebugMode) {
          print('❌ Error adding recto file: $e');
        }
        return Response(
          statusCode: 400,
          body: {'error': 'Failed to add recto file: ${e.toString()}'},
        );
      }

      // Ajouter le fichier verso si fourni
      if (request.versoPath != null) {
        try {
          var versoFile = await http.MultipartFile.fromPath(
            'cni_verso',
            request.versoPath!,
          );
          multipartRequest.files.add(versoFile);
        } catch (e) {
          if (kDebugMode) {
            print('❌ Error adding verso file: $e');
          }
          return Response(
            statusCode: 400,
            body: {'error': 'Failed to add verso file: ${e.toString()}'},
          );
        }
      }

      if (kDebugMode) {
        print('📤 Sending multipart request...');
        print('Files count: ${multipartRequest.files.length}');
        print('Fields: ${multipartRequest.fields}');
      }

      final streamedResponse = await multipartRequest.send();
      final response = await http.Response.fromStream(streamedResponse);

      if (kDebugMode) {
        print('📥 Upload response code: ${response.statusCode}');
        print('📥 Upload response body: ${response.body}');
      }

      if (response.statusCode == 200 || response.statusCode == 201) {
        return Response(
          statusCode: response.statusCode,
          body: json.decode(response.body),
        );
      } else {
        return Response(
          statusCode: response.statusCode,
          body: json.decode(response.body),
        );
      }
    } catch (e, stackTrace) {
      if (kDebugMode) {
        print('❌ Error in PaymentProvider.uploadDocuments: $e');
        print('📍 Stack trace: $stackTrace');
      }
      return Response(
        statusCode: 500,
        body: {'error': 'An error occurred: ${e.toString()}'},
      );
    }
  }

  // Méthode pour récupérer l'historique des vérifications
  Future<Response> getVerificationHistory() async {
    try {
      final token = _storageService.getAuthToken();

      if (token == null) {
        return Response(
          statusCode: 401,
          body: {'error': 'Authentication token is missing'},
        );
      }

      final url = Uri.parse('${ApiConstants.baseUrl}/api/cni/history/');
      final response = await http.get(
        url,
        headers: {
          'Authorization': token,
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        return Response(
          statusCode: response.statusCode,
          body: json.decode(response.body),
        );
      } else {
        return Response(
          statusCode: response.statusCode,
          body: json.decode(response.body),
        );
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error fetching verification history: $e');
      }
      return Response(
        statusCode: 500,
        body: {'error': 'An error occurred: ${e.toString()}'},
      );
    }
  }

  // Méthode pour récupérer le statut d'une vérification spécifique
  Future<Response> getVerificationStatus(int verificationId) async {
    try {
      final token = _storageService.getAuthToken();

      if (token == null) {
        return Response(
          statusCode: 401,
          body: {'error': 'Authentication token is missing'},
        );
      }

      final url = Uri.parse(
          '${ApiConstants.baseUrl}/api/cni/verification/$verificationId/');
      final response = await http.get(
        url,
        headers: {
          'Authorization': token,
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        return Response(
          statusCode: response.statusCode,
          body: json.decode(response.body),
        );
      } else {
        return Response(
          statusCode: response.statusCode,
          body: json.decode(response.body),
        );
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error fetching verification status: $e');
      }
      return Response(
        statusCode: 500,
        body: {'error': 'An error occurred: ${e.toString()}'},
      );
    }
  }
}
