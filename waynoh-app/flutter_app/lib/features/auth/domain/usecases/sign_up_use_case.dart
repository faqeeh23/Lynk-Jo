// lib/features/auth/domain/usecases/sign_up_use_case.dart

import 'package:fpdart/fpdart.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/usecases/use_case.dart';
import '../repositories/auth_repository.dart';

class SignUpParams {
  const SignUpParams({
    required this.name,
    required this.email,
    required this.password,
    this.city,
  });
  final String name;
  final String email;
  final String password;
  final String? city;
}

class SignUpUseCase implements UseCase<void, SignUpParams> {
  const SignUpUseCase(this._repository);
  final AuthRepository _repository;

  @override
  Future<Either<Failure, void>> call(SignUpParams params) =>
      _repository.signUp(
        name: params.name,
        email: params.email,
        password: params.password,
        city: params.city,
      );
}
