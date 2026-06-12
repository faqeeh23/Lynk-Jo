// lib/features/auth/domain/usecases/sign_out_use_case.dart

import 'package:fpdart/fpdart.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/usecases/use_case.dart';
import '../repositories/auth_repository.dart';

class SignOutUseCase implements UseCase<void, NoParams> {
  const SignOutUseCase(this._repository);
  final AuthRepository _repository;

  @override
  Future<Either<Failure, void>> call(NoParams params) =>
      _repository.signOut();
}

class DeleteAccountUseCase implements UseCase<void, String> {
  const DeleteAccountUseCase(this._repository);
  final AuthRepository _repository;

  @override
  Future<Either<Failure, void>> call(String userId) =>
      _repository.deleteAccount(userId);
}

class SendPasswordResetUseCase implements UseCase<void, String> {
  const SendPasswordResetUseCase(this._repository);
  final AuthRepository _repository;

  @override
  Future<Either<Failure, void>> call(String email) =>
      _repository.sendPasswordReset(email);
}
