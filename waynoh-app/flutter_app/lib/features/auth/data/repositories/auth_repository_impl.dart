// lib/features/auth/data/repositories/auth_repository_impl.dart
// Translates data-source calls + raw exceptions into domain Failures.

import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'package:fpdart/fpdart.dart';
import 'package:google_sign_in/google_sign_in.dart' as gsi;
import 'package:sign_in_with_apple/sign_in_with_apple.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/models/user_model.dart';
import '../../domain/repositories/auth_repository.dart';
import '../data_sources/auth_remote_data_source.dart';

class AuthRepositoryImpl implements AuthRepository {
  const AuthRepositoryImpl(this._remote);
  final AuthRemoteDataSource _remote;

  // ── Sign-in ──────────────────────────────────────────────────────────

  @override
  Future<Either<Failure, void>> signInWithEmail(
      String email, String password) async {
    return _guard(() => _remote.signInWithEmail(email, password));
  }

  @override
  Future<Either<Failure, void>> signInWithGoogle() async {
    try {
      await _remote.signInWithGoogle();
      return const Right(null);
    } on gsi.GoogleSignInException catch (e) {
      if (e.code == gsi.GoogleSignInExceptionCode.canceled) {
        return const Left(AuthFailure(''));
      }
      return Left(AuthFailure(_mapGoogleSignInException(e)));
    } on fb.FirebaseAuthException catch (e) {
      return Left(AuthFailure(_mapFirebaseCodeForGoogle(e.code)));
    } catch (e) {
      return Left(UnexpectedFailure(e.toString()));
    }
  }

  /// Firebase often returns [invalid-credential] when the Google idToken does not match
  /// the project (not a wrong password). Avoid misleading "wrong email/password" text.
  String _mapFirebaseCodeForGoogle(String code) {
    if (code == 'invalid-credential') {
      return 'تعذّر إكمال تسجيل الدخول بـ Google. إن ظهر تأكيد Apple (وجه/لمسة) فهو من النظام؛ '
          'بعده أدخل بريد وكلمة مرور حساب Google إن طُلب ذلك. إن استمر الفشل، راجع في Firebase '
          'أن مزوّد Google مفعّل وأن Web client ID في التطبيق يطابق المشروع.';
    }
    return _mapFirebaseCode(code);
  }

  String _mapGoogleSignInException(gsi.GoogleSignInException e) {
    switch (e.code) {
      case gsi.GoogleSignInExceptionCode.clientConfigurationError:
        return 'إعداد Google غير مكتمل: أضف تطبيق أندرويد com.waynoh.app في Firebase '
            'مع بصمة SHA-1 (تقرير signingReport) ثم حمّل google-services.json من جديد.';
      case gsi.GoogleSignInExceptionCode.providerConfigurationError:
        return 'خدمة Google غير متاحة أو غير محدثة على الجهاز.';
      case gsi.GoogleSignInExceptionCode.uiUnavailable:
        return 'تعذر فتح نافذة تسجيل الدخول. حاول مرة أخرى.';
      default:
        return e.description?.isNotEmpty == true
            ? e.description!
            : 'فشل تسجيل الدخول بـ Google';
    }
  }

  @override
  Future<Either<Failure, void>> signInWithApple() async {
    return _guardApple(() => _remote.signInWithApple());
  }

  @override
  Future<Either<Failure, void>> signInAsGuest() async {
    return _guard(() => _remote.signInAsGuest());
  }

  // ── Sign-up ──────────────────────────────────────────────────────────

  @override
  Future<Either<Failure, void>> signUp({
    required String name,
    required String email,
    required String password,
    String? city,
  }) async {
    return _guard(() => _remote.signUp(
          name: name,
          email: email,
          password: password,
          city: city,
        ));
  }

  // ── Sign-out / Account management ────────────────────────────────────

  @override
  Future<Either<Failure, void>> signOut() async {
    return _guard(() => _remote.signOut());
  }

  @override
  Future<Either<Failure, void>> deleteAccount(String userId) async {
    return _guard(() => _remote.deleteAccount(userId));
  }

  @override
  Future<Either<Failure, void>> sendPasswordReset(String email) async {
    return _guard(() => _remote.sendPasswordReset(email));
  }

  // ── Profile ──────────────────────────────────────────────────────────

  @override
  Future<Either<Failure, User?>> getUserProfile(String uid) async {
    try {
      final user = await _remote.getUserProfile(uid);
      return Right(user);
    } on fb.FirebaseAuthException catch (e) {
      return Left(AuthFailure(_mapFirebaseCode(e.code)));
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> syncUser({
    required String uid,
    required String name,
    required String email,
  }) async {
    return _guard(
        () => _remote.syncUser(uid: uid, name: name, email: email));
  }

  @override
  Future<Either<Failure, void>> createUser({
    required String name,
    required String email,
    required String password,
  }) async {
    return _guard(() => _remote.createUser(
          name: name,
          email: email,
          password: password,
        ));
  }

  @override
  Future<Either<Failure, void>> updateProfile(
    String userId, {
    String? name,
    String? phone,
  }) async {
    return _guard(
        () => _remote.updateProfile(userId, name: name, phone: phone));
  }

  @override
  Future<Either<Failure, void>> logout() async {
    return _guard(() => _remote.logout());
  }

  @override
  Future<Either<Failure, void>> forgotPasswordSendCode(String email) =>
      _guard(() => _remote.forgotPasswordSendCode(email));

  @override
  Future<Either<Failure, void>> verifyResetCode(String email, String code) =>
      _guard(() => _remote.verifyResetCode(email, code));

  @override
  Future<Either<Failure, void>> resetPasswordWithCode(
          String email, String code, String newPassword) =>
      _guard(() => _remote.resetPasswordWithCode(email, code, newPassword));

  @override
  Future<Either<Failure, void>> sendVerificationCode(String email) =>
      _guard(() => _remote.sendVerificationCode(email));

  @override
  Future<Either<Failure, void>> verifyEmailCode(String email, String code) =>
      _guard(() => _remote.verifyEmailCode(email, code));

  @override
  Future<Either<Failure, Map<String, dynamic>>> getReferralInfo() async {
    try {
      return Right(await _remote.getReferralInfo());
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, Map<String, dynamic>>> applyReferralCode(
      String code) async {
    try {
      return Right(await _remote.applyReferralCode(code));
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, Map<String, dynamic>>> redeemPoints() async {
    try {
      return Right(await _remote.redeemPoints());
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  // ── Private helpers ──────────────────────────────────────────────────

  Future<Either<Failure, void>> _guard(Future<void> Function() fn) async {
    try {
      await fn();
      return const Right(null);
    } on fb.FirebaseAuthException catch (e) {
      return Left(AuthFailure(_mapFirebaseCode(e.code)));
    } catch (e) {
      return Left(UnexpectedFailure(e.toString()));
    }
  }

  Future<Either<Failure, void>> _guardApple(
      Future<void> Function() fn) async {
    try {
      await fn();
      return const Right(null);
    } on SignInWithAppleAuthorizationException catch (e) {
      if (e.code == AuthorizationErrorCode.canceled) {
        // User dismissed the sheet — not an error, treat as no-op.
        return const Right(null);
      }
      return Left(AuthFailure('فشل تسجيل الدخول بـ Apple'));
    } on fb.FirebaseAuthException catch (e) {
      return Left(AuthFailure(_mapFirebaseCodeForApple(e.code)));
    } catch (e) {
      return Left(UnexpectedFailure(e.toString()));
    }
  }

  String _mapFirebaseCodeForApple(String code) {
    if (code == 'invalid-credential') {
      return 'تعذّر إكمال الدخول بـ Apple. إن استمر الخطأ: من Firebase Console افتح Authentication ← Sign-in method '
          'فعّل Apple وأدخل Services ID وTeam ID والمفتاح كما في التوثيق. تأكد أيضاً أن Bundle ID في Apple Developer '
          'يطابق التطبيق.';
    }
    return _mapFirebaseCode(code);
  }

  String _mapFirebaseCode(String code) {
    switch (code) {
      case 'user-not-found':
        return 'لا يوجد حساب بهذا البريد الإلكتروني';
      case 'wrong-password':
        return 'كلمة المرور غير صحيحة';
      case 'invalid-email':
        return 'البريد الإلكتروني غير صالح';
      case 'user-disabled':
        return 'هذا الحساب معطل';
      case 'email-already-in-use':
        return 'البريد الإلكتروني مستخدم بالفعل';
      case 'weak-password':
        return 'كلمة المرور ضعيفة جداً';
      case 'too-many-requests':
        return 'محاولات كثيرة جداً، حاول لاحقاً';
      case 'network-request-failed':
        return 'خطأ في الاتصال بالإنترنت';
      case 'invalid-credential':
        return 'بيانات الدخول غير صالحة أو انتهت صلاحيتها. جرّب مرة أخرى أو استخدم طريقة تسجيل أخرى.';
      default:
        return 'حدث خطأ: $code';
    }
  }
}
