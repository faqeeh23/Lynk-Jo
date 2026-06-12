// lib/features/auth/domain/usecases/get_current_user_use_case.dart

import 'package:fpdart/fpdart.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/models/user_model.dart';
import '../../../../core/usecases/use_case.dart';
import '../repositories/auth_repository.dart';

class GetUserProfileUseCase implements UseCase<User?, String> {
  const GetUserProfileUseCase(this._repository);
  final AuthRepository _repository;

  @override
  Future<Either<Failure, User?>> call(String uid) =>
      _repository.getUserProfile(uid);
}

class UpdateProfileParams {
  const UpdateProfileParams({
    required this.userId,
    this.name,
    this.phone,
  });
  final String userId;
  final String? name;
  final String? phone;
}

class UpdateProfileUseCase implements UseCase<void, UpdateProfileParams> {
  const UpdateProfileUseCase(this._repository);
  final AuthRepository _repository;

  @override
  Future<Either<Failure, void>> call(UpdateProfileParams params) =>
      _repository.updateProfile(
        params.userId,
        name: params.name,
        phone: params.phone,
      );
}
