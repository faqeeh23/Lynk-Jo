// lib/core/error/failures.dart
// Domain-level failure hierarchy.
// Repository methods return Either<Failure, T>; providers unwrap and surface
// these as human-readable error messages without ever leaking Dio/Firebase.

/// Base class for all domain-level failures.
/// Use sealed sub-classes to force exhaustive handling at call sites.
sealed class Failure {
  const Failure(this.message);
  final String message;
}

/// The remote server returned an error (4xx / 5xx).
final class ServerFailure extends Failure {
  const ServerFailure(super.message, {this.statusCode});
  final int? statusCode;
}

/// No network connectivity or connection timed out.
final class NetworkFailure extends Failure {
  const NetworkFailure([super.message = 'تحقق من اتصالك بالإنترنت']);
}

/// Read / write from local cache (Hive / SharedPreferences) failed.
final class CacheFailure extends Failure {
  const CacheFailure([super.message = 'خطأ في التخزين المؤقت']);
}

/// The user is not authenticated (no token, expired session).
final class AuthFailure extends Failure {
  const AuthFailure([super.message = 'الرجاء تسجيل الدخول مجدداً']);
}

/// The user is authenticated but not authorised for this resource.
final class UnauthorizedFailure extends Failure {
  const UnauthorizedFailure([super.message = 'غير مصرح بالوصول']);
}

/// The requested resource does not exist on the server.
final class NotFoundFailure extends Failure {
  const NotFoundFailure([super.message = 'المورد المطلوب غير موجود']);
}

/// Signed-in user has no store (e.g. GET /stores/owner returns 404).
final class NoMerchantStoreFailure extends Failure {
  const NoMerchantStoreFailure(
      [super.message = 'لا يوجد متجر مرتبط بهذا الحساب']);
}

/// Input validation failed before the request was sent.
final class ValidationFailure extends Failure {
  const ValidationFailure(super.message);
}

/// Catch-all for unexpected runtime errors.
final class UnexpectedFailure extends Failure {
  const UnexpectedFailure([super.message = 'حدث خطأ غير متوقع']);
}
