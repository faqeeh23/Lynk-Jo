// lib/core/theme/app_decorations.dart
// Decoration System for Premium Studio-Style Effects

import 'package:flutter/material.dart';
import 'app_colors.dart';

/// نظام التأثيرات والزخارف لتطبيق Waynoh
/// يتضمن Glassmorphism، الظلال، والحدود
class AppDecorations {
  // منع إنشاء نسخ من الكلاس
  AppDecorations._();

  // ═══════════════════════════════════════════════════════════════════════
  // SPACING - المسافات (4pt Grid System)
  // ═══════════════════════════════════════════════════════════════════════

  static const double spacing4 = 4.0;
  static const double spacing8 = 8.0;
  static const double spacing12 = 12.0;
  static const double spacing16 = 16.0;
  static const double spacing20 = 20.0;
  static const double spacing24 = 24.0;
  static const double spacing32 = 32.0;
  static const double spacing40 = 40.0;
  static const double spacing48 = 48.0;
  static const double spacing64 = 64.0;

  // ═══════════════════════════════════════════════════════════════════════
  // BORDER RADIUS - الحواف المدورة
  // ═══════════════════════════════════════════════════════════════════════

  static const double radiusSmall = 8.0;
  static const double radiusMedium = 12.0;
  static const double radiusLarge = 16.0;
  static const double radiusXL = 24.0;
  static const double radiusXXL = 32.0;
  static const double radiusCircle = 999.0; // دائرة كاملة

  static BorderRadius get borderRadiusSmall =>
      BorderRadius.circular(radiusSmall);
  static BorderRadius get borderRadiusMedium =>
      BorderRadius.circular(radiusMedium);
  static BorderRadius get borderRadiusLarge =>
      BorderRadius.circular(radiusLarge);
  static BorderRadius get borderRadiusXL => BorderRadius.circular(radiusXL);
  static BorderRadius get borderRadiusXXL => BorderRadius.circular(radiusXXL);
  static BorderRadius get borderRadiusCircle =>
      BorderRadius.circular(radiusCircle);

  // ═══════════════════════════════════════════════════════════════════════
  // SHADOWS - الظلال
  // ═══════════════════════════════════════════════════════════════════════

  /// ظل خفيف - للعناصر البسيطة
  static List<BoxShadow> get shadowLight => [
        BoxShadow(
          color: AppColors.shadowColor.withValues(alpha: 0.05),
          offset: const Offset(0, 1),
          blurRadius: 2,
          spreadRadius: 0,
        ),
      ];

  /// ظل متوسط - للبطاقات
  static List<BoxShadow> get shadowMedium => [
        BoxShadow(
          color: AppColors.shadowColor.withValues(alpha: 0.1),
          offset: const Offset(0, 2),
          blurRadius: 8,
          spreadRadius: 0,
        ),
        BoxShadow(
          color: AppColors.shadowColor.withValues(alpha: 0.05),
          offset: const Offset(0, 1),
          blurRadius: 2,
          spreadRadius: 0,
        ),
      ];

  /// ظل كبير - للعناصر المرتفعة
  static List<BoxShadow> get shadowLarge => [
        BoxShadow(
          color: AppColors.shadowColor.withValues(alpha: 0.15),
          offset: const Offset(0, 4),
          blurRadius: 16,
          spreadRadius: 0,
        ),
        BoxShadow(
          color: AppColors.shadowColor.withValues(alpha: 0.1),
          offset: const Offset(0, 2),
          blurRadius: 8,
          spreadRadius: 0,
        ),
      ];

  /// ظل ضخم - للـ Modals والـ Dialogs
  static List<BoxShadow> get shadowXL => [
        BoxShadow(
          color: AppColors.shadowColor.withValues(alpha: 0.2),
          offset: const Offset(0, 8),
          blurRadius: 32,
          spreadRadius: 0,
        ),
        BoxShadow(
          color: AppColors.shadowColor.withValues(alpha: 0.12),
          offset: const Offset(0, 4),
          blurRadius: 16,
          spreadRadius: 0,
        ),
      ];

  /// ظل داخلي - للعناصر المضغوطة
  static List<BoxShadow> get shadowInset => [
        BoxShadow(
          color: AppColors.shadowColor.withValues(alpha: 0.1),
          offset: const Offset(0, 2),
          blurRadius: 4,
          spreadRadius: -2,
        ),
      ];

  // ═══════════════════════════════════════════════════════════════════════
  // GLASSMORPHISM - تأثير الزجاج
  // ═══════════════════════════════════════════════════════════════════════

  /// Glassmorphism - تأثير الزجاج الحقيقي
  /// يتطلب استخدام BackdropFilter في الـ Widget
  static BoxDecoration glassDecoration({
    Color? color,
    BorderRadius? borderRadius,
    Border? border,
    List<BoxShadow>? shadows,
  }) {
    return BoxDecoration(
      // خلفية شفافة مع لون خفيف
      color: color ?? AppColors.cardColor.withValues(alpha: 0.7),
      // تدرج زجاجي
      gradient: AppColors.glassGradient,
      // حواف مدورة
      borderRadius: borderRadius ?? borderRadiusLarge,
      // حدود رفيعة شفافة
      border: border ??
          Border.all(
            color: Colors.white.withValues(alpha: 0.2),
            width: 1,
          ),
      // ظلال ناعمة
      boxShadow: shadows ?? shadowMedium,
    );
  }

  /// Glassmorphism Dark - للعناصر على خلفية فاتحة
  static BoxDecoration glassDarkDecoration({
    BorderRadius? borderRadius,
    Border? border,
  }) {
    return BoxDecoration(
      color: AppColors.textPrimary.withValues(alpha: 0.5),
      borderRadius: borderRadius ?? borderRadiusLarge,
      border: border ??
          Border.all(
            color: Colors.white.withValues(alpha: 0.1),
            width: 1,
          ),
      boxShadow: shadowMedium,
    );
  }

  // ═══════════════════════════════════════════════════════════════════════
  // CARD DECORATIONS - زخارف البطاقات
  // ═══════════════════════════════════════════════════════════════════════

  /// بطاقة عادية
  static BoxDecoration cardDecoration({
    Color? color,
    BorderRadius? borderRadius,
  }) {
    return BoxDecoration(
      color: color ?? AppColors.cardColor,
      borderRadius: borderRadius ?? borderRadiusMedium,
      boxShadow: shadowMedium,
    );
  }

  /// بطاقة مع حدود
  static BoxDecoration cardWithBorder({
    Color? color,
    Color? borderColor,
    BorderRadius? borderRadius,
  }) {
    return BoxDecoration(
      color: color ?? AppColors.cardColor,
      borderRadius: borderRadius ?? borderRadiusMedium,
      border: Border.all(
        color: borderColor ?? AppColors.borderColor,
        width: 1,
      ),
      boxShadow: shadowLight,
    );
  }

  /// بطاقة مع تدرج
  static BoxDecoration cardGradient({
    Gradient? gradient,
    BorderRadius? borderRadius,
  }) {
    return BoxDecoration(
      gradient: gradient ?? AppColors.primaryGradient,
      borderRadius: borderRadius ?? borderRadiusMedium,
      boxShadow: shadowMedium,
    );
  }

  // ═══════════════════════════════════════════════════════════════════════
  // INPUT DECORATIONS - زخارف الإدخال
  // ═══════════════════════════════════════════════════════════════════════

  /// تزيين حقل الإدخال
  static InputDecoration inputDecoration({
    String? labelText,
    String? hintText,
    Widget? prefixIcon,
    Widget? suffixIcon,
    String? errorText,
  }) {
    return InputDecoration(
      labelText: labelText,
      hintText: hintText,
      prefixIcon: prefixIcon,
      suffixIcon: suffixIcon,
      errorText: errorText,
      filled: true,
      fillColor: AppColors.backgroundLight,
      border: OutlineInputBorder(
        borderRadius: borderRadiusMedium,
        borderSide: const BorderSide(
          color: AppColors.borderColor,
          width: 1,
        ),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: borderRadiusMedium,
        borderSide: const BorderSide(
          color: AppColors.borderColor,
          width: 1,
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: borderRadiusMedium,
        borderSide: const BorderSide(
          color: AppColors.primaryColor,
          width: 2,
        ),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: borderRadiusMedium,
        borderSide: const BorderSide(
          color: AppColors.errorColor,
          width: 1,
        ),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: borderRadiusMedium,
        borderSide: const BorderSide(
          color: AppColors.errorColor,
          width: 2,
        ),
      ),
      contentPadding: const EdgeInsets.symmetric(
        horizontal: spacing16,
        vertical: spacing12,
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════════
  // BUTTON DECORATIONS - زخارف الأزرار
  // ═══════════════════════════════════════════════════════════════════════

  /// زر أساسي (Primary)
  static BoxDecoration primaryButtonDecoration({
    Color? color,
    BorderRadius? borderRadius,
  }) {
    return BoxDecoration(
      color: color ?? AppColors.primaryColor,
      borderRadius: borderRadius ?? borderRadiusMedium,
      boxShadow: shadowMedium,
    );
  }

  /// زر مع تدرج
  static BoxDecoration gradientButtonDecoration({
    Gradient? gradient,
    BorderRadius? borderRadius,
  }) {
    return BoxDecoration(
      gradient: gradient ?? AppColors.primaryGradient,
      borderRadius: borderRadius ?? borderRadiusMedium,
      boxShadow: shadowMedium,
    );
  }

  /// زر شفاف (Outlined)
  static BoxDecoration outlinedButtonDecoration({
    Color? borderColor,
    BorderRadius? borderRadius,
  }) {
    return BoxDecoration(
      color: Colors.transparent,
      borderRadius: borderRadius ?? borderRadiusMedium,
      border: Border.all(
        color: borderColor ?? AppColors.primaryColor,
        width: 2,
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════════
  // SPECIAL DECORATIONS - زخارف خاصة
  // ═══════════════════════════════════════════════════════════════════════

  /// Badge دائري (للإشعارات)
  static BoxDecoration badgeDecoration({
    Color? color,
  }) {
    return BoxDecoration(
      color: color ?? AppColors.accentColor,
      shape: BoxShape.circle,
      boxShadow: shadowLight,
    );
  }

  /// Shimmer للـ Skeletons
  static BoxDecoration shimmerDecoration({
    BorderRadius? borderRadius,
  }) {
    return BoxDecoration(
      gradient: AppColors.shimmerGradient,
      borderRadius: borderRadius ?? borderRadiusMedium,
    );
  }

  /// خلفية Mesh Gradient
  static BoxDecoration meshGradientDecoration() {
    return const BoxDecoration(
      gradient: AppColors.meshGradient,
    );
  }

  // ═══════════════════════════════════════════════════════════════════════
  // DIVIDERS - الفواصل
  // ═══════════════════════════════════════════════════════════════════════

  static Divider get divider => const Divider(
        color: AppColors.borderColor,
        thickness: 1,
        height: 1,
      );

  static Divider get dividerThick => const Divider(
        color: AppColors.borderColor,
        thickness: 2,
        height: 2,
      );

  static VerticalDivider get verticalDivider => const VerticalDivider(
        color: AppColors.borderColor,
        thickness: 1,
        width: 1,
      );
}
