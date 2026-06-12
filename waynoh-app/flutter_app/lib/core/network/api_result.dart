// lib/core/network/api_result.dart

/// A sealed class representing the result of an API call.
/// This fulfills the requirement for a structured response (Result / Either type)
/// and forces developers to explicitly handle both Success and Failure states.
sealed class ApiResult<T> {
  const ApiResult();
}

class ApiSuccess<T> extends ApiResult<T> {
  final T data;
  const ApiSuccess(this.data);
}

class ApiFailure<T> extends ApiResult<T> {
  final String message;
  final int? statusCode;
  const ApiFailure(this.message, {this.statusCode});
}
