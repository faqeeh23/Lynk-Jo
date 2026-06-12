// lib/core/theme/app_theme.dart
// Main Theme Configuration for Waynoh Premium Studio-Style Design

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'app_colors.dart';
import 'app_text_styles.dart';
import 'app_decorations.dart';
import 'lynk_theme_tokens.dart';

/// نظام التصميم الرئيسي لتطبيق Waynoh
/// يدمج الألوان، الخطوط، والتأثيرات في ThemeData موحد
class AppTheme {
  // منع إنشاء نسخ من الكلاس
  AppTheme._();

  // ═══════════════════════════════════════════════════════════════════════
  // LIGHT THEME - الثيم الفاتح (الأساسي)
  // ═══════════════════════════════════════════════════════════════════════

  static ThemeData get lightTheme {
    return ThemeData(
      // Material 3 Support
      useMaterial3: true,

      // Color Scheme - نظام الألوان
      colorScheme: const ColorScheme.light(
        // Primary Colors
        primary: AppColors.primaryColor,
        onPrimary: AppColors.textOnPrimary,
        primaryContainer: AppColors.primary100,
        onPrimaryContainer: AppColors.primary900,

        // Secondary Colors (Accent)
        secondary: AppColors.accentColor,
        onSecondary: AppColors.textOnPrimary,
        secondaryContainer: AppColors.accentLight,
        onSecondaryContainer: AppColors.accentDark,

        // Tertiary (Gold)
        tertiary: AppColors.goldAccent,
        onTertiary: AppColors.textPrimary,
        tertiaryContainer: AppColors.goldLight,
        onTertiaryContainer: AppColors.goldDark,

        // Error
        error: AppColors.errorColor,
        onError: AppColors.textOnPrimary,
        errorContainer: AppColors.errorLight,
        onErrorContainer: AppColors.errorDark,

        // Background
        surface: AppColors.cardColor,
        onSurface: AppColors.textPrimary,

        // Outline
        outline: AppColors.borderColor,
        outlineVariant: AppColors.borderLight,

        // Shadow
        shadow: AppColors.shadowColor,
        scrim: AppColors.overlayDark,
      ),

      // Scaffold Background
      scaffoldBackgroundColor: AppColors.backgroundColor,

      // ═══════════════════════════════════════════════════════════════════
      // TEXT THEME - نظام النصوص
      // ═════════════════════════════════════════════════════════════════════
      textTheme: AppTextStyles.textTheme,

      // ═══════════════════════════════════════════════════════════════════
      // APP BAR THEME - ثيم الـ AppBar
      // ═══════════════════════════════════════════════════════════════════
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        titleTextStyle: AppTextStyles.h5(),
        iconTheme: const IconThemeData(
          color: AppColors.textPrimary,
          size: 24,
        ),
        actionsIconTheme: const IconThemeData(
          color: AppColors.textPrimary,
          size: 24,
        ),
        systemOverlayStyle: const SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: Brightness.dark,
          statusBarBrightness: Brightness.light,
        ),
      ),

      // ═══════════════════════════════════════════════════════════════════
      // CARD THEME - ثيم البطاقات
      // ═══════════════════════════════════════════════════════════════════
      cardTheme: CardThemeData(
        color: AppColors.cardColor,
        elevation: 0,
        shadowColor: AppColors.shadowColor,
        shape: RoundedRectangleBorder(
          borderRadius: AppDecorations.borderRadiusMedium,
        ),
        margin: const EdgeInsets.symmetric(
          horizontal: AppDecorations.spacing16,
          vertical: AppDecorations.spacing8,
        ),
      ),

      // ═══════════════════════════════════════════════════════════════════
      // BUTTON THEMES - ثيمات الأزرار
      // ═══════════════════════════════════════════════════════════════════

      // Elevated Button (Primary)
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primaryColor,
          foregroundColor: AppColors.textOnPrimary,
          elevation: 0,
          shadowColor: AppColors.shadowColor,
          padding: const EdgeInsets.symmetric(
            horizontal: AppDecorations.spacing24,
            vertical: AppDecorations.spacing16,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: AppDecorations.borderRadiusMedium,
          ),
          textStyle: AppTextStyles.button(),
        ),
      ),

      // Outlined Button
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.primaryColor,
          side: const BorderSide(
            color: AppColors.primaryColor,
            width: 2,
          ),
          padding: const EdgeInsets.symmetric(
            horizontal: AppDecorations.spacing24,
            vertical: AppDecorations.spacing16,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: AppDecorations.borderRadiusMedium,
          ),
          textStyle: AppTextStyles.button(color: AppColors.primaryColor),
        ),
      ),

      // Text Button
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.primaryColor,
          padding: const EdgeInsets.symmetric(
            horizontal: AppDecorations.spacing16,
            vertical: AppDecorations.spacing12,
          ),
          textStyle: AppTextStyles.button(color: AppColors.primaryColor),
        ),
      ),

      // Icon Button
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          foregroundColor: AppColors.textPrimary,
          iconSize: 24,
        ),
      ),

      // Floating Action Button
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: AppColors.primaryColor,
        foregroundColor: AppColors.textOnPrimary,
        elevation: 4,
        shape: RoundedRectangleBorder(
          borderRadius: AppDecorations.borderRadiusLarge,
        ),
      ),

      // ═══════════════════════════════════════════════════════════════════
      // INPUT DECORATION THEME - ثيم حقول الإدخال
      // ═══════════════════════════════════════════════════════════════════
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.backgroundLight,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppDecorations.spacing16,
          vertical: AppDecorations.spacing12,
        ),

        // Borders
        border: OutlineInputBorder(
          borderRadius: AppDecorations.borderRadiusMedium,
          borderSide: const BorderSide(
            color: AppColors.borderColor,
            width: 1,
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: AppDecorations.borderRadiusMedium,
          borderSide: const BorderSide(
            color: AppColors.borderColor,
            width: 1,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: AppDecorations.borderRadiusMedium,
          borderSide: const BorderSide(
            color: AppColors.primaryColor,
            width: 2,
          ),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: AppDecorations.borderRadiusMedium,
          borderSide: const BorderSide(
            color: AppColors.errorColor,
            width: 1,
          ),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: AppDecorations.borderRadiusMedium,
          borderSide: const BorderSide(
            color: AppColors.errorColor,
            width: 2,
          ),
        ),

        // Text Styles
        labelStyle: AppTextStyles.bodyMedium(color: AppColors.textSecondary),
        hintStyle: AppTextStyles.bodyMedium(color: AppColors.textTertiary),
        errorStyle: AppTextStyles.error(),

        // Icons
        prefixIconColor: AppColors.textSecondary,
        suffixIconColor: AppColors.textSecondary,
      ),

      // ═══════════════════════════════════════════════════════════════════
      // BOTTOM NAVIGATION BAR THEME
      // ═══════════════════════════════════════════════════════════════════
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: AppColors.cardColor,
        selectedItemColor: AppColors.primaryColor,
        unselectedItemColor: AppColors.textSecondary,
        selectedLabelStyle:
            AppTextStyles.labelSmall(color: AppColors.primaryColor),
        unselectedLabelStyle:
            AppTextStyles.labelSmall(color: AppColors.textSecondary),
        type: BottomNavigationBarType.fixed,
        elevation: 8,
      ),

      // ═══════════════════════════════════════════════════════════════════
      // CHIP THEME
      // ═══════════════════════════════════════════════════════════════════
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.backgroundLight,
        selectedColor: AppColors.primaryColor,
        disabledColor: AppColors.gray200,
        labelStyle: AppTextStyles.labelSmall(),
        secondaryLabelStyle:
            AppTextStyles.labelSmall(color: AppColors.textOnPrimary),
        padding: const EdgeInsets.symmetric(
          horizontal: AppDecorations.spacing12,
          vertical: AppDecorations.spacing8,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: AppDecorations.borderRadiusMedium,
        ),
      ),

      // ═══════════════════════════════════════════════════════════════════
      // DIVIDER THEME
      // ═══════════════════════════════════════════════════════════════════
      dividerTheme: const DividerThemeData(
        color: AppColors.borderColor,
        thickness: 1,
        space: 1,
      ),

      // ═══════════════════════════════════════════════════════════════════
      // DIALOG THEME
      // ═══════════════════════════════════════════════════════════════════
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.cardColor,
        elevation: 8,
        shape: RoundedRectangleBorder(
          borderRadius: AppDecorations.borderRadiusLarge,
        ),
        titleTextStyle: AppTextStyles.h4(),
        contentTextStyle: AppTextStyles.bodyMedium(),
      ),

      // ═══════════════════════════════════════════════════════════════════
      // BOTTOM SHEET THEME
      // ═══════════════════════════════════════════════════════════════════
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.cardColor,
        elevation: 8,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(AppDecorations.radiusXL),
            topRight: Radius.circular(AppDecorations.radiusXL),
          ),
        ),
      ),

      // ═══════════════════════════════════════════════════════════════════
      // SNACKBAR THEME
      // ═══════════════════════════════════════════════════════════════════
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.textPrimary,
        contentTextStyle:
            AppTextStyles.bodyMedium(color: AppColors.textOnPrimary),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: AppDecorations.borderRadiusMedium,
        ),
      ),

      // ═══════════════════════════════════════════════════════════════════
      // PROGRESS INDICATOR THEME
      // ═══════════════════════════════════════════════════════════════════
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.primaryColor,
        linearTrackColor: AppColors.borderColor,
        circularTrackColor: AppColors.borderColor,
      ),

      // ═══════════════════════════════════════════════════════════════════
      // SWITCH, CHECKBOX, RADIO THEMES
      // ═══════════════════════════════════════════════════════════════════
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return AppColors.textOnPrimary;
          }
          return AppColors.textSecondary;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return AppColors.primaryColor;
          }
          return AppColors.borderColor;
        }),
      ),

      // ═══════════════════════════════════════════════════════════════════
      // PRODUCT-SPECIFIC TOKENS (ThemeExtension)
      // ═══════════════════════════════════════════════════════════════════
      extensions: const <ThemeExtension<dynamic>>[
        LynkTokens.light,
      ],
    );
  }

  // ═══════════════════════════════════════════════════════════════════════
  // DARK THEME - الثيم الداكن
  // Full parity with light theme so all component overrides apply.
  // ═══════════════════════════════════════════════════════════════════════

  static const Color _darkPrimary = Color(0xFF5B6EBD);
  static const Color _darkSurface = Color(0xFF1E1E2E);
  static const Color _darkBackground = Color(0xFF121218);
  static const Color _darkCard = Color(0xFF252535);
  static const Color _darkBorder = Color(0xFF2E2E3E);
  static const Color _darkText = Color(0xFFE2E8F0);
  static const Color _darkTextSecondary = Color(0xFF94A3B8);
  static const Color _darkError = Color(0xFFFF6B6B);

  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,

      colorScheme: const ColorScheme.dark(
        primary: _darkPrimary,
        onPrimary: Colors.white,
        primaryContainer: Color(0xFF2D3558),
        onPrimaryContainer: Color(0xFFCDD5F5),
        secondary: AppColors.accentColor,
        onSecondary: Colors.white,
        secondaryContainer: Color(0xFF1A3A42),
        onSecondaryContainer: AppColors.accentLight,
        tertiary: AppColors.goldAccent,
        onTertiary: _darkBackground,
        error: _darkError,
        onError: Colors.white,
        errorContainer: Color(0xFF4A1A1A),
        onErrorContainer: Color(0xFFFFB3B3),
        surface: _darkCard,
        onSurface: _darkText,
        surfaceContainerHighest: _darkSurface,
        outline: _darkBorder,
        outlineVariant: Color(0xFF1A1A2E),
        shadow: Colors.black,
        scrim: Color(0x66000000),
      ),

      scaffoldBackgroundColor: _darkBackground,
      textTheme: _darkTextTheme,

      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: _darkText,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        titleTextStyle: AppTextStyles.h5(color: _darkText),
        iconTheme: const IconThemeData(color: _darkText, size: 24),
        actionsIconTheme: const IconThemeData(color: _darkText, size: 24),
        systemOverlayStyle: const SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: Brightness.light,
          statusBarBrightness: Brightness.dark,
        ),
      ),

      cardTheme: CardThemeData(
        color: _darkCard,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: AppDecorations.borderRadiusMedium,
        ),
        margin: const EdgeInsets.symmetric(
          horizontal: AppDecorations.spacing16,
          vertical: AppDecorations.spacing8,
        ),
      ),

      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: _darkPrimary,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(
            horizontal: AppDecorations.spacing24,
            vertical: AppDecorations.spacing16,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: AppDecorations.borderRadiusMedium,
          ),
          textStyle: AppTextStyles.button(),
        ),
      ),

      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: _darkPrimary,
          side: const BorderSide(color: _darkPrimary, width: 2),
          padding: const EdgeInsets.symmetric(
            horizontal: AppDecorations.spacing24,
            vertical: AppDecorations.spacing16,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: AppDecorations.borderRadiusMedium,
          ),
          textStyle: AppTextStyles.button(color: _darkPrimary),
        ),
      ),

      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: _darkPrimary,
          padding: const EdgeInsets.symmetric(
            horizontal: AppDecorations.spacing16,
            vertical: AppDecorations.spacing12,
          ),
          textStyle: AppTextStyles.button(color: _darkPrimary),
        ),
      ),

      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          foregroundColor: _darkText,
          iconSize: 24,
        ),
      ),

      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: _darkPrimary,
        foregroundColor: Colors.white,
        elevation: 4,
        shape: RoundedRectangleBorder(
          borderRadius: AppDecorations.borderRadiusLarge,
        ),
      ),

      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: _darkSurface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppDecorations.spacing16,
          vertical: AppDecorations.spacing12,
        ),
        border: OutlineInputBorder(
          borderRadius: AppDecorations.borderRadiusMedium,
          borderSide: const BorderSide(color: _darkBorder, width: 1),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: AppDecorations.borderRadiusMedium,
          borderSide: const BorderSide(color: _darkBorder, width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: AppDecorations.borderRadiusMedium,
          borderSide: const BorderSide(color: _darkPrimary, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: AppDecorations.borderRadiusMedium,
          borderSide: const BorderSide(color: _darkError, width: 1),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: AppDecorations.borderRadiusMedium,
          borderSide: const BorderSide(color: _darkError, width: 2),
        ),
        labelStyle: AppTextStyles.bodyMedium(color: _darkTextSecondary),
        hintStyle: AppTextStyles.bodyMedium(color: _darkTextSecondary),
        prefixIconColor: _darkTextSecondary,
        suffixIconColor: _darkTextSecondary,
      ),

      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: _darkCard,
        selectedItemColor: _darkPrimary,
        unselectedItemColor: _darkTextSecondary,
        selectedLabelStyle: AppTextStyles.labelSmall(color: _darkPrimary),
        unselectedLabelStyle:
            AppTextStyles.labelSmall(color: _darkTextSecondary),
        type: BottomNavigationBarType.fixed,
        elevation: 8,
      ),

      chipTheme: ChipThemeData(
        backgroundColor: _darkSurface,
        selectedColor: _darkPrimary,
        disabledColor: _darkBorder,
        labelStyle: AppTextStyles.labelSmall(color: _darkText),
        secondaryLabelStyle: AppTextStyles.labelSmall(color: Colors.white),
        padding: const EdgeInsets.symmetric(
          horizontal: AppDecorations.spacing12,
          vertical: AppDecorations.spacing8,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: AppDecorations.borderRadiusMedium,
        ),
      ),

      dividerTheme: const DividerThemeData(
        color: _darkBorder,
        thickness: 1,
        space: 1,
      ),

      dialogTheme: DialogThemeData(
        backgroundColor: _darkCard,
        elevation: 8,
        shape: RoundedRectangleBorder(
          borderRadius: AppDecorations.borderRadiusLarge,
        ),
        titleTextStyle: AppTextStyles.h4(color: _darkText),
        contentTextStyle: AppTextStyles.bodyMedium(color: _darkTextSecondary),
      ),

      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: _darkCard,
        elevation: 8,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(AppDecorations.radiusXL),
            topRight: Radius.circular(AppDecorations.radiusXL),
          ),
        ),
      ),

      snackBarTheme: SnackBarThemeData(
        backgroundColor: _darkText,
        contentTextStyle: AppTextStyles.bodyMedium(color: _darkBackground),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: AppDecorations.borderRadiusMedium,
        ),
      ),

      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: _darkPrimary,
        linearTrackColor: _darkBorder,
        circularTrackColor: _darkBorder,
      ),

      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return Colors.white;
          return _darkTextSecondary;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return _darkPrimary;
          return _darkBorder;
        }),
      ),

      extensions: const <ThemeExtension<dynamic>>[
        LynkTokens.dark,
      ],
    );
  }

  // Dark-mode text theme mirrors light but uses dark palette colours.
  static TextTheme get _darkTextTheme => AppTextStyles.textTheme.apply(
        bodyColor: _darkText,
        displayColor: _darkText,
        decorationColor: _darkTextSecondary,
      );
}
