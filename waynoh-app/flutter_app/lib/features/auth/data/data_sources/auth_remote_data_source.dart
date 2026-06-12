// lib/features/auth/data/data_sources/auth_remote_data_source.dart
// Handles all raw Firebase Auth + REST API calls for authentication.
// This is the ONLY layer allowed to import firebase_auth, google_sign_in,
// sign_in_with_apple, or UserApi.

import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'package:crypto/crypto.dart';
import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart' as gsi;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';
import '../../../../core/models/user_model.dart';
import '../../../../core/services/user_api.dart';

abstract interface class AuthRemoteDataSource {
  Future<void> signInWithEmail(String email, String password);
  Future<void> signInWithGoogle();
  Future<void> signInWithApple();
  Future<void> signInAsGuest();
  Future<void> signUp({required String name, required String email, required String password, String? city});
  Future<void> signOut();
  Future<void> deleteAccount(String userId);
  Future<void> sendPasswordReset(String email);
  Future<User?> getUserProfile(String uid);
  Future<void> syncUser({required String uid, required String name, required String email});
  Future<void> createUser({required String name, required String email, required String password});
  Future<void> updateProfile(String userId, {String? name, String? phone});
  Future<void> logout();
  Future<void> forgotPasswordSendCode(String email);
  Future<void> verifyResetCode(String email, String code);
  Future<void> resetPasswordWithCode(String email, String code, String newPassword);
  Future<void> sendVerificationCode(String email);
  Future<void> verifyEmailCode(String email, String code);
  Future<Map<String, dynamic>> getReferralInfo();
  Future<Map<String, dynamic>> applyReferralCode(String code);
  Future<Map<String, dynamic>> redeemPoints();
}

class AuthRemoteDataSourceImpl implements AuthRemoteDataSource {
  AuthRemoteDataSourceImpl({
    required fb.FirebaseAuth firebaseAuth,
    required gsi.GoogleSignIn googleSignIn,
    required UserApi userApi,
  })  : _auth = firebaseAuth,
        _googleSignIn = googleSignIn,
        _userApi = userApi;

  final fb.FirebaseAuth _auth;
  final gsi.GoogleSignIn _googleSignIn;
  final UserApi _userApi;

  @override
  Future<void> signInWithEmail(String email, String password) async {
    await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
  }

  @override
  Future<void> signInWithGoogle() async {
    // Do not call signOut() here: on Android (Credential Manager) it clears the
    // account picker flow and can leave Firebase without a session while still
    // showing "signed out" in Play Services logs.
    final googleUser = await _googleSignIn.authenticate();
    final googleAuth = googleUser.authentication;

    if (googleAuth.idToken == null) {
      throw Exception(
          'Google Sign-In: idToken is null. In Firebase Console add Android app '
          'com.waynoh.app with your debug SHA-1 (Android Studio: Gradle signingReport), '
          'enable Google provider, and download google-services.json.');
    }

    String? accessToken;
    try {
      final authz = await googleUser.authorizationClient.authorizationForScopes(
        const ['email', 'profile', 'openid'],
      );
      accessToken = authz?.accessToken;
    } catch (_) {}

    final credential = fb.GoogleAuthProvider.credential(
      idToken: googleAuth.idToken,
      accessToken: accessToken,
    );
    await _auth.signInWithCredential(credential);
    await _auth.currentUser?.getIdToken(true);
    if (kDebugMode) {
      debugPrint('Google Sign-In: Firebase session OK (uid=${_auth.currentUser?.uid})');
    }
  }

  @override
  Future<void> signInWithApple() async {
    final rawNonce = _generateNonce();
    final nonce = _sha256ofString(rawNonce);

    final appleCredential = await SignInWithApple.getAppleIDCredential(
      scopes: [
        AppleIDAuthorizationScopes.email,
        AppleIDAuthorizationScopes.fullName,
      ],
      nonce: nonce,
    );

    final identityToken = appleCredential.identityToken;
    if (identityToken == null) throw Exception('Apple Sign-In: idToken is null.');

    final String userIdentifier = appleCredential.userIdentifier ?? '';
    String? firstName = appleCredential.givenName;
    String? lastName = appleCredential.familyName;
    String? email = appleCredential.email;

    final prefs = await SharedPreferences.getInstance();
    if (firstName != null || lastName != null || email != null) {
      if (firstName != null) await prefs.setString('apple_first_name_$userIdentifier', firstName);
      if (lastName != null) await prefs.setString('apple_last_name_$userIdentifier', lastName);
      if (email != null) await prefs.setString('apple_email_$userIdentifier', email);
    } else {
      firstName = prefs.getString('apple_first_name_$userIdentifier');
      lastName = prefs.getString('apple_last_name_$userIdentifier');
      email = prefs.getString('apple_email_$userIdentifier');
    }

    final String fullName =
        [firstName, lastName].where((s) => s != null && s.isNotEmpty).join(' ');

    // Firebase expects Apple's authorizationCode as accessToken; omitting it often
    // yields [invalid-credential] / "Invalid OAuth response from apple.com".
    final fb.OAuthCredential credential =
        fb.OAuthProvider('apple.com').credential(
      idToken: identityToken,
      rawNonce: rawNonce,
      accessToken: appleCredential.authorizationCode,
    );

    final userCredential = await _auth.signInWithCredential(credential);
    final fbUser = userCredential.user;
    if (fbUser != null &&
        fullName.isNotEmpty &&
        (fbUser.displayName == null || fbUser.displayName!.isEmpty)) {
      await fbUser.updateDisplayName(fullName);
    }
  }

  @override
  Future<void> signInAsGuest() async {
    await _auth.signInAnonymously();
  }

  @override
  Future<void> signUp({
    required String name,
    required String email,
    required String password,
    String? city,
  }) async {
    final credential = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    await credential.user?.updateDisplayName(name);
    await _userApi.createUser(name: name, email: email.trim(), password: password);
  }

  @override
  Future<void> signOut() async {
    try {
      await _googleSignIn.disconnect();
    } catch (_) {}
    await _auth.signOut();
  }

  @override
  Future<void> deleteAccount(String userId) async {
    await _userApi.deleteAccount(userId);
    try {
      await _googleSignIn.disconnect();
    } catch (_) {}
    await _auth.signOut();
  }

  @override
  Future<void> sendPasswordReset(String email) async {
    await _auth.sendPasswordResetEmail(email: email.trim());
  }

  @override
  Future<User?> getUserProfile(String uid) async {
    return _userApi.getUserProfile(uid);
  }

  @override
  Future<void> syncUser({
    required String uid,
    required String name,
    required String email,
  }) async {
    await _userApi.syncUser(uid: uid, name: name, email: email);
  }

  @override
  Future<void> createUser({
    required String name,
    required String email,
    required String password,
  }) async {
    await _userApi.createUser(name: name, email: email, password: password);
  }

  @override
  Future<void> updateProfile(String userId, {String? name, String? phone}) async {
    await _userApi.updateProfile(userId, name: name, phone: phone);
  }

  @override
  Future<void> logout() async {
    await _userApi.logout();
    try {
      await _googleSignIn.disconnect();
    } catch (_) {}
    await _auth.signOut();
  }

  @override
  Future<void> forgotPasswordSendCode(String email) =>
      _userApi.forgotPasswordSendCode(email);

  @override
  Future<void> verifyResetCode(String email, String code) =>
      _userApi.verifyResetCode(email, code);

  @override
  Future<void> resetPasswordWithCode(
          String email, String code, String newPassword) =>
      _userApi.resetPasswordWithCode(email, code, newPassword);

  @override
  Future<void> sendVerificationCode(String email) =>
      _userApi.sendVerificationCode(email);

  @override
  Future<void> verifyEmailCode(String email, String code) =>
      _userApi.verifyEmailCode(email, code);

  @override
  Future<Map<String, dynamic>> getReferralInfo() => _userApi.getReferralInfo();

  @override
  Future<Map<String, dynamic>> applyReferralCode(String code) =>
      _userApi.applyReferralCode(code);

  @override
  Future<Map<String, dynamic>> redeemPoints() => _userApi.redeemPoints();

  // ── Private helpers ──────────────────────────────────────────────────

  String _generateNonce([int length = 32]) {
    const charset =
        '0123456789ABCDEFGHIJKLMNOPQRSTUVXYZabcdefghijklmnopqrstuvwxyz-._';
    final random = math.Random.secure();
    return List.generate(
        length, (_) => charset[random.nextInt(charset.length)]).join();
  }

  String _sha256ofString(String input) {
    final bytes = utf8.encode(input);
    final digest = sha256.convert(bytes);
    return digest.toString();
  }
}
