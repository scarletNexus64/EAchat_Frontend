// lib/app/data/services/cni_verification_service.dart

import 'dart:ui';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:eachat/app/data/provider/paymentProvider.dart';
import 'package:eachat/app/data/storage/temp_storage_service.dart';

class CNIVerificationService extends GetxService {
  final PaymentProvider _provider = Get.find<PaymentProvider>();
  final TempStorageService _storageService = Get.find<TempStorageService>();

  // Upload des documents selon le type
  Future<Map<String, dynamic>> uploadDocuments({
    required String documentType,
    required String rectoPath,
    String? versoPath,
  }) async {
    try {
      if (kDebugMode) {
        print('📤 Uploading documents...');
        print('Type: $documentType');
        print('Recto: $rectoPath');
        print('Verso: ${versoPath ?? "Not required"}');
      }

      // Créer la requête d'upload adaptée
      final request = DocumentUploadRequest(
        documentType: documentType,
        rectoPath: rectoPath,
        versoPath: versoPath,
      );

      // Appeler l'API
      final response = await _provider.uploadDocuments(request);

      if (response.statusCode == 200 || response.statusCode == 201) {
        if (kDebugMode) {
          print('✅ Documents uploaded successfully');
        }

        return {
          'success': true,
          'message': response.body['message'] ?? 'Documents soumis avec succès',
          'verificationId': response.body['verification_id'],
        };
      } else {
        if (kDebugMode) {
          print('❌ Upload failed: ${response.statusCode}');
          print('Response: ${response.body}');
        }

        return {
          'success': false,
          'message': response.body['error'] ?? 'Erreur lors de la soumission',
        };
      }
    } catch (e, stackTrace) {
      if (kDebugMode) {
        print('❌ Error uploading documents: $e');
        print('Stack trace: $stackTrace');
      }

      return {
        'success': false,
        'message': 'Une erreur est survenue: ${e.toString()}',
      };
    }
  }

  // Récupérer l'historique des vérifications
  Future<List<DocumentVerification>> getVerificationHistory() async {
    try {
      final response = await _provider.getVerificationHistory();

      if (response.statusCode == 200) {
        final List<dynamic> data = response.body['results'] ?? [];
        return data.map((json) => DocumentVerification.fromJson(json)).toList();
      }

      return [];
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error fetching verification history: $e');
      }
      return [];
    }
  }

  // Récupérer le statut d'une vérification
  Future<DocumentVerification?> getVerificationStatus(
      int verificationId) async {
    try {
      final response = await _provider.getVerificationStatus(verificationId);

      if (response.statusCode == 200) {
        return DocumentVerification.fromJson(response.body);
      }

      return null;
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error fetching verification status: $e');
      }
      return null;
    }
  }
}

// Modèle pour la requête d'upload
class DocumentUploadRequest {
  final String documentType;
  final String rectoPath;
  final String? versoPath;

  DocumentUploadRequest({
    required this.documentType,
    required this.rectoPath,
    this.versoPath,
  });
}

// Modèle pour la vérification de document
class DocumentVerification {
  final int id;
  final String documentType;
  final String status;
  final String? rejectionReason;
  final String? customRejectionReason;
  final DateTime submittedAt;
  final DateTime? verificationDate;
  final Map<String, dynamic>? user;

  DocumentVerification({
    required this.id,
    required this.documentType,
    required this.status,
    this.rejectionReason,
    this.customRejectionReason,
    required this.submittedAt,
    this.verificationDate,
    this.user,
  });

  factory DocumentVerification.fromJson(Map<String, dynamic> json) {
    return DocumentVerification(
      id: json['id'],
      documentType: json['document_type'] ?? 'cni',
      status: json['status'],
      rejectionReason: json['rejection_reason'],
      customRejectionReason: json['rejection_other_reason'],
      submittedAt: DateTime.parse(json['submitted_at']),
      verificationDate: json['verification_date'] != null
          ? DateTime.parse(json['verification_date'])
          : null,
      user: json['user'],
    );
  }

  String get documentTypeDisplay {
    switch (documentType) {
      case 'cni':
        return 'Carte Nationale d\'Identité';
      case 'passport':
        return 'Passeport';
      case 'receipt':
        return 'Récépissé';
      default:
        return 'Document';
    }
  }

  String get statusDisplay {
    switch (status) {
      case 'pending':
        return 'En attente';
      case 'accepted':
        return 'Accepté';
      case 'rejected':
        return 'Refusé';
      default:
        return 'Inconnu';
    }
  }

  Color get statusColor {
    switch (status) {
      case 'pending':
        return Get.theme.colorScheme.tertiary;
      case 'accepted':
        return Get.theme.colorScheme.primary;
      case 'rejected':
        return Get.theme.colorScheme.error;
      default:
        return Get.theme.colorScheme.onSurface;
    }
  }
}
