// lib/core/providers/products_merchant_provider.dart
// Riverpod Provider for Products Merchant API

import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../services/products_merchant_api.dart';
import '../services/api_client.dart';

/// Re-export for convenience
export '../services/products_merchant_api.dart';

// ═══════════════════════════════════════════════════════════════════════
// PRODUCTS MERCHANT API PROVIDER
// ═══════════════════════════════════════════════════════════════════════

/// Provide ProductsMerchantApi instance
final productsMerchantApiProvider = Provider<ProductsMerchantApi>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  return ProductsMerchantApi(apiClient);
});
