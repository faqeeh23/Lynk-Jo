// lib/features/auth/presentation/providers/auth_repository_provider.dart
// Riverpod DI wiring for the auth domain/data layers.

import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'package:google_sign_in/google_sign_in.dart' as gsi;
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../../domain/repositories/auth_repository.dart';
import '../../data/data_sources/auth_remote_data_source.dart';
import '../../data/repositories/auth_repository_impl.dart';
import '../../../../core/providers/api_providers.dart';

final _firebaseAuthInstanceProvider = Provider<fb.FirebaseAuth>((ref) {
  return fb.FirebaseAuth.instance;
});

final _googleSignInInstanceProvider = Provider<gsi.GoogleSignIn>((ref) {
  return gsi.GoogleSignIn.instance;
});

final authRemoteDataSourceProvider =
    Provider<AuthRemoteDataSource>((ref) {
  return AuthRemoteDataSourceImpl(
    firebaseAuth: ref.read(_firebaseAuthInstanceProvider),
    googleSignIn: ref.read(_googleSignInInstanceProvider),
    userApi: ref.read(userApiProvider),
  );
});

/// Canonical [AuthRepository] provider.  Bind to the Riverpod scope so
/// all [AuthNotifier] instances get the same implementation.
final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepositoryImpl(ref.read(authRemoteDataSourceProvider));
});
