// lib/features/auth/domain/repositories/auth_repository.dart
// Abstract contract for all authentication operations.
// Presentation layer depends ONLY on this interface; it knows nothing
// about Firebase Auth, Dio, or SharedPreferences.

import 'package:fpdart/fpdart.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/models/user_model.dart';

abstract interface class AuthRepository {
  // ── Sign-in ──────────────────────────────────────────────────────────
  Future<Either<Failure, void>> signInWithEmail(
      String email, String password);

  Future<Either<Failure, void>> signInWithGoogle();

  Future<Either<Failure, void>> signInWithApple();

  Future<Either<Failure, void>> signInAsGuest();

  // ── Sign-up ──────────────────────────────────────────────────────────
  Future<Either<Failure, void>> signUp({
    required String name,
    required String email,
    required String password,
    String? city,
  });

  // ── Sign-out / Account management ────────────────────────────────────
  Future<Either<Failure, void>> signOut();

  Future<Either<Failure, void>> deleteAccount(String userId);

  Future<Either<Failure, void>> sendPasswordReset(String email);

  // ── Email-code based password reset (custom backend) ─────────────────
  Future<Either<Failure, void>> forgotPasswordSendCode(String email);
  Future<Either<Failure, void>> verifyResetCode(String email, String code);
  Future<Either<Failure, void>> resetPasswordWithCode(
      String email, String code, String newPassword);

  // ── Email verification ────────────────────────────────────────────────
  Future<Either<Failure, void>> sendVerificationCode(String email);
  Future<Either<Failure, void>> verifyEmailCode(String email, String code);

  // ── Profile ──────────────────────────────────────────────────────────
  Future<Either<Failure, User?>> getUserProfile(String uid);

  Future<Either<Failure, void>> syncUser({
    required String uid,
    required String name,
    required String email,
  });

  Future<Either<Failure, void>> createUser({
    required String name,
    required String email,
    required String password,
  });

  Future<Either<Failure, void>> updateProfile(
    String userId, {
    String? name,
    String? phone,
  });

  Future<Either<Failure, void>> logout();

  // ── Referral & points ─────────────────────────────────────────────
  Future<Either<Failure, Map<String, dynamic>>> getReferralInfo();
  Future<Either<Failure, Map<String, dynamic>>> applyReferralCode(String code);
  Future<Either<Failure, Map<String, dynamic>>> redeemPoints();
}
