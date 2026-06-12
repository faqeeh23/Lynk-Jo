// lib/core/providers/users_provider.dart
// Riverpod Provider for Users API

import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../services/users_api.dart';
import '../services/api_client.dart';

/// Re-export for convenience
export '../services/users_api.dart';

// ═══════════════════════════════════════════════════════════════════════
// USERS API PROVIDER
// ═══════════════════════════════════════════════════════════════════════

/// Provide UsersApi instance
final usersApiProvider = Provider<UsersApi>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  return UsersApi(apiClient);
});
