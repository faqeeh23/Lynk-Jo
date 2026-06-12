// lib/core/providers/network_providers.dart
// Riverpod DI wiring for the network layer.
//
// This file is the bridge between Riverpod state and the pure Dart network
// stack.  Screens and other providers import [apiClientProvider] from
// api_client.dart (unchanged); this file wires the supporting helpers.

export '../services/api_client.dart' show apiClientProvider;

// The tokenProviderFacadeProvider is defined here as a helper so other
// modules can build custom ApiClient instances with the same token logic.

import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../network/token_provider.dart';
import 'token_cache_provider.dart';

/// A [TokenProvider] facade that reads Riverpod token state.
///
/// Consumers that need a standalone [TokenProvider] (e.g., for background
/// Isolates or integration tests) can inject this directly.
final tokenProviderFacadeProvider = Provider<TokenProvider>((ref) {
  return TokenProvider(
    getToken: () async => ref.read(tokenCacheProvider),
    refreshToken: () => ref.read(tokenCacheProvider.notifier).refreshToken(),
  );
});
