import 'package:flutter/foundation.dart';

class RejectedDocumentsResponse {
  final String userId;
  final UserInfo userInfo;
  final List<RejectedDocument> rejectedDocuments;
  final int totalRejected;

  RejectedDocumentsResponse({
    required this.userId,
    required this.userInfo,
    required this.rejectedDocuments,
    required this.totalRejected,
  });

  factory RejectedDocumentsResponse.fromJson(Map<String, dynamic> json) {
    try {
      return RejectedDocumentsResponse(
        userId: json['user_id']?.toString() ?? '',
        userInfo: UserInfo.fromJson(json['user_info'] ?? {}),
        rejectedDocuments: (json['rejected_documents'] as List<dynamic>?)
                ?.map((item) => RejectedDocument.fromJson(item))
                .toList() ??
            [],
        totalRejected: json['total_rejected'] ?? 0,
      );
    } catch (e, stackTrace) {
      if (kDebugMode) {
        print('❌ Erreur parsing RejectedDocumentsResponse: $e');
        print('🔍 JSON reçu: $json');
        print('📍 Stack trace: $stackTrace');
      }
      rethrow;
    }
  }

  Map<String, dynamic> toJson() => {
        'user_id': userId,
        'user_info': userInfo.toJson(),
        'rejected_documents': rejectedDocuments.map((doc) => doc.toJson()).toList(),
        'total_rejected': totalRejected,
      };
}

class UserInfo {
  final String username;
  final String fullName;
  final String email;

  UserInfo({
    required this.username,
    required this.fullName,
    required this.email,
  });

  factory UserInfo.fromJson(Map<String, dynamic> json) {
    return UserInfo(
      username: json['username'] ?? '',
      fullName: json['full_name'] ?? '',
      email: json['email'] ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        'username': username,
        'full_name': fullName,
        'email': email,
      };
}

class RejectedDocument {
  final int documentId;
  final String documentType;
  final String documentTypeCode;
  final String rejectionReason;
  final DateTime rejectionDate;
  final String rejectionTime;
  final DateTime submittedDate;
  final VerifiedBy verifiedBy;
  final DocumentFiles documents;

  RejectedDocument({
    required this.documentId,
    required this.documentType,
    required this.documentTypeCode,
    required this.rejectionReason,
    required this.rejectionDate,
    required this.rejectionTime,
    required this.submittedDate,
    required this.verifiedBy,
    required this.documents,
  });

  factory RejectedDocument.fromJson(Map<String, dynamic> json) {
    try {
      return RejectedDocument(
        documentId: json['document_id'] ?? 0,
        documentType: json['document_type'] ?? '',
        documentTypeCode: json['document_type_code'] ?? '',
        rejectionReason: json['rejection_reason'] ?? '',
        rejectionDate: DateTime.parse(json['rejection_date'] ?? DateTime.now().toIso8601String()),
        rejectionTime: json['rejection_time'] ?? '',
        submittedDate: DateTime.parse(json['submitted_date'] ?? DateTime.now().toIso8601String()),
        verifiedBy: VerifiedBy.fromJson(json['verified_by'] ?? {}),
        documents: DocumentFiles.fromJson(json['documents'] ?? {}),
      );
    } catch (e, stackTrace) {
      if (kDebugMode) {
        print('❌ Erreur parsing RejectedDocument: $e');
        print('🔍 JSON reçu: $json');
        print('📍 Stack trace: $stackTrace');
      }
      rethrow;
    }
  }

  Map<String, dynamic> toJson() => {
        'document_id': documentId,
        'document_type': documentType,
        'document_type_code': documentTypeCode,
        'rejection_reason': rejectionReason,
        'rejection_date': rejectionDate.toIso8601String(),
        'rejection_time': rejectionTime,
        'submitted_date': submittedDate.toIso8601String(),
        'verified_by': verifiedBy.toJson(),
        'documents': documents.toJson(),
      };
}

class VerifiedBy {
  final int id;
  final String username;
  final String fullName;

  VerifiedBy({
    required this.id,
    required this.username,
    required this.fullName,
  });

  factory VerifiedBy.fromJson(Map<String, dynamic> json) {
    return VerifiedBy(
      id: json['id'] ?? 0,
      username: json['username'] ?? '',
      fullName: json['full_name'] ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'username': username,
        'full_name': fullName,
      };
}

class DocumentFiles {
  final String? recto;
  final String? verso;

  DocumentFiles({
    this.recto,
    this.verso,
  });

  factory DocumentFiles.fromJson(Map<String, dynamic> json) {
    return DocumentFiles(
      recto: json['recto'],
      verso: json['verso'],
    );
  }

  Map<String, dynamic> toJson() => {
        'recto': recto,
        'verso': verso,
      };
}