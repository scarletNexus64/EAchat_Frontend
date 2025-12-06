import 'dart:async';
import 'dart:io';

class NgomaException implements Exception {
  final String message;
  final String? code;
  final dynamic details;
  final String? technicalMessage;

  NgomaException({
    required this.message,
    this.code,
    this.details,
    this.technicalMessage,
  });

  @override
  String toString() => message;
}

class ErrorCodes {
  static const String networkError = 'NETWORK_ERROR';
  static const String timeout = 'TIMEOUT';
  static const String unauthorized = 'UNAUTHORIZED';
  static const String notFound = 'NOT_FOUND';
  static const String serverError = 'SERVER_ERROR';
  static const String validationError = 'VALIDATION_ERROR';
  static const String unknownError = 'UNKNOWN_ERROR';
  static const String canceledByUser = 'CANCELED_BY_USER';
  static const String insufficientFunds = 'INSUFFICIENT_FUNDS';
  static const String invalidCredentials = 'INVALID_CREDENTIALS';
  static const String accountLocked = 'ACCOUNT_LOCKED';
  static const String sessionExpired = 'SESSION_EXPIRED';
}

class ErrorHandler {
  static String getErrorMessage(dynamic error) {
    if (error is NgomaException) {
      return error.message;
    } else if (error is SocketException) {
      return "Problème de connexion. Vérifiez votre connexion internet et réessayez.";
    } else if (error is TimeoutException) {
      return "La connexion a pris trop de temps. Vérifiez votre connexion et réessayez.";
    } else if (error is FormatException) {
      return "Les données reçues sont invalides. Veuillez réessayer.";
    } else if (error.toString().contains('401') || error.toString().contains('Unauthorized')) {
      return "Session expirée. Veuillez vous reconnecter.";
    } else if (error.toString().contains('403') || error.toString().contains('Forbidden')) {
      return "Vous n'avez pas l'autorisation d'effectuer cette action.";
    } else if (error.toString().contains('404') || error.toString().contains('Not Found')) {
      return "L'élément recherché n'existe pas ou a été supprimé.";
    } else if (error.toString().contains('500') || error.toString().contains('Internal Server Error')) {
      return "Une erreur serveur s'est produite. Veuillez réessayer plus tard.";
    } else if (error.toString().contains('Network is unreachable')) {
      return "Aucune connexion internet. Activez votre WiFi ou vos données mobiles.";
    }
    
    final errorString = error.toString();
    if (_isFrenchMessage(errorString)) {
      return errorString;
    }
    
    return "Une erreur inattendue s'est produite. Veuillez réessayer.";
  }

  static bool _isFrenchMessage(String message) {
    final frenchKeywords = [
      'veuillez', 'erreur', 'connexion', 'mot de passe', 
      'utilisateur', 'échec', 'réessayer', 'invalide',
      'incorrect', 'existe déjà', 'non trouvé'
    ];
    
    final lowerMessage = message.toLowerCase();
    return frenchKeywords.any((keyword) => lowerMessage.contains(keyword));
  }

  static NgomaException fromApiResponse(int? statusCode, dynamic body) {
    String message = "Une erreur s'est produite";
    String? code;
    
    final safeStatusCode = statusCode ?? 500;
    
    if (body is Map<String, dynamic>) {
      message = body['message'] ?? 
                body['detail'] ?? 
                body['error'] ?? 
                _extractValidationErrors(body) ??
                message;
      
      code = body['code'] ?? _getCodeFromStatus(safeStatusCode);
    } else if (body is String) {
      message = body;
      code = _getCodeFromStatus(safeStatusCode);
    }
    
    message = _translateCommonErrors(message);
    
    return NgomaException(
      message: message,
      code: code,
      details: body,
      technicalMessage: body.toString(),
    );
  }

  static String? _extractValidationErrors(Map<String, dynamic> body) {
    final List<String> errors = [];
    
    final errorFields = ['username', 'password', 'email', 'mobile_number', 'otp'];
    
    for (final field in errorFields) {
      if (body.containsKey(field)) {
        final fieldError = body[field];
        if (fieldError is List && fieldError.isNotEmpty) {
          errors.add(_translateFieldError(field, fieldError.first.toString()));
        } else if (fieldError is String) {
          errors.add(_translateFieldError(field, fieldError));
        }
      }
    }
    
    return errors.isNotEmpty ? errors.join('\n') : null;
  }

  static String _translateFieldError(String field, String error) {
    final translations = {
      'username': {
        'already exists': 'Ce nom d\'utilisateur existe déjà',
        'required': 'Le nom d\'utilisateur est requis',
        'invalid': 'Nom d\'utilisateur invalide',
      },
      'password': {
        'too short': 'Le mot de passe est trop court',
        'required': 'Le mot de passe est requis',
        'invalid': 'Mot de passe invalide',
        'incorrect': 'Mot de passe incorrect',
      },
      'email': {
        'invalid': 'Adresse email invalide',
        'required': 'L\'adresse email est requise',
        'already exists': 'Cette adresse email est déjà utilisée',
      },
      'mobile_number': {
        'invalid': 'Numéro de téléphone invalide',
        'required': 'Le numéro de téléphone est requis',
        'already exists': 'Ce numéro de téléphone est déjà utilisé',
      },
      'otp': {
        'invalid': 'Code OTP invalide',
        'expired': 'Le code OTP a expiré',
        'required': 'Le code OTP est requis',
      }
    };
    
    final fieldTranslations = translations[field] ?? {};
    for (final key in fieldTranslations.keys) {
      if (error.toLowerCase().contains(key)) {
        return fieldTranslations[key]!;
      }
    }
    
    return error;
  }

  static String _translateCommonErrors(String error) {
    final translations = {
      'network error': 'Erreur de connexion réseau',
      'timeout': 'Délai de connexion dépassé',
      'invalid credentials': 'Identifiants invalides',
      'user not found': 'Utilisateur non trouvé',
      'invalid otp': 'Code OTP invalide',
      'otp expired': 'Le code OTP a expiré',
      'account locked': 'Compte bloqué',
      'insufficient funds': 'Solde insuffisant',
      'payment failed': 'Échec du paiement',
      'already exists': 'Existe déjà',
      'not found': 'Non trouvé',
      'unauthorized': 'Non autorisé',
      'forbidden': 'Accès interdit',
      'bad request': 'Requête invalide',
      'server error': 'Erreur serveur',
      'service unavailable': 'Service indisponible',
      'invalid token': 'Token invalide',
      'token expired': 'Token expiré',
      'no internet connection': 'Aucune connexion internet',
      'connection failed': 'Échec de connexion',
      'request cancelled': 'Requête annulée',
    };
    
    final lowerError = error.toLowerCase();
    for (final key in translations.keys) {
      if (lowerError.contains(key)) {
        return translations[key]!;
      }
    }
    
    return error;
  }

  static String _getCodeFromStatus(int statusCode) {
    switch (statusCode) {
      case 400:
        return ErrorCodes.validationError;
      case 401:
        return ErrorCodes.unauthorized;
      case 403:
        return ErrorCodes.unauthorized;
      case 404:
        return ErrorCodes.notFound;
      case 408:
        return ErrorCodes.timeout;
      case 500:
      case 502:
      case 503:
        return ErrorCodes.serverError;
      default:
        return ErrorCodes.unknownError;
    }
  }

  static String getSuggestedAction(String errorCode) {
    switch (errorCode) {
      case ErrorCodes.networkError:
        return "Vérifiez votre connexion internet et réessayez.";
      case ErrorCodes.timeout:
        return "Vérifiez votre connexion et réessayez.";
      case ErrorCodes.unauthorized:
        return "Veuillez vous reconnecter.";
      case ErrorCodes.sessionExpired:
        return "Votre session a expiré. Veuillez vous reconnecter.";
      case ErrorCodes.serverError:
        return "Veuillez réessayer dans quelques instants.";
      case ErrorCodes.insufficientFunds:
        return "Veuillez recharger votre compte.";
      case ErrorCodes.invalidCredentials:
        return "Vérifiez vos identifiants et réessayez.";
      default:
        return "Veuillez réessayer.";
    }
  }
}