// lib/core/usecases/use_case.dart
// Base contract for all domain use-cases (interactors).

import 'package:fpdart/fpdart.dart';
import '../error/failures.dart';

/// Base interface every use-case must implement.
///
/// [T]      – the success payload type.
/// [Params] – the input parameters type (use [NoParams] for parameterless cases).
abstract interface class UseCase<T, Params> {
  Future<Either<Failure, T>> call(Params params);
}

/// Synchronous variant (for use-cases that never hit I/O).
abstract interface class SyncUseCase<T, Params> {
  Either<Failure, T> call(Params params);
}

/// Sentinel type for use-cases that require no input parameters.
final class NoParams {
  const NoParams();
}
