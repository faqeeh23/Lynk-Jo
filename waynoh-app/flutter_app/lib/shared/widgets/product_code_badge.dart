// lib/shared/widgets/product_code_badge.dart
// Reusable Product Code Badge Widget with Copy Functionality

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class ProductCodeBadge extends StatelessWidget {
  final String productCode;
  final bool showCopyIcon;
  final double fontSize;

  const ProductCodeBadge({
    super.key,
    required this.productCode,
    this.showCopyIcon = false,
    this.fontSize = 13,
  });

  void _copyToClipboard(BuildContext context) {
    Clipboard.setData(ClipboardData(text: productCode));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('تم نسخ الكود: $productCode'),
        duration: const Duration(seconds: 2),
        backgroundColor: const Color(0xFF4338CA),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => _copyToClipboard(context),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFFEEF2FF), Color(0xFFE0E7FF)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFFC7D2FE), width: 1),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '📦',
              style: TextStyle(fontSize: fontSize),
            ),
            const SizedBox(width: 6),
            Text(
              productCode,
              style: TextStyle(
                fontFamily: 'monospace',
                fontWeight: FontWeight.w700,
                fontSize: fontSize,
                color: const Color(0xFF4338CA),
                letterSpacing: 1,
              ),
            ),
            if (showCopyIcon) ...[
              const SizedBox(width: 6),
              const Icon(
                Icons.content_copy,
                size: 14,
                color: Color(0xFF4338CA),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
