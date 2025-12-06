// ignore_for_file: unused_import

import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'package:eachat/app/data/core/api_constants.dart';
import 'package:eachat/app/data/models/ngoma_paymentrequest.dart'
    as ngoma_payment;
import 'package:eachat/app/data/provider/paymentProvider.dart';
import 'package:eachat/app/data/storage/temp_storage_service.dart';
import 'package:eachat/app/data/models/ngoma_package.dart';
import 'package:eachat/app/data/models/ngoma_payment_model.dart';

class PaymentService extends GetxService {
  final PaymentProvider _paymentProvider = Get.find<PaymentProvider>();
  final TempStorageService _storageService = Get.find<TempStorageService>();

  // ------------------- NOUVELLES MÉTHODES POUR API DES PAIEMENTS -------------------

  // Récupérer tous les paiements (admin seulement)
  Future<Map<String, dynamic>> getAllPayments({
    int page = 1,
    int size = 20,
    String? status,
    String? dateFrom,
    String? dateTo,
  }) async {
    try {
      final token = _storageService.getAuthToken();

      if (token == null) {
        throw Exception('Token non trouvé, veuillez vous reconnecter');
      }

      var uri = Uri.parse('${ApiConstants.baseUrl}/payments/all/');

      final queryParams = {
        'page': page.toString(),
        'size': size.toString(),
      };

      if (status != null) queryParams['status'] = status;
      if (dateFrom != null) queryParams['date_from'] = dateFrom;
      if (dateTo != null) queryParams['date_to'] = dateTo;

      uri = uri.replace(queryParameters: queryParams);

      final response = await http.get(
        uri,
        headers: {
          'Authorization': token,
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else if (response.statusCode == 403) {
        throw Exception(
            'Accès refusé. Seuls les administrateurs peuvent accéder à cette ressource.');
      } else {
        throw Exception(
            'Erreur lors de la récupération des paiements: ${response.body}');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error in getAllPayments: $e');
      }
      rethrow;
    }
  }

  // Récupérer les paiements d'un utilisateur spécifique
  Future<List<dynamic>> getUserPayments(int userId) async {
    try {
      final token = _storageService.getAuthToken();

      if (token == null) {
        throw Exception('Token non trouvé, veuillez vous reconnecter');
      }

      final response = await http.get(
        Uri.parse('${ApiConstants.baseUrl}/payments/$userId/'),
        headers: {
          'Authorization': token,
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else if (response.statusCode == 404) {
        throw Exception('Utilisateur non trouvé');
      } else if (response.statusCode == 403) {
        throw Exception('Vous n\'êtes pas autorisé à accéder à ces paiements');
      } else {
        throw Exception(
            'Erreur lors de la récupération des paiements: ${response.body}');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error in getUserPayments: $e');
      }
      rethrow;
    }
  }

// Méthode corrigée pour payment_service.dart

  Future<ngoma_payment.PaymentResponse?> renewSubscription({
    required int subscriptionId,
    String? payer,
  }) async {
    try {
      final token = _storageService.getAuthToken();

      if (token == null) {
        throw Exception('Token non trouvé, veuillez vous reconnecter');
      }

      if (kDebugMode) {
        print('🔄 [RenewSubscription] Début du renouvellement');
        print('📱 Subscription ID: $subscriptionId');
        print('📞 Payer: $payer');
      }

      final payload = <String, dynamic>{};
      if (payer != null && payer.isNotEmpty) {
        payload['payer'] = payer;
      }

      final response = await http.post(
        Uri.parse(
            '${ApiConstants.baseUrl}/subscriptions/$subscriptionId/renew/'),
        headers: {
          'Authorization': token,
          'Content-Type': 'application/json',
        },
        body: json.encode(payload),
      );

      if (kDebugMode) {
        print('📥 Response status: ${response.statusCode}');
        print('📥 Response body: ${response.body}');
      }

      if (response.statusCode == 200) {
        final responseData = json.decode(response.body);

        // Extraire les infos de paiement de la réponse
        if (responseData['payment'] != null) {
          final paymentData = responseData['payment'];

          // Créer la structure attendue pour PaymentResponse
          // Map pour 'payment'
          final paymentMap = {
            'reference': paymentData['reference'] ?? '',
            'status': paymentData['status'] ?? 'pending',
            'amount': paymentData['amount']?.toString() ?? '0',
            'external_id': paymentData['external_id'] ?? '',
            'description':
                paymentData['description'] ?? 'Renouvellement de souscription',
            'created_at':
                paymentData['created_at'] ?? DateTime.now().toIso8601String(),
          };

          // Map pour 'freemoResponse' (structure minimale pour la compatibilité)
          final freemoMap = {
            'status': paymentData['status'] ?? 'pending',
            'reference': paymentData['reference'] ?? '',
            'message': responseData['message'] ?? 'Renouvellement en cours',
            'tx_reference': paymentData['reference'] ?? '',
            'amount': paymentData['amount']?.toString() ?? '0',
          };

          // Créer le PaymentResponse avec les deux Maps
          return ngoma_payment.PaymentResponse(
            payment: paymentMap,
            freemoResponse: freemoMap,
          );
        }

        throw Exception('Format de réponse invalide');
      } else if (response.statusCode == 404) {
        throw Exception('Souscription introuvable');
      } else if (response.statusCode == 400) {
        final error = json.decode(response.body);
        throw Exception(error['error'] ?? 'Erreur lors du renouvellement');
      } else {
        throw Exception('Erreur serveur: ${response.statusCode}');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error in renewSubscription: $e');
      }
      rethrow;
    }
  }

  Future<Map<String, dynamic>> checkPaymentStatus(String reference) async {
    try {
      if (kDebugMode) {
        print('🔍 [PaymentService] Vérification du statut pour: $reference');
      }

      final response = await _paymentProvider.checkPaymentStatus(reference);

      if (response.statusCode == 200 && response.body != null) {
        if (kDebugMode) {
          print('✅ Payment status retrieved successfully');
          print('📥 Response body type: ${response.body.runtimeType}');
          print('📥 Response body: ${response.body}');
        }

        // S'assurer que response.body est bien un Map
        if (response.body is Map<String, dynamic>) {
          return response.body as Map<String, dynamic>;
        } else if (response.body is String) {
          // Si c'est une string JSON, la parser
          try {
            final parsed = json.decode(response.body as String);
            if (parsed is Map<String, dynamic>) {
              return parsed;
            }
          } catch (e) {
            if (kDebugMode) {
              print('❌ Erreur parsing JSON: $e');
            }
          }
        }

        // Fallback: retourner une structure vide
        return {
          'error': 'Format de réponse invalide',
          'raw_response': response.body.toString()
        };
      } else {
        if (kDebugMode) {
          print('❌ Failed to check payment status: ${response.statusCode}');
          print('❌ Response body: ${response.body}');
        }

        return {
          'error': 'Erreur serveur',
          'status_code': response.statusCode,
          'message': response.body?.toString() ?? 'Erreur inconnue'
        };
      }
    } catch (e, stackTrace) {
      if (kDebugMode) {
        print('❌ Error in checkPaymentStatus: $e');
        print('📍 Stack trace: $stackTrace');
      }

      return {'error': 'Exception', 'message': e.toString()};
    }
  }

  // ------------------- MÉTHODES EXISTANTES OPTIMISÉES -------------------

  // Initiate a product boost payment transaction - NEW METHOD
  Future<ngoma_payment.PaymentResponse?> initiateProductBoostPayment({
    required String mobileNumber,
    required Package package,
    required int productId,
    String? label,
  }) async {
    try {
      final userId = _storageService.getUserId();
      if (userId == null) {
        if (kDebugMode) {
          print('❌ User ID is null');
        }
        return null;
      }
      final user = _storageService.getCurrentUser();
      if (user == null) {
        if (kDebugMode) {
          print('❌ User is null');
        }
        return null;
      }

      // Obtenir la localisation de l'utilisateur
      final locationName = _storageService.getLocation();

      if (kDebugMode) {
        print('🚀 Initiating product boost payment for product: $productId');
        print('💰 Amount: ${package.price} FCFA');
        print('📱 Mobile: $mobileNumber');
      }

      final externalId = 'BOOST-${DateTime.now().millisecondsSinceEpoch}';
      final description = label ?? 'Boost produit ${package.name}';

      // Utiliser le nouveau endpoint pour le boost de produit
      final response = await initiateProductBoostPaymentHttp(
        payer: mobileNumber,
        amount: package.price,
        externalId: externalId,
        description: description,
        callback: 'https://ngoma.com/api/premium-payment-callback',
        userId: userId,
        packageId: package.packageId,
        productId: productId,
        longitude: null, // TODO: Implémenter récupération coordonnées
        latitude: null, // TODO: Implémenter récupération coordonnées
        city: locationName,
        label: label,
      );

      // Pour le boost, l'API retourne directement {"payment": {...}, "freemo_response": {...}}
      if (response['payment'] != null) {
        if (kDebugMode) {
          print('✅ Product boost payment initiated successfully');
          print('🔍 Product updated: ${response['product_updated']}');
        }

        // Adapter la réponse selon le format de ton API backend
        final adaptedResponse = {
          'payment': response['payment'],
          'freemo_response': response['freemo_response'] ??
              {
                'status': 'SUCCESS',
                'message': 'Boost payment completed successfully',
                'reference': response['payment']?['reference'] ??
                    response['payment']?['id']?.toString() ??
                    'unknown',
              }
        };

        return ngoma_payment.PaymentResponse.fromJson(adaptedResponse);
      } else if (response['success'] == true && response['data'] != null) {
        // Fallback pour le format standard
        if (kDebugMode) {
          print(
              '✅ Product boost payment initiated successfully (standard format)');
        }
        return ngoma_payment.PaymentResponse.fromJson(response['data']);
      } else {
        if (kDebugMode) {
          print(
              '❌ Failed to initiate product boost payment: ${response['message'] ?? 'Réponse API invalide'}');
          print('🔍 Full response: $response');
        }
        return null;
      }
    } catch (e, stackTrace) {
      if (kDebugMode) {
        print('❌ Error in PaymentService.initiateProductBoostPayment: $e');
        print('📍 Stack trace: $stackTrace');
      }
      return null;
    }
  }

  // Initiate a payment transaction - Méthode existante améliorée
  Future<ngoma_payment.PaymentResponse?> initiatePayment({
    required String mobileNumber,
    required Package package,
    String? label,
  }) async {
    try {
      final userId = _storageService.getUserId();
      if (userId == null) {
        if (kDebugMode) {
          print('❌ User ID is null');
        }
        return null;
      }

      final user = _storageService.getCurrentUser();
      if (user == null) {
        if (kDebugMode) {
          print('❌ User data is null');
        }
        return null;
      }

      final externalId = "${user.firstname} ${user.lastname}";
      final packageId = package.packageId;
      final amount = package.price;

      final locationData = await getCurrentDeviceLocation();

      final paymentRequest = ngoma_payment.PaymentRequest(
        payer: mobileNumber,
        amount: amount,
        externalId: externalId,
        description: "Payment for package: ${package.name}",
        callback: "https://ngoma.app/payment/callback",
        userId: userId,
        packageId: packageId,
        longitude: locationData['longitude'],
        latitude: locationData['latitude'],
        city: locationData['city'],
        label: label,
      );

      if (kDebugMode) {
        print('📝 PAYMENT REQUEST DATA:');
        print('payer: ${paymentRequest.payer}');
        print('amount: ${paymentRequest.amount}');
        print('externalId: ${paymentRequest.externalId}');
        print('description: ${paymentRequest.description}');
        print('callback: ${paymentRequest.callback}');
        print('user_id: ${paymentRequest.userId}');
        print('package_id: ${paymentRequest.packageId}');
        print('longitude: ${paymentRequest.longitude}');
        print('latitude: ${paymentRequest.latitude}');
        print('city: ${paymentRequest.city}');
        print('label: ${paymentRequest.label}');
      }

      final response = await _paymentProvider.initiatePayment(paymentRequest);

      if (response.statusCode == 200 && response.body != null) {
        if (kDebugMode) {
          print('✅ Payment initiated successfully');
        }
        return ngoma_payment.PaymentResponse.fromJson(response.body);
      } else {
        if (kDebugMode) {
          print(
              '❌ Failed to initiate payment: ${response.statusCode} - ${response.body}');
        }
        return null;
      }
    } catch (e, stackTrace) {
      if (kDebugMode) {
        print('❌ Error in PaymentService.initiatePayment: $e');
        print('📍 Stack trace: $stackTrace');
      }
      return null;
    }
  }

  Future<Map<String, dynamic>> initiatePaymentHttp({
    required String payer,
    required double amount,
    required String externalId,
    required String description,
    required String callback,
    required int userId,
    required int packageId,
    int? profilePaymentId,
    double? longitude,
    double? latitude,
    String? city,
    String? label,
  }) async {
    try {
      final token = _storageService.getAuthToken();

      if (token == null) {
        throw Exception('Token non trouvé, veuillez vous reconnecter');
      }

      final payload = {
        'payer': payer,
        'amount': amount,
        'externalId': externalId,
        'description': description,
        'callback': callback,
        'user_id': userId,
        'package_id': packageId,
      };

      if (profilePaymentId != null) {
        payload['profile_payment_id'] = profilePaymentId;
      }
      if (longitude != null) payload['longitude'] = longitude;
      if (latitude != null) payload['latitude'] = latitude;
      if (city != null) payload['city'] = city;
      if (label != null) payload['label'] = label;

      final response = await http.post(
        Uri.parse(ApiConstants.paymentComplete),
        headers: {
          'Authorization': token,
          'Content-Type': 'application/json',
        },
        body: json.encode(payload),
      );

      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else if (response.statusCode == 404) {
        throw Exception('Utilisateur ou package non trouvé');
      } else {
        throw Exception(
            'Erreur lors de l\'initiation du paiement: ${response.body}');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error in initiatePaymentHttp: $e');
      }
      rethrow;
    }
  }

  Future<Map<String, dynamic>> initiateProductBoostPaymentHttp({
    required String payer,
    required double amount,
    required String externalId,
    required String description,
    required String callback,
    required int userId,
    required int packageId,
    required int productId,
    int? profilePaymentId,
    double? longitude,
    double? latitude,
    String? city,
    String? label,
  }) async {
    try {
      final token = _storageService.getAuthToken();

      if (token == null) {
        throw Exception('Token non trouvé, veuillez vous reconnecter');
      }

      final payload = {
        'payer': payer,
        'amount': amount,
        'externalId': externalId,
        'description': description,
        'callback': callback,
        'user_id': userId,
        'package_id': packageId,
        'product_id': productId, // Nouveau champ pour le boost de produit
      };

      if (profilePaymentId != null) {
        payload['profile_payment_id'] = profilePaymentId;
      }
      if (longitude != null) payload['longitude'] = longitude;
      if (latitude != null) payload['latitude'] = latitude;
      if (city != null) payload['city'] = city;
      if (label != null) payload['label'] = label;

      if (kDebugMode) {
        print('🚀 [DEBUG] Sending boost payment payload:');
        print(json.encode(payload));
      }

      final response = await http.post(
        Uri.parse(ApiConstants
            .premiumPaymentComplete), // Utiliser le nouveau endpoint
        headers: {
          'Authorization': token,
          'Content-Type': 'application/json',
        },
        body: json.encode(payload),
      );

      if (kDebugMode) {
        print('📡 API Response Status: ${response.statusCode}');
        print('📡 API Response Body: ${response.body}');
      }

      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else if (response.statusCode == 404) {
        throw Exception('Utilisateur, package ou produit non trouvé');
      } else {
        throw Exception(
            'Erreur lors de l\'initiation du paiement boost: ${response.body}');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error in initiateProductBoostPaymentHttp: $e');
      }
      rethrow;
    }
  }

  // Upload CNI images for certification
  Future<ngoma_payment.CNIUploadResponse?> uploadCNI(
      String cniRectoPath, String cniVersoPath) async {
    try {
      final cniRequest = ngoma_payment.CNIUploadRequest(
        cniRecto: cniRectoPath,
        cniVerso: cniVersoPath,
      );

      final response = await _paymentProvider.uploadCNI(cniRequest);

      if ((response.statusCode == 200 || response.statusCode == 201) &&
          response.body != null) {
        if (kDebugMode) {
          print('✅ CNI uploaded successfully');
        }
        return ngoma_payment.CNIUploadResponse.fromJson(response.body);
      } else {
        if (kDebugMode) {
          print(
              '❌ Failed to upload CNI: ${response.statusCode} - ${response.body}');
        }
        return ngoma_payment.CNIUploadResponse(
          success: false,
          message: response.body?['error'] ?? 'Unknown error occurred',
        );
      }
    } catch (e, stackTrace) {
      if (kDebugMode) {
        print('❌ Error in PaymentService.uploadCNI: $e');
        print('📍 Stack trace: $stackTrace');
      }
      return ngoma_payment.CNIUploadResponse(
        success: false,
        message: e.toString(),
      );
    }
  }

  // Get current device location using Geolocator
  Future<Map<String, dynamic>> getCurrentDeviceLocation() async {
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (kDebugMode) {
          print('❌ Location services are disabled');
        }
        return {
          'latitude': 4.0510564,
          'longitude': 9.7678687,
          'city': 'Douala'
        };
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          if (kDebugMode) {
            print('❌ Location permissions are denied');
          }
          return {
            'latitude': 4.0510564,
            'longitude': 9.7678687,
            'city': 'Douala'
          };
        }
      }

      if (permission == LocationPermission.deniedForever) {
        if (kDebugMode) {
          print('❌ Location permissions are permanently denied');
        }
        return {
          'latitude': 4.0510564,
          'longitude': 9.7678687,
          'city': 'Douala'
        };
      }

      Position position = await Geolocator.getCurrentPosition(
          // ignore: deprecated_member_use
          desiredAccuracy: LocationAccuracy.high);

      if (kDebugMode) {
        print(
            '📍 Current position: ${position.latitude}, ${position.longitude}');
      }
      String city = 'Unknown';
      try {
        List<Placemark> placemarks = await placemarkFromCoordinates(
            position.latitude, position.longitude);

        if (placemarks.isNotEmpty) {
          Placemark place = placemarks[0];
          city = place.locality ??
              place.subAdministrativeArea ??
              place.administrativeArea ??
              'Unknown';

          if (kDebugMode) {
            print('🏙️ Detected city: $city');
          }
        }
      } catch (e) {
        if (kDebugMode) {
          print('⚠️ Error getting city name: $e');
          print('⚠️ Using "Unknown" as city name');
        }
      }

      return {
        'latitude': position.latitude,
        'longitude': position.longitude,
        'city': city
      };
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error getting device location: $e');
      }
      return {'latitude': 4.0510564, 'longitude': 9.7678687, 'city': 'Douala'};
    }
  }
}
