// lib/core/theme/app_colors.dart
// Comprehensive Color System for Waynoh Premium Studio-Style Design

import 'package:flutter/material.dart';

/// نظام الألوان الشامل لتطبيق Waynoh
/// يتبع معايير Premium Studio-Style مع دعم RTL
class AppColors {
  // منع إنشاء نسخ من الكلاس
  AppColors._();

  // ═══════════════════════════════════════════════════════════════════════
  // PRIMARY COLORS - Navy Blue Theme
  // ═══════════════════════════════════════════════════════════════════════

  /// Primary Brand Color - Navy Blue
  static const Color primaryColor = Color(0xFF202644);
  static const Color primaryLight = Color(0xFF3a4570);
  static const Color primaryDark = Color(0xFF151a2e);

  /// تدرجات Navy Blue للاستخدامات المختلفة
  static const Color primary50 = Color(0xFFe8eaf2);
  static const Color primary100 = Color(0xFFc5cade);
  static const Color primary200 = Color(0xFF9da5c8);
  static const Color primary300 = Color(0xFF7a84b0);
  static const Color primary400 = Color(0xFF5a6490);
  static const Color primary500 = primaryColor; // 0xFF202644
  static const Color primary600 = Color(0xFF2d3558);
  static const Color primary700 = Color(0xFF1a2038);
  static const Color primary800 = Color(0xFF151a2e);
  static const Color primary900 = Color(0xFF0f1220);

  // ═══════════════════════════════════════════════════════════════════════
  // ACCENT COLORS - Light Blue Theme
  // ═══════════════════════════════════════════════════════════════════════

  /// Accent Color - Light Blue
  static const Color accentColor = Color(0xFF93d5e3);
  static const Color accentLight = Color(0xFFb8e5ef);
  static const Color accentDark = Color(0xFF6bb8ca);

  /// الذهبي - للتقييمات والمزايا الخاصة
  static const Color goldAccent = Color(0xFFFFC107);
  static const Color goldLight = Color(0xFFFFD54F);
  static const Color goldDark = Color(0xFFFFA000);

  /// الأخضر - للنجاح والتأكيد
  static const Color successColor = Color(0xFF10B981);
  static const Color successLight = Color(0xFF34D399);
  static const Color successDark = Color(0xFF059669);

  /// البرتقالي - للتحذيرات
  static const Color warningColor = Color(0xFFF59E0B);
  static const Color warningLight = Color(0xFFFBBF24);
  static const Color warningDark = Color(0xFFD97706);

  /// الأحمر - للأخطاء
  static const Color errorColor = Color(0xFFEF4444);
  static const Color errorLight = Color(0xFFF87171);
  static const Color errorDark = Color(0xFFDC2626);

  /// الأزرق الفاتح - للمعلومات
  static const Color infoColor = Color(0xFF3B82F6);
  static const Color infoLight = Color(0xFF60A5FA);
  static const Color infoDark = Color(0xFF2563EB);

  // ═══════════════════════════════════════════════════════════════════════
  // NEUTRAL COLORS - الألوان المحايدة
  // ═══════════════════════════════════════════════════════════════════════

  /// الخلفية الرئيسية - لون فاتح ونظيف
  static const Color backgroundColor = Color(0xFFF8FAFC);
  static const Color backgroundLight = Color(0xFFFFFFFF);
  static const Color backgroundDark = Color(0xFFF1F5F9);

  /// لون البطاقات - أبيض نقي
  static const Color cardColor = Color(0xFFFFFFFF);

  /// لون السطح - للعناصر البارزة
  static const Color surfaceColor = Color(0xFFFFFFFF);

  /// النصوص
  static const Color textPrimary = Color(0xFF1E293B);
  static const Color textSecondary = Color(0xFF64748B);
  static const Color textTertiary = Color(0xFF94A3B8);
  static const Color textDisabled = Color(0xFFCBD5E1);
  static const Color textOnPrimary = Color(0xFFFFFFFF);

  /// الحدود
  static const Color borderColor = Color(0xFFE2E8F0);
  static const Color borderLight = Color(0xFFF1F5F9);
  static const Color borderDark = Color(0xFFCBD5E1);

  /// الظلال (Overlay)
  static const Color shadowColor = Color(0x1A000000);
  static const Color overlayLight = Color(0x0D000000);
  static const Color overlayDark = Color(0x33000000);

  /// الرمادي - تدرجات كاملة
  static const Color gray50 = Color(0xFFFAFAFA);
  static const Color gray100 = Color(0xFFF4F4F5);
  static const Color gray200 = Color(0xFFE4E4E7);
  static const Color gray300 = Color(0xFFD4D4D8);
  static const Color gray400 = Color(0xFFA1A1AA);
  static const Color gray500 = Color(0xFF71717A);
  static const Color gray600 = Color(0xFF52525B);
  static const Color gray700 = Color(0xFF3F3F46);
  static const Color gray800 = Color(0xFF27272A);
  static const Color gray900 = Color(0xFF18181B);

  /// تدرجات Neutral (Slate) - للنصوص والعناصر المحايدة
  static const Color neutral50 = Color(0xFFF8FAFC);
  static const Color neutral100 = Color(0xFFF1F5F9);
  static const Color neutral200 = Color(0xFFE2E8F0);
  static const Color neutral300 = Color(0xFFCBD5E1);
  static const Color neutral400 = Color(0xFF94A3B8);
  static const Color neutral500 = Color(0xFF64748B);
  static const Color neutral600 = Color(0xFF475569);
  static const Color neutral700 = Color(0xFF334155);
  static const Color neutral800 = Color(0xFF1E293B);
  static const Color neutral900 = Color(0xFF0F172A);

  /// تدرجات Success - للنجاح والتأكيد
  static const Color success50 = Color(0xFFECFDF5);
  static const Color success100 = Color(0xFFD1FAE5);
  static const Color success200 = Color(0xFFA7F3D0);
  static const Color success300 = Color(0xFF6EE7B7);
  static const Color success400 = Color(0xFF34D399);
  static const Color success500 = successColor; // 0xFF10B981
  static const Color success600 = Color(0xFF059669);
  static const Color success700 = Color(0xFF047857);
  static const Color success800 = Color(0xFF065F46);
  static const Color success900 = Color(0xFF064E3B);

  /// تدرجات Warning - للتحذيرات
  static const Color warning50 = Color(0xFFFFFBEB);
  static const Color warning100 = Color(0xFFFEF3C7);
  static const Color warning200 = Color(0xFFFDE68A);
  static const Color warning300 = Color(0xFFFCD34D);
  static const Color warning400 = Color(0xFFFBBF24);
  static const Color warning500 = warningColor; // 0xFFF59E0B
  static const Color warning600 = Color(0xFFD97706);
  static const Color warning700 = Color(0xFFB45309);
  static const Color warning800 = Color(0xFF92400E);
  static const Color warning900 = Color(0xFF78350F);

  /// تدرجات Error - للأخطاء
  static const Color error50 = Color(0xFFFEF2F2);
  static const Color error100 = Color(0xFFFEE2E2);
  static const Color error200 = Color(0xFFFECACA);
  static const Color error300 = Color(0xFFFCA5A5);
  static const Color error400 = Color(0xFFF87171);
  static const Color error500 = errorColor; // 0xFFEF4444
  static const Color error600 = Color(0xFFDC2626);
  static const Color error700 = Color(0xFFB91C1C);
  static const Color error800 = Color(0xFF991B1B);
  static const Color error900 = Color(0xFF7F1D1D);

  // ═══════════════════════════════════════════════════════════════════════
  // GRADIENTS - التدرجات
  // ═══════════════════════════════════════════════════════════════════════

  /// Mesh Gradient - للخلفيات الديناميكية في صفحة الملف الشخصي
  static const LinearGradient meshGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFF667EEA), // بنفسجي فاتح
      Color(0xFF764BA2), // بنفسجي غامق
      Color(0xFFF093FB), // وردي فاتح
      Color(0xFF4FACFE), // أزرق سماوي
    ],
    stops: [0.0, 0.33, 0.66, 1.0],
  );

  /// Glass Gradient - لتأثير Glassmorphism
  static const LinearGradient glassGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0x33FFFFFF), // أبيض شفاف 20%
      Color(0x1AFFFFFF), // أبيض شفاف 10%
    ],
  );

  /// Primary Gradient - Navy Blue
  static const LinearGradient primaryGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFF3a4570), // primaryLight
      Color(0xFF202644), // primaryColor
      Color(0xFF151a2e), // primaryDark
    ],
  );

  /// Accent Gradient - Light Blue
  static const LinearGradient accentGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFFb8e5ef), // accentLight
      Color(0xFF93d5e3), // accentColor
      Color(0xFF6bb8ca), // accentDark
    ],
  );

  /// Success Gradient - تدرج أخضر
  static const LinearGradient successGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      successLight,
      successColor,
      successDark,
    ],
  );

  /// Warning Gradient - تدرج برتقالي
  static const LinearGradient warningGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      warningLight,
      warningColor,
      warningDark,
    ],
  );

  /// Gold Gradient - تدرج ذهبي فاخر
  static const LinearGradient goldGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFFFFF176),
      goldAccent,
      goldDark,
    ],
  );

  /// Shimmer Gradient - للـ Skeleton Loaders
  static const LinearGradient shimmerGradient = LinearGradient(
    begin: Alignment(-1.0, -0.5),
    end: Alignment(1.0, 0.5),
    colors: [
      Color(0xFFE0E0E0),
      Color(0xFFF5F5F5),
      Color(0xFFE0E0E0),
    ],
    stops: [0.0, 0.5, 1.0],
  );

  // ═══════════════════════════════════════════════════════════════════════
  // SPECIAL COLORS - ألوان خاصة
  // ═══════════════════════════════════════════════════════════════════════

  /// لون الإشعارات (Badge)
  static const Color notificationBadge = accentColor;

  /// لون الإعجاب (Like/Favorite)
  static const Color likeColor = Color(0xFFE91E63);

  /// لون المشاركة (Share)
  static const Color shareColor = Color(0xFF2196F3);

  /// ألوان المنصات الاجتماعية
  static const Color googleColor = Color(0xFFDB4437);
  static const Color facebookColor = Color(0xFF4267B2);
  static const Color instagramColor = Color(0xFFE1306C);
  static const Color whatsappColor = Color(0xFF25D366);

  /// ألوان الحالات
  static const Color onlineStatus = Color(0xFF10B981);
  static const Color offlineStatus = Color(0xFF94A3B8);
  static const Color awayStatus = Color(0xFFF59E0B);
  static const Color busyStatus = Color(0xFFEF4444);

  /// ألوان التقييمات
  static const Color starColor = goldAccent;
  static const Color starEmptyColor = Color(0xFFE2E8F0);

  // ═══════════════════════════════════════════════════════════════════════
  // SEMANTIC COLORS - ألوان دلالية
  // ═══════════════════════════════════════════════════════════════════════

  /// ألوان للفئات المختلفة (يمكن تخصيصها حسب الحاجة)
  static const List<Color> categoryColors = [
    Color(0xFF6366F1), // بنفسجي
    Color(0xFFA855F7), // بنفسجي فاتح
    Color(0xFFEC4899), // وردي
    Color(0xFFF43F5E), // أحمر وردي
    Color(0xFFF97316), // برتقالي
    Color(0xFF84CC16), // أخضر ليموني
    Color(0xFF10B981), // أخضر
    Color(0xFF06B6D4), // سماوي
    Color(0xFF3B82F6), // أزرق
    Color(0xFF8B5CF6), // بنفسجي غامق
  ];

  // ═══════════════════════════════════════════════════════════════════════
  // HELPER METHODS - طرق مساعدة
  // ═══════════════════════════════════════════════════════════════════════

  /// الحصول على لون فئة حسب الـ index
  static Color getCategoryColor(int index) {
    return categoryColors[index % categoryColors.length];
  }

  /// الحصول على لون نص مناسب للخلفية
  static Color getTextColorForBackground(Color backgroundColor) {
    // حساب إضاءة اللون
    final brightness = backgroundColor.computeLuminance();
    // إذا كانت الخلفية فاتحة، استخدم نص داكن والعكس
    return brightness > 0.5 ? textPrimary : textOnPrimary;
  }

  /// إنشاء لون مع شفافية (opacity)
  static Color withOpacity(Color color, double opacity) {
    return color.withValues(alpha: opacity);
  }
}
