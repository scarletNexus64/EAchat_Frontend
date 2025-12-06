class PaymentRequest {
  final String payer;
  final double amount;
  final String externalId;
  final String description;
  final String callback;
  final int userId;
  final int packageId;
  final double longitude;
  final double latitude;
  final String city;
  final String? label;

  PaymentRequest({
    required this.payer,
    required this.amount,
    required this.externalId,
    this.description = "Payment for Ngoma package",
    this.callback = "error occurred, please try later",
    required this.userId,
    required this.packageId,
    required this.longitude,
    required this.latitude,
    required this.city,
    this.label,
  });

  Map<String, dynamic> toJson() {
    final json = {
      'payer': payer,
      'amount': amount,
      'externalId': externalId,
      'description': description,
      'callback': callback,
      'user_id': userId,
      'package_id': packageId,
      'longitude': longitude,
      'latitude': latitude,
      'city': city,
    };
    
    if (label != null) {
      json['label'] = label!;
    }
    
    return json;
  }
}

class PaymentResponse {
  final Map<String, dynamic> payment;
  final Map<String, dynamic> freemoResponse;

  PaymentResponse({
    required this.payment,
    required this.freemoResponse,
  });

  factory PaymentResponse.fromJson(Map<String, dynamic> json) {
    return PaymentResponse(
      payment: json['payment'],
      freemoResponse: json['freemo_response'],
    );
  }

  String get status => freemoResponse['status'] ?? 'UNKNOWN';
  String get message => freemoResponse['message'] ?? '';
  String get reference => freemoResponse['reference'] ?? '';
}

class CNIUploadRequest {
  final String cniRecto;
  final String cniVerso;

  CNIUploadRequest({
    required this.cniRecto,
    required this.cniVerso,
  });

  Map<String, dynamic> toJson() {
    return {
      'cni_recto': cniRecto,
      'cni_verso': cniVerso,
    };
  }
}

class CNIUploadResponse {
  final bool success;
  final String message;
  final String status;

  CNIUploadResponse({
    required this.success,
    required this.message,
    this.status = 'pending',
  });

  factory CNIUploadResponse.fromJson(Map<String, dynamic> json) {
    final messageIndiqueSucess = json['message'] != null &&
        (json['message'].toString().contains('succès') ||
            json['message'].toString().contains('téléchargées avec succès'));

    return CNIUploadResponse(
      success: json['success'] ?? messageIndiqueSucess,
      message: json['message'] ?? 'Unknown response',
      status: json['status'] ?? 'pending',
    );
  }
}
