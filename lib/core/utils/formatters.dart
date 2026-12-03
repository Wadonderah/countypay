import 'package:intl/intl.dart';
import 'constants.dart';

/// Utility class for formatting data
class Formatters {
  Formatters._();

  /// Format currency amount
  static String formatCurrency(double amount, {bool includeSymbol = true}) {
    final formatter = NumberFormat.currency(
      symbol: includeSymbol ? AppConstants.currencySymbol : '',
      decimalDigits: AppConstants.currencyDecimals,
    );
    return formatter.format(amount);
  }

  /// Format currency with compact notation (e.g., 1.2K, 3.4M)
  static String formatCurrencyCompact(double amount) {
    final formatter = NumberFormat.compactCurrency(
      symbol: AppConstants.currencySymbol,
      decimalDigits: 1,
    );
    return formatter.format(amount);
  }

  /// Format date
  static String formatDate(DateTime date, {String? pattern}) {
    final formatter = DateFormat(pattern ?? AppConstants.dateFormat);
    return formatter.format(date);
  }

  /// Format time
  static String formatTime(DateTime time, {String? pattern}) {
    final formatter = DateFormat(pattern ?? AppConstants.timeFormat);
    return formatter.format(time);
  }

  /// Format date and time
  static String formatDateTime(DateTime dateTime, {String? pattern}) {
    final formatter = DateFormat(pattern ?? AppConstants.dateTimeFormat);
    return formatter.format(dateTime);
  }

  /// Format date for API
  static String formatDateForApi(DateTime date) {
    final formatter = DateFormat(AppConstants.apiDateFormat);
    return formatter.format(date);
  }

  /// Format date time for API
  static String formatDateTimeForApi(DateTime dateTime) {
    return dateTime.toIso8601String();
  }

  /// Format relative time (e.g., "2 hours ago", "yesterday")
  static String formatRelativeTime(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);

    if (difference.inSeconds < 60) {
      return 'Just now';
    } else if (difference.inMinutes < 60) {
      final minutes = difference.inMinutes;
      return '$minutes ${minutes == 1 ? 'minute' : 'minutes'} ago';
    } else if (difference.inHours < 24) {
      final hours = difference.inHours;
      return '$hours ${hours == 1 ? 'hour' : 'hours'} ago';
    } else if (difference.inDays < 7) {
      final days = difference.inDays;
      return '$days ${days == 1 ? 'day' : 'days'} ago';
    } else if (difference.inDays < 30) {
      final weeks = (difference.inDays / 7).floor();
      return '$weeks ${weeks == 1 ? 'week' : 'weeks'} ago';
    } else if (difference.inDays < 365) {
      final months = (difference.inDays / 30).floor();
      return '$months ${months == 1 ? 'month' : 'months'} ago';
    } else {
      final years = (difference.inDays / 365).floor();
      return '$years ${years == 1 ? 'year' : 'years'} ago';
    }
  }

  /// Format phone number
  static String formatPhoneNumber(String phone) {
    // Remove all non-digit characters
    final digits = phone.replaceAll(RegExp(r'\D'), '');

    // Format as +254 XXX XXX XXX for Kenyan numbers
    if (digits.startsWith('254') && digits.length == 12) {
      return '+${digits.substring(0, 3)} ${digits.substring(3, 6)} ${digits.substring(6, 9)} ${digits.substring(9)}';
    } else if (digits.startsWith('0') && digits.length == 10) {
      return '+254 ${digits.substring(1, 4)} ${digits.substring(4, 7)} ${digits.substring(7)}';
    }

    return phone;
  }

  /// Format transaction reference
  static String formatTransactionRef(String ref) {
    // Format as XXXX-XXXX-XXXX
    if (ref.length >= 12) {
      return '${ref.substring(0, 4)}-${ref.substring(4, 8)}-${ref.substring(8, 12)}';
    }
    return ref;
  }

  /// Format file size
  static String formatFileSize(int bytes) {
    if (bytes < 1024) {
      return '$bytes B';
    } else if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(2)} KB';
    } else if (bytes < 1024 * 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(2)} MB';
    } else {
      return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB';
    }
  }

  /// Format percentage
  static String formatPercentage(double value, {int decimals = 1}) {
    return '${value.toStringAsFixed(decimals)}%';
  }

  /// Format number with thousand separators
  static String formatNumber(num value, {int decimals = 0}) {
    final formatter = NumberFormat(
      '#,##0${decimals > 0 ? '.${'0' * decimals}' : ''}',
    );
    return formatter.format(value);
  }

  /// Capitalize first letter
  static String capitalize(String text) {
    if (text.isEmpty) return text;
    return text[0].toUpperCase() + text.substring(1).toLowerCase();
  }

  /// Capitalize each word
  static String capitalizeWords(String text) {
    if (text.isEmpty) return text;
    return text.split(' ').map((word) => capitalize(word)).join(' ');
  }

  /// Format duration
  static String formatDuration(Duration duration) {
    final hours = duration.inHours;
    final minutes = duration.inMinutes.remainder(60);
    final seconds = duration.inSeconds.remainder(60);

    if (hours > 0) {
      return '${hours}h ${minutes}m';
    } else if (minutes > 0) {
      return '${minutes}m ${seconds}s';
    } else {
      return '${seconds}s';
    }
  }

  /// Truncate text with ellipsis
  static String truncate(
    String text,
    int maxLength, {
    String ellipsis = '...',
  }) {
    if (text.length <= maxLength) return text;
    return '${text.substring(0, maxLength - ellipsis.length)}$ellipsis';
  }

  /// Parse date from string
  static DateTime? parseDate(String dateString, {String? pattern}) {
    try {
      if (pattern != null) {
        final formatter = DateFormat(pattern);
        return formatter.parse(dateString);
      }
      return DateTime.parse(dateString);
    } catch (e) {
      return null;
    }
  }

  /// Parse currency from string
  static double? parseCurrency(String currencyString) {
    try {
      // Remove currency symbol and commas
      final cleaned = currencyString
          .replaceAll(AppConstants.currencySymbol, '')
          .replaceAll(',', '')
          .trim();
      return double.parse(cleaned);
    } catch (e) {
      return null;
    }
  }
}

// Made with Bob
