
class OtpResponse {
  final String identifier;
  final String? otp;
  final bool smsSent;
  final String? message;

  OtpResponse({
    required this.identifier,
    this.otp,
    this.smsSent = false,
    this.message,
  });

  factory OtpResponse.fromJson(Map<String, dynamic> json) => OtpResponse(
        identifier: json['identifier'],
        otp: json['otp'],
        smsSent: json['sms_sent'] ?? false,
        message: json['message'],
      );

  Map<String, dynamic> toJson() => {
        'identifier': identifier,
        if (otp != null) 'otp': otp,
        'sms_sent': smsSent,
        if (message != null) 'message': message,
      };
}

class OtpVerificationRequest {
  final String identifier;
  final String otp;

  OtpVerificationRequest({
    required this.identifier,
    required this.otp,
  });

  Map<String, dynamic> toJson() => {
        'identifier': identifier,
        'otp': otp,
      };
}