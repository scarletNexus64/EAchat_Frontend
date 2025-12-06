import 'dart:convert';

class StringUtils {
  static String normalizeForSearch(String input) {
    if (input.isEmpty) return '';

    // First decode any special characters
    final decoded = decodeString(input);

    // Then convert to lowercase
    return decoded.toLowerCase();
  }

  static bool containsNormalized(String haystack, String needle) {
    if (needle.isEmpty) return true;
    if (haystack.isEmpty) return false;

    final normalizedHaystack = normalizeForSearch(haystack);
    final normalizedNeedle = normalizeForSearch(needle);

    return normalizedHaystack.contains(normalizedNeedle);
  }

  static String decodeString(dynamic input) {
    if (input == null) {
      return '';
    }
    
    // Gérer le cas où input n'est pas une String
    if (input is! String) {
      print('🔍 StringUtils.decodeString: Non-string input: $input (type: ${input.runtimeType})');
      return input.toString();
    }
    
    if (input.isEmpty) {
      return '';
    }

    // Table de conversion pour les caractères spéciaux courants
    final Map<String, String> replacements = {
      'Ã©': 'é', 'Ã¨': 'è', 'Ã': 'à', 'Ã¢': 'â', 'Ã®': 'î',
      'Ã»': 'û', 'Ã´': 'ô', 'Ã¶': 'ö', 'Ã«': 'ë', 'Ã¯': 'ï',
      'Ã¼': 'ü', 'Ã§': 'ç', /* 'â': '-', */ 'Ã‰': 'É', 'Ãˆ': 'È',
      'Ã€': 'À', 'Ã‚': 'Â', 'ÃŽ': 'Î', 'Ã›': 'Û', 'Ã"': 'Ô',
      'Ã–': 'Ö', 'Ã‹': 'Ë', /* 'Ã¯': 'Ï', */ 'Ãœ': 'Ü', 'Ã‡': 'Ç',
      // Ajout de nouveaux caractères problématiques
      'Ã£': 'ã', 'Ã¡': 'á', 'Ã±': 'ñ', 'Ã³': 'ó', 'Ãº': 'ú',
      'Ã¤': 'ä', 'Ã¥': 'å', 'Ã¦': 'æ', 'Ã¸': 'ø', 'Ã½': 'ý',
    };

    try {
      // Étape 1: Utiliser la table de correspondance (méthode existante)
      String output = input;
      replacements.forEach((key, value) {
        output = output.replaceAll(key, value);
      });

      // Si la chaîne a été modifiée par les remplacements, la retourner
      if (output != input) {
        return output;
      }

      // Étape 2: Essayer de décoder des séquences d'échappement JSON si présentes
      if (input.contains('\\u')) {
        try {
          final result =
              input.replaceAllMapped(RegExp(r'\\u([0-9a-fA-F]{4})'), (match) {
            return String.fromCharCode(int.parse(match.group(1)!, radix: 16));
          });
          if (result != input) {
            return result;
          }
        } catch (_) {
          // Ignorer si ce n'est pas une séquence d'échappement valide
        }
      }

      // Étape 3: Pour les API qui renvoient du JSON, essayer d'extraire et décoder le message
      if (input.contains('error') &&
          (input.contains('{') || input.contains('}'))) {
        try {
          final jsonData = json.decode(input);
          if (jsonData is Map && jsonData.containsKey('error')) {
            String errorMsg = jsonData['error'];
            // Appliquer à nouveau la table de correspondance sur le message d'erreur
            replacements.forEach((key, value) {
              errorMsg = errorMsg.replaceAll(key, value);
            });
            return errorMsg;
          }
        } catch (_) {
          // Ignorer si ce n'est pas un JSON valide
        }
      }

      // Par défaut, retourner la chaîne après les tentatives de décodage
      return output;
    } catch (e) {
      // En cas d'erreur, retourner la chaîne d'origine
      return input;
    }
  }
}
