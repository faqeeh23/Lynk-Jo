import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../services/api_client.dart';
export '../services/api_client.dart';
import '../services/products_api.dart';
import '../services/stores_api.dart';
import '../services/favorites_api.dart';
import '../services/user_api.dart';
import '../services/orders_api.dart';
import '../services/addresses_api.dart';
import '../services/chat_api.dart';
import '../services/coupons_api.dart';
import '../services/merchant_stats_api.dart';
import '../services/support_api.dart';

// ═══════════════════════════════════════════════════════════════════════
// SERVICE PROVIDERS
// ═══════════════════════════════════════════════════════════════════════
//
// Note: apiClientProvider is defined in api_client.dart and re-used here.

final productsApiProvider = Provider<ProductsApi>((ref) {
  final client = ref.watch(apiClientProvider);
  return ProductsApi(client);
});

final storesApiProvider = Provider<StoresApi>((ref) {
  final client = ref.watch(apiClientProvider);
  return StoresApi(client);
});

final favoritesApiProvider = Provider<FavoritesApi>((ref) {
  final client = ref.watch(apiClientProvider);
  return FavoritesApi(client);
});

final userApiProvider = Provider<UserApi>((ref) {
  final client = ref.watch(apiClientProvider);
  return UserApi(client);
});

final ordersApiProvider = Provider<OrdersApi>((ref) {
  final client = ref.watch(apiClientProvider);
  return OrdersApi(client);
});

final addressesApiProvider = Provider<AddressesApi>((ref) {
  final client = ref.watch(apiClientProvider);
  return AddressesApi(client);
});

final chatApiProvider = Provider<ChatApi>((ref) {
  final client = ref.watch(apiClientProvider);
  return ChatApi(client);
});

final couponsApiProvider = Provider<CouponsApi>((ref) {
  final client = ref.watch(apiClientProvider);
  return CouponsApi(client);
});

final merchantStatsApiProvider = Provider<MerchantStatsApi>((ref) {
  final client = ref.watch(apiClientProvider);
  return MerchantStatsApi(client);
});

final supportApiProvider = Provider<SupportApi>((ref) {
  final client = ref.watch(apiClientProvider);
  return SupportApi(client);
});
