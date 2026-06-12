import 'package:dio/dio.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../../../core/exceptions/api_exception.dart';
import '../../../core/providers/api_providers.dart';
import '../../../core/services/api_client.dart';
import '../models/inventory.dart';

class InventoryApi {
  final ApiClient _api;

  InventoryApi(this._api);

  /// Update product inventory
  Future<Map<String, dynamic>> updateInventory(InventoryUpdate update) async {
    try {
      final response = await _api.put(
        '/products/${update.productId}/inventory',
        data: update.toJson(),
      );

      return response.data as Map<String, dynamic>;
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  /// Get low stock products for a store
  Future<List<Map<String, dynamic>>> getLowStockProducts({
    required String storeId,
    int threshold = 5,
  }) async {
    try {
      final response = await _api.get(
        '/products/low-stock',
        queryParameters: {
          'store_id': storeId,
          'threshold': threshold,
        },
      );

      if (response.data['success'] == true) {
        return List<Map<String, dynamic>>.from(response.data['products'] ?? []);
      }

      return [];
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  /// Quick inventory adjustments
  Future<Map<String, dynamic>> quickAdjust(
    String productId,
    int amount,
    InventoryAction action,
  ) async {
    final update = InventoryUpdate(
      productId: productId,
      quantity: amount.abs(),
      action: action,
    );

    return await updateInventory(update);
  }

  /// Set exact stock quantity
  Future<Map<String, dynamic>> setStock(String productId, int quantity) async {
    return await quickAdjust(productId, quantity, InventoryAction.set);
  }

  /// Add to stock
  Future<Map<String, dynamic>> addStock(String productId, int quantity) async {
    return await quickAdjust(productId, quantity, InventoryAction.add);
  }

  /// Subtract from stock
  Future<Map<String, dynamic>> subtractStock(
      String productId, int quantity) async {
    return await quickAdjust(productId, quantity, InventoryAction.subtract);
  }
}

/// Riverpod provider for InventoryApi
final inventoryApiProvider = Provider<InventoryApi>((ref) {
  return InventoryApi(ref.read(apiClientProvider));
});
