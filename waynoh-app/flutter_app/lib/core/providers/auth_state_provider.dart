// lib/core/providers/auth_state_provider.dart
// Authentication State Management using Riverpod

import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

// ═══════════════════════════════════════════════════════════════════════
// AUTH STATE STREAM
// ═══════════════════════════════════════════════════════════════════════

/// Stream provider للاستماع لحالة Firebase Auth
/// يعيد User? (null إذا لم يكن مسجلاً)
final authStateProvider = StreamProvider<User?>((ref) {
  return FirebaseAuth.instance.authStateChanges();
});

// ═══════════════════════════════════════════════════════════════════════
// USER DATA FROM FIRESTORE
// ═══════════════════════════════════════════════════════════════════════

/// Provider لبيانات المستخدم من Firestore
/// يحمل البيانات الكاملة للمستخدم من مجموعة 'users'
final userDataProvider = StreamProvider<Map<String, dynamic>?>((ref) {
  final authState = ref.watch(authStateProvider);

  return authState.when(
    data: (user) {
      if (user == null) {
        // المستخدم غير مسجل - إرجاع stream فارغ
        return Stream.value(null);
      }

      // الاستماع لتغييرات بيانات المستخدم في Firestore
      return FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .snapshots()
          .map((snapshot) => snapshot.data());
    },
    loading: () => Stream.value(null),
    error: (_, __) => Stream.value(null),
  );
});

// ═══════════════════════════════════════════════════════════════════════
// USER ROLE
// ═══════════════════════════════════════════════════════════════════════

/// Provider لـ User Role (user/merchant/admin)
/// يستخدم لـ role-based routing
final userRoleProvider = Provider<String?>((ref) {
  final userData = ref.watch(userDataProvider);

  return userData.when(
    data: (data) {
      if (data == null) return null;

      // Check for admin boolean field
      final isAdmin = data['admin'] == true;
      if (isAdmin) return 'admin';

      // Support both 'role' and 'position' fields
      // 'position' used for merchants (value: 'store')
      // 'role' used for standard roles
      final role = data['role'] as String?;
      final position = data['position'] as String?;

      // If position is 'store', treat as 'merchant' role
      if (position == 'store') return 'merchant';

      return role ?? 'user'; // Default to 'user' if no role specified
    },
    loading: () => null,
    error: (_, __) => null,
  );
});

// ═══════════════════════════════════════════════════════════════════════
// IS LOGGED IN
// ═══════════════════════════════════════════════════════════════════════

/// Provider بسيط للتحقق من حالة تسجيل الدخول
/// true إذا كان مسجلاً، false إذا لم يكن
final isLoggedInProvider = Provider<bool>((ref) {
  final authState = ref.watch(authStateProvider);

  return authState.when(
    data: (user) => user != null,
    loading: () => false,
    error: (_, __) => false,
  );
});

// ═══════════════════════════════════════════════════════════════════════
// USER UID
// ═══════════════════════════════════════════════════════════════════════

/// Provider للحصول على User UID
/// null إذا لم يكن مسجلاً
final userUidProvider = Provider<String?>((ref) {
  final authState = ref.watch(authStateProvider);

  return authState.when(
    data: (user) => user?.uid,
    loading: () => null,
    error: (_, __) => null,
  );
});

// ═══════════════════════════════════════════════════════════════════════
// USER EMAIL
// ═══════════════════════════════════════════════════════════════════════

/// Provider للحصول على User Email
/// null إذا لم يكن مسجلاً
final userEmailProvider = Provider<String?>((ref) {
  final authState = ref.watch(authStateProvider);

  return authState.when(
    data: (user) => user?.email,
    loading: () => null,
    error: (_, __) => null,
  );
});

// ═══════════════════════════════════════════════════════════════════════
// IS MERCHANT
// ═══════════════════════════════════════════════════════════════════════

/// Provider للتحقق إذا كان المستخدم Merchant
final isMerchantProvider = Provider<bool>((ref) {
  final role = ref.watch(userRoleProvider);
  return role == 'merchant' || role == 'admin';
});

// ═══════════════════════════════════════════════════════════════════════
// IS ADMIN
// ═══════════════════════════════════════════════════════════════════════

/// Provider للتحقق إذا كان المستخدم Admin
final isAdminProvider = Provider<bool>((ref) {
  final role = ref.watch(userRoleProvider);
  return role == 'admin';
});
