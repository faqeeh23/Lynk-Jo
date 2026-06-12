// lib/core/router/route_guards.dart
// Route Protection and Access Control

/// Route Guards - حماية المسارات والتحكم في الوصول
class RouteGuards {
  // منع إنشاء instances
  RouteGuards._();

  // ═══════════════════════════════════════════════════════════════════════
  // PROTECTED ROUTES - المسارات المحمية (تتطلب تسجيل دخول)
  // ═══════════════════════════════════════════════════════════════════════

  static const List<String> protectedRoutes = [
    '/profile',
    '/edit-profile',
    '/favorites',
    '/following',
    '/notifications',
    '/chat',
    '/messages',
    '/merchant',
  ];

  // ═══════════════════════════════════════════════════════════════════════
  // MERCHANT ROUTES - المسارات الخاصة بالتجار
  // ═══════════════════════════════════════════════════════════════════════

  static const List<String> merchantRoutes = [
    '/merchant',
  ];

  // ═══════════════════════════════════════════════════════════════════════
  // ADMIN ROUTES - المسارات الخاصة بالأدمن
  // ═══════════════════════════════════════════════════════════════════════

  static const List<String> adminRoutes = [
    '/admin',
  ];

  // ═══════════════════════════════════════════════════════════════════════
  // AUTH ROUTES - صفحات المصادقة (لا يمكن الوصول إليها للمسجلين)
  // ═══════════════════════════════════════════════════════════════════════

  static const List<String> authRoutes = [
    '/login',
    '/signup',
    '/forgot-password',
  ];

  // ═══════════════════════════════════════════════════════════════════════
  // PUBLIC ROUTES - المسارات العامة (متاحة للجميع)
  // ═══════════════════════════════════════════════════════════════════════

  static const List<String> publicRoutes = [
    '/',
    '/stores',
    '/store',
    '/product',
    '/search',
    '/visual-search',
  ];

  // ═══════════════════════════════════════════════════════════════════════
  // HELPER METHODS - دوال مساعدة
  // ═══════════════════════════════════════════════════════════════════════

  /// التحقق من حاجة المسار للحماية (يتطلب تسجيل دخول)
  static bool isProtectedRoute(String path) {
    return protectedRoutes.any((route) => path.startsWith(route));
  }

  /// التحقق من مسار Merchant
  static bool isMerchantRoute(String path) {
    return merchantRoutes.any((route) => path.startsWith(route));
  }

  /// التحقق من مسار Admin
  static bool isAdminRoute(String path) {
    return adminRoutes.any((route) => path.startsWith(route));
  }

  /// التحقق من صفحة Auth
  static bool isAuthRoute(String path) {
    return authRoutes.contains(path);
  }

  /// التحقق من مسار عام
  static bool isPublicRoute(String path) {
    return publicRoutes.any((route) => path.startsWith(route));
  }

  /// الحصول على redirect path للمستخدم غير المسجل
  /// يحفظ الـ intended destination ليتم إعادة التوجيه إليه بعد تسجيل الدخول
  static String getLoginRedirect(String intendedPath) {
    // يمكن تطوير هذا لاحقاً لحفظ الـ intended destination في SharedPreferences
    return '/login';
  }

  /// الحصول على redirect path بعد تسجيل الدخول
  static String getPostLoginRedirect(String? userRole) {
    // يمكن توجيه المستخدم حسب نوعه
    if (userRole == 'merchant') {
      return '/merchant';
    } else if (userRole == 'admin') {
      return '/admin';
    }
    return '/'; // الصفحة الرئيسية للمستخدم العادي
  }

  /// التحقق من صلاحية الوصول للمسار
  ///
  /// Returns:
  /// - `null` إذا كان الوصول مسموح
  /// - `String` (redirect path) إذا كان الوصول ممنوع
  static String? checkAccess({
    required String path,
    required bool isLoggedIn,
    String? userRole,
  }) {
    // 1. إذا كان المستخدم مسجل وحاول الوصول لصفحات Auth
    if (isLoggedIn && isAuthRoute(path)) {
      return getPostLoginRedirect(userRole);
    }

    // 2. إذا لم يكن مسجل وحاول الوصول لمسار محمي
    if (!isLoggedIn && isProtectedRoute(path)) {
      return getLoginRedirect(path);
    }

    // 3. إذا حاول غير Merchant الوصول لمسارات Merchant
    if (isMerchantRoute(path) &&
        userRole != 'merchant' &&
        userRole != 'admin') {
      return '/'; // إعادة توجيه للصفحة الرئيسية
    }

    // 4. إذا حاول غير Admin الوصول لمسارات Admin
    if (isAdminRoute(path) && userRole != 'admin') {
      return '/'; // إعادة توجيه للصفحة الرئيسية
    }

    // الوصول مسموح
    return null;
  }
}
