// lib/core/utils/currency_formatter.dart
// Utility for displaying prices in Jordanian Dinar (JOD)

class CurrencyFormatter {
  CurrencyFormatter._();

  /// Format price in JOD (Jordanian Dinar)
  /// Examples:
  /// - 10.5 → "10.50 د.أ"
  /// - 100 → "100.00 د.أ"
  /// - 1250.75 → "1,250.75 د.أ"
  static String formatJOD(double amount, {bool showSymbol = true}) {
    // Format with 2 decimal places
    final formattedAmount = amount.toStringAsFixed(2);

    // Add thousand separators
    final parts = formattedAmount.split('.');
    final integerPart = parts[0];
    final decimalPart = parts.length > 1 ? parts[1] : '00';

    // Add commas for thousands
    String formatted = '';
    int count = 0;
    for (int i = integerPart.length - 1; i >= 0; i--) {
      if (count > 0 && count % 3 == 0) {
        formatted = ',$formatted';
      }
      formatted = integerPart[i] + formatted;
      count++;
    }

    final result = '$formatted.$decimalPart';

    return showSymbol ? '$result د.أ' : result;
  }

  /// Format price range in JOD
  /// Example: (10, 50) → "10.00 - 50.00 د.أ"
  static String formatJODRange(double min, double max) {
    final minFormatted = formatJOD(min, showSymbol: false);
    final maxFormatted = formatJOD(max, showSymbol: false);
    return '$minFormatted - $maxFormatted د.أ';
  }

  /// Get currency symbol only
  static String get jodSymbol => 'د.أ';

  /// Get currency name
  static String get currencyName => 'دينار أردني';

  /// Get currency code
  static String get currencyCode => 'JOD';
}
