// lib/core/services/delivery_fees_service.dart
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../models/shop_delivery_fees.dart';
import '../providers/api_providers.dart';
import 'api_client.dart';

class DeliveryFeesService {
  final ApiClient _api;

  DeliveryFeesService(this._api);

  // Get delivery fees for a shop
  Future<ShopDeliveryFees> getShopDeliveryFees(String shopId) async {
    try {
      final response = await _api.get('/stores/$shopId/delivery-fees');
      final data = response.data;
      if (data['success'] == true && data['delivery_fees'] != null) {
        return ShopDeliveryFees.fromJson(data['delivery_fees']);
      }
      return ShopDeliveryFees(shopId: shopId, fees: {}, defaultFee: 3.0);
    } catch (e) {
      // Return default if not found
      return ShopDeliveryFees(
        shopId: shopId,
        fees: {},
        defaultFee: 3.0,
      );
    }
  }

  // Update delivery fees (merchant only)
  Future<void> updateDeliveryFees(ShopDeliveryFees deliveryFees) async {
    await _api.put(
      '/stores/${deliveryFees.shopId}/delivery-fees',
      data: deliveryFees.toJson(),
    );
  }
}

/// Provider for DeliveryFeesService
final deliveryFeesServiceProvider = Provider<DeliveryFeesService>((ref) {
  return DeliveryFeesService(ref.read(apiClientProvider));
});
