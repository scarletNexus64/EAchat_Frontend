// lib/app/utils/format_utils.dart
import 'package:intl/intl.dart';

class FormatUtils {
  // Format currency
  static String formatPrice(double price) {
    final numberFormat = NumberFormat.decimalPattern();
    return numberFormat.format(price);
  }

  // Format date to readable format
  static String formatDate(DateTime date) {
    return DateFormat('dd/MM/yyyy').format(date);
  }

  // Format relative time (like "2 days ago")
  static String formatRelativeTime(DateTime dateTime) {
    final difference = DateTime.now().difference(dateTime);

    if (difference.inDays > 365) {
      final years = (difference.inDays / 365).floor();
      return '$years an${years > 1 ? 's' : ''}';
    } else if (difference.inDays > 30) {
      final months = (difference.inDays / 30).floor();
      return '$months mois';
    } else if (difference.inDays > 0) {
      return '${difference.inDays} jour${difference.inDays > 1 ? 's' : ''}';
    } else if (difference.inHours > 0) {
      return '${difference.inHours}h';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes}min';
    } else {
      return 'à l\'instant';
    }
  }

  // Format storage size (bytes to KB, MB, GB)
  static String formatStorageSize(double bytes) {
    if (bytes < 1024) {
      return '${bytes.toStringAsFixed(0)} B';
    } else if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(1)} KB';
    } else if (bytes < 1024 * 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    } else {
      return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(1)} GB';
    }
  }

  // Format phone number
  static String formatPhoneNumber(String phoneNumber) {
    if (phoneNumber.isEmpty) return '';

    // Keep only digits
    final digits = phoneNumber.replaceAll(RegExp(r'[^\d+]'), '');

    if (digits.startsWith('+237') && digits.length == 13) {
      // Format: +237 6xx xxx xxx
      return '${digits.substring(0, 4)} ${digits.substring(4, 7)} ${digits.substring(7, 10)} ${digits.substring(10)}';
    } else if (digits.startsWith('237') && digits.length == 12) {
      // Format: 237 6xx xxx xxx
      return '+${digits.substring(0, 3)} ${digits.substring(3, 6)} ${digits.substring(6, 9)} ${digits.substring(9)}';
    } else if (digits.length == 9 && digits.startsWith('6')) {
      // Format: 6xx xxx xxx
      return '+237 ${digits.substring(0, 3)} ${digits.substring(3, 6)} ${digits.substring(6)}';
    }

    // Return as is if doesn't match expected patterns
    return phoneNumber;
  }
}
