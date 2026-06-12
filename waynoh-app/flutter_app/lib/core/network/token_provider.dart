// lib/core/network/token_provider.dart
// Functional interface that bridges Riverpod token state to the pure
// network layer without coupling ApiClient to the DI framework.

/// Returns the currently cached Firebase ID token, or null if signed out.
typedef TokenGetter = Future<String?> Function();

/// Forces a token refresh (called on 401) and returns the new token.
typedef TokenRefresher = Future<String?> Function();

/// Value object injected into [ApiClient] and [AuthInterceptor].
///
/// By accepting plain Dart functions instead of a Riverpod [Ref],
/// the entire networking stack becomes framework-agnostic and unit-testable.
class TokenProvider {
  const TokenProvider({
    required this.getToken,
    required this.refreshToken,
  });

  final TokenGetter getToken;
  final TokenRefresher refreshToken;
}
