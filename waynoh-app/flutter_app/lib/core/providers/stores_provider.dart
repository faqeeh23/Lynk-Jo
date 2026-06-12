// lib/core/providers/stores_provider.dart
// Riverpod Provider for Stores API

import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../services/stores_api.dart';
import '../services/api_client.dart';

/// Re-export for convenience
export '../services/stores_api.dart';

// ═══════════════════════════════════════════════════════════════════════
// STORES API PROVIDER
// ═══════════════════════════════════════════════════════════════════════

/// Provide StoresApi instance
final storesApiProvider = Provider<StoresApi>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  return StoresApi(apiClient);
});
