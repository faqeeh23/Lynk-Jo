// lib/shared/widgets/error_dialog.dart
// User-friendly error dialogs with retry support

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/exceptions/api_exception.dart';
import '../../core/design/colors.dart';

class ErrorDialog extends StatelessWidget {
  final String title;
  final String message;
  final VoidCallback? onRetry;
  final bool showRetry;

  const ErrorDialog({
    super.key,
    required this.title,
    required this.message,
    this.onRetry,
    this.showRetry = false,
  });

  factory ErrorDialog.fromException(
    ApiException error, {
    VoidCallback? onRetry,
  }) {
    return ErrorDialog(
      title: 'حدث خطأ',
      message: error.arabicMessage,
      onRetry: onRetry,
      showRetry: _isRetryable(error),
    );
  }

  static bool _isRetryable(ApiException error) {
    // Retryable errors: timeout, connection, 5xx
    if (error.statusCode == null) return true; // Timeout/connection
    if (error.statusCode! >= 500) return true; // Server error
    return false;
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Row(
        children: [
          const Icon(Icons.error_outline, color: AppColors.error500, size: 28),
          const SizedBox(width: 12),
          Text(
            title,
            style: GoogleFonts.cairo(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppColors.neutral900,
            ),
          ),
        ],
      ),
      content: Text(
        message,
        style: GoogleFonts.cairo(
          fontSize: 15,
          color: AppColors.neutral700,
          height: 1.6,
        ),
        textAlign: TextAlign.right,
      ),
      actionsAlignment: MainAxisAlignment.end,
      actions: [
        if (showRetry && onRetry != null)
          TextButton.icon(
            onPressed: () {
              Navigator.of(context).pop();
              onRetry!();
            },
            icon: const Icon(Icons.refresh),
            label: Text(
              'إعادة المحاولة',
              style: GoogleFonts.cairo(fontWeight: FontWeight.w600),
            ),
            style: TextButton.styleFrom(
              foregroundColor: AppColors.primary500,
            ),
          ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          style: TextButton.styleFrom(
            foregroundColor: AppColors.neutral700,
          ),
          child: Text(
            'حسناً',
            style: GoogleFonts.cairo(fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }
}

/// Show error dialog from ApiException
void showErrorDialog(
  BuildContext context,
  ApiException error, {
  VoidCallback? onRetry,
}) {
  showDialog(
    context: context,
    builder: (_) => ErrorDialog.fromException(error, onRetry: onRetry),
  );
}

/// Show simple error message
void showSimpleError(BuildContext context, String message) {
  showDialog(
    context: context,
    builder: (_) => ErrorDialog(
      title: 'تنبيه',
      message: message,
    ),
  );
}
