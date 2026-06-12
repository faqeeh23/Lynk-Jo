// lib/features/auth/domain/usecases/sign_in_use_case.dart

import 'package:fpdart/fpdart.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/usecases/use_case.dart';
import '../repositories/auth_repository.dart';

class SignInParams {
  const SignInParams({required this.email, required this.password});
  final String email;
  final String password;
}

class SignInWithEmailUseCase implements UseCase<void, SignInParams> {
  const SignInWithEmailUseCase(this._repository);
  final AuthRepository _repository;

  @override
  Future<Either<Failure, void>> call(SignInParams params) =>
      _repository.signInWithEmail(params.email, params.password);
}

class SignInWithGoogleUseCase implements UseCase<void, NoParams> {
  const SignInWithGoogleUseCase(this._repository);
  final AuthRepository _repository;

  @override
  Future<Either<Failure, void>> call(NoParams params) =>
      _repository.signInWithGoogle();
}

class SignInWithAppleUseCase implements UseCase<void, NoParams> {
  const SignInWithAppleUseCase(this._repository);
  final AuthRepository _repository;

  @override
  Future<Either<Failure, void>> call(NoParams params) =>
      _repository.signInWithApple();
}

class SignInAsGuestUseCase implements UseCase<void, NoParams> {
  const SignInAsGuestUseCase(this._repository);
  final AuthRepository _repository;

  @override
  Future<Either<Failure, void>> call(NoParams params) =>
      _repository.signInAsGuest();
}
