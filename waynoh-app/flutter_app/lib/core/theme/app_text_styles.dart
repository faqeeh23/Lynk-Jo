// lib/core/theme/app_text_styles.dart
// Typography System for Waynoh with RTL Support

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'app_colors.dart';

/// نظام الخطوط الشامل لتطبيق Waynoh
/// يدعم اللغة العربية بشكل كامل مع RTL
class AppTextStyles {
  // منع إنشاء نسخ من الكلاس
  AppTextStyles._();

  // ═══════════════════════════════════════════════════════════════════════
  // FONT FAMILIES - عائلات الخطوط
  // ═══════════════════════════════════════════════════════════════════════

  /// خط Cairo للغة العربية - أساسي وواضح
  static const String arabicFont = 'Cairo';

  /// خط Roboto للأرقام والنصوص الإنجليزية
  static const String latinFont = 'Roboto';

  // ═══════════════════════════════════════════════════════════════════════
  // BASE TEXT STYLE - النمط الأساسي
  // ═══════════════════════════════════════════════════════════════════════

  static TextStyle _baseStyle({
    double? fontSize,
    FontWeight? fontWeight,
    Color? color,
    double? height,
    double? letterSpacing,
  }) {
    return GoogleFonts.cairo(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color ?? AppColors.textPrimary,
      height: height ?? 1.5,
      letterSpacing: letterSpacing ?? 0,
    );
  }

  // ═══════════════════════════════════════════════════════════════════════
  // HEADINGS - العناوين
  // ═══════════════════════════════════════════════════════════════════════

  /// H1 - العنوان الأكبر (للصفحات الرئيسية)
  static TextStyle h1({Color? color}) => _baseStyle(
        fontSize: 32,
        fontWeight: FontWeight.bold,
        color: color,
        height: 1.2,
      );

  /// H2 - عنوان ثانوي (للأقسام الرئيسية)
  static TextStyle h2({Color? color}) => _baseStyle(
        fontSize: 28,
        fontWeight: FontWeight.bold,
        color: color,
        height: 1.3,
      );

  /// H3 - عنوان متوسط (لعناوين البطاقات)
  static TextStyle h3({Color? color}) => _baseStyle(
        fontSize: 24,
        fontWeight: FontWeight.w600,
        color: color,
        height: 1.3,
      );

  /// H4 - عنوان صغير
  static TextStyle h4({Color? color}) => _baseStyle(
        fontSize: 20,
        fontWeight: FontWeight.w600,
        color: color,
        height: 1.4,
      );

  /// H5 - عنوان أصغر
  static TextStyle h5({Color? color}) => _baseStyle(
        fontSize: 18,
        fontWeight: FontWeight.w600,
        color: color,
        height: 1.4,
      );

  /// H6 - العنوان الأصغر
  static TextStyle h6({Color? color}) => _baseStyle(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        color: color,
        height: 1.4,
      );

  // ═══════════════════════════════════════════════════════════════════════
  // BODY TEXT - النصوص الأساسية
  // ═══════════════════════════════════════════════════════════════════════

  /// Body Large - نص كبير
  static TextStyle bodyLarge({Color? color}) => _baseStyle(
        fontSize: 16,
        fontWeight: FontWeight.normal,
        color: color,
      );

  /// Body Medium - نص متوسط (الافتراضي)
  static TextStyle bodyMedium({Color? color}) => _baseStyle(
        fontSize: 14,
        fontWeight: FontWeight.normal,
        color: color,
      );

  /// Body Small - نص صغير
  static TextStyle bodySmall({Color? color}) => _baseStyle(
        fontSize: 12,
        fontWeight: FontWeight.normal,
        color: color,
      );

  // ═══════════════════════════════════════════════════════════════════════
  // LABELS - التسميات
  // ═══════════════════════════════════════════════════════════════════════

  /// Label Large - تسمية كبيرة (للأزرار)
  static TextStyle labelLarge({Color? color}) => _baseStyle(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        color: color,
        height: 1.2,
      );

  /// Label Medium - تسمية متوسطة
  static TextStyle labelMedium({Color? color}) => _baseStyle(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: color,
        height: 1.2,
      );

  /// Label Small - تسمية صغيرة
  static TextStyle labelSmall({Color? color}) => _baseStyle(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        color: color,
        height: 1.2,
      );

  // ═══════════════════════════════════════════════════════════════════════
  // CAPTIONS - التعليقات
  // ═══════════════════════════════════════════════════════════════════════

  /// Caption Large
  static TextStyle captionLarge({Color? color}) => _baseStyle(
        fontSize: 14,
        fontWeight: FontWeight.normal,
        color: color ?? AppColors.textSecondary,
      );

  /// Caption Medium
  static TextStyle captionMedium({Color? color}) => _baseStyle(
        fontSize: 12,
        fontWeight: FontWeight.normal,
        color: color ?? AppColors.textSecondary,
      );

  /// Caption Small
  static TextStyle captionSmall({Color? color}) => _baseStyle(
        fontSize: 10,
        fontWeight: FontWeight.normal,
        color: color ?? AppColors.textTertiary,
      );

  // ═══════════════════════════════════════════════════════════════════════
  // SPECIAL STYLES - أنماط خاصة
  // ═══════════════════════════════════════════════════════════════════════

  /// Button Text - نص الأزرار
  static TextStyle button({Color? color}) => _baseStyle(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        color: color ?? AppColors.textOnPrimary,
        height: 1.2,
        letterSpacing: 0.5,
      );

  /// Link Text - نص الروابط
  static TextStyle link({Color? color}) => _baseStyle(
        fontSize: 14,
        fontWeight: FontWeight.w500,
        color: color ?? AppColors.primaryColor,
        height: 1.4,
      ).copyWith(
        decoration: TextDecoration.underline,
      );

  /// Overline - نص علوي
  static TextStyle overline({Color? color}) => _baseStyle(
        fontSize: 10,
        fontWeight: FontWeight.w600,
        color: color ?? AppColors.textSecondary,
        height: 1.2,
        letterSpacing: 1.5,
      ).copyWith(
        // النص الكبير للعناوين
        textBaseline: TextBaseline.alphabetic,
      );

  /// Display Large - للعناوين الضخمة (Splash, Hero)
  static TextStyle displayLarge({Color? color}) => _baseStyle(
        fontSize: 48,
        fontWeight: FontWeight.bold,
        color: color,
        height: 1.1,
      );

  /// Display Medium
  static TextStyle displayMedium({Color? color}) => _baseStyle(
        fontSize: 40,
        fontWeight: FontWeight.bold,
        color: color,
        height: 1.1,
      );

  /// Display Small
  static TextStyle displaySmall({Color? color}) => _baseStyle(
        fontSize: 36,
        fontWeight: FontWeight.bold,
        color: color,
        height: 1.2,
      );

  // ═══════════════════════════════════════════════════════════════════════
  // SEMANTIC STYLES - أنماط دلالية
  // ═══════════════════════════════════════════════════════════════════════

  /// نص السعر - مميز وبارز
  static TextStyle price({Color? color, bool isDiscounted = false}) {
    return GoogleFonts.roboto(
      // استخدام Roboto للأرقام
      fontSize: 20,
      fontWeight: FontWeight.bold,
      color: color ??
          (isDiscounted ? AppColors.accentColor : AppColors.primaryColor),
      height: 1.2,
    );
  }

  /// نص السعر القديم (المخصوم)
  static TextStyle oldPrice({Color? color}) {
    return GoogleFonts.roboto(
      fontSize: 16,
      fontWeight: FontWeight.normal,
      color: color ?? AppColors.textSecondary,
      height: 1.2,
      decoration: TextDecoration.lineThrough,
    );
  }

  /// نص التقييم
  static TextStyle rating({Color? color}) => GoogleFonts.roboto(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: color ?? AppColors.goldAccent,
        height: 1.2,
      );

  /// نص نسبة الخصم (Badge)
  static TextStyle discountBadge({Color? color}) => GoogleFonts.roboto(
        fontSize: 12,
        fontWeight: FontWeight.bold,
        color: color ?? AppColors.textOnPrimary,
        height: 1.2,
      );

  /// نص الإشعارات
  static TextStyle notification({Color? color}) => _baseStyle(
        fontSize: 14,
        fontWeight: FontWeight.normal,
        color: color,
      );

  /// نص الوقت (timeago)
  static TextStyle timestamp({Color? color}) => _baseStyle(
        fontSize: 12,
        fontWeight: FontWeight.normal,
        color: color ?? AppColors.textTertiary,
      );

  /// نص الخطأ
  static TextStyle error({Color? color}) => _baseStyle(
        fontSize: 14,
        fontWeight: FontWeight.w500,
        color: color ?? AppColors.errorColor,
      );

  /// نص النجاح
  static TextStyle success({Color? color}) => _baseStyle(
        fontSize: 14,
        fontWeight: FontWeight.w500,
        color: color ?? AppColors.successColor,
      );

  /// نص التحذير
  static TextStyle warning({Color? color}) => _baseStyle(
        fontSize: 14,
        fontWeight: FontWeight.w500,
        color: color ?? AppColors.warningColor,
      );

  /// نص المعلومات
  static TextStyle info({Color? color}) => _baseStyle(
        fontSize: 14,
        fontWeight: FontWeight.w500,
        color: color ?? AppColors.infoColor,
      );

  // ═══════════════════════════════════════════════════════════════════════
  // PREMIUM STYLES - أنماط فاخرة
  // ═══════════════════════════════════════════════════════════════════════

  /// نص مع تأثير Glassmorphism
  static TextStyle glass({Color? color}) => _baseStyle(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        color: color ?? AppColors.textOnPrimary,
      ).copyWith(
        shadows: [
          const Shadow(
            color: AppColors.shadowColor,
            offset: Offset(0, 2),
            blurRadius: 4,
          ),
        ],
      );

  /// نص Hero مع تأثير Gradient (يجب استخدام ShaderMask)
  static TextStyle heroGradient({required Gradient gradient}) => _baseStyle(
        fontSize: 48,
        fontWeight: FontWeight.bold,
      ).copyWith(
        foreground: Paint()
          ..shader = gradient.createShader(
            const Rect.fromLTWH(0, 0, 200, 70),
          ),
      );

  // ═══════════════════════════════════════════════════════════════════════
  // TEXT THEME - نظام النصوص الكامل لـ Material
  // ═══════════════════════════════════════════════════════════════════════

  /// نظام النصوص الكامل للاستخدام مع ThemeData
  static TextTheme get textTheme => TextTheme(
        // Display
        displayLarge: displayLarge(),
        displayMedium: displayMedium(),
        displaySmall: displaySmall(),

        // Headline
        headlineLarge: h1(),
        headlineMedium: h2(),
        headlineSmall: h3(),

        // Title
        titleLarge: h4(),
        titleMedium: h5(),
        titleSmall: h6(),

        // Body
        bodyLarge: bodyLarge(),
        bodyMedium: bodyMedium(),
        bodySmall: bodySmall(),

        // Label
        labelLarge: labelLarge(),
        labelMedium: labelMedium(),
        labelSmall: labelSmall(),
      );
}
