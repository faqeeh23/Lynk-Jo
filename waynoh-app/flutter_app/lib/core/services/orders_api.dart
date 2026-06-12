import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import '../models/order_model.dart';
import 'api_client.dart';

class OrdersApi {
  final ApiClient _client;

  OrdersApi(this._client);

  /// Create a new order
  ///
  /// POST /orders
  /// Rate limit: 5/minute
  Future<Map<String, dynamic>> createOrder({
    required String shopId,
    required List<OrderItem> items,
    required double totalPrice,
    required ShippingDetails shippingDetails,
    String? notes,
    String? idempotencyKey,
    String? couponCode,
    double? discountAmount,
  }) async {
    try {
      final response = await _client.post(
        '/orders',
        data: {
          'shop_id': shopId,
          'items': items.map((item) => item.toJson()).toList(),
          'total_price': totalPrice,
          'shipping_details': shippingDetails.toJson(),
          if (notes != null && notes.isNotEmpty) 'notes': notes,
          if (couponCode != null && couponCode.isNotEmpty)
            'coupon_code': couponCode,
          if (discountAmount != null && discountAmount > 0)
            'discount_amount': discountAmount,
        },
        options: idempotencyKey != null
            ? Options(headers: {'X-Idempotency-Key': idempotencyKey})
            : null,
      );

      return response.data as Map<String, dynamic>;
    } on DioException catch (e) {
      debugPrint('CREATE ORDER ERROR: ${e.response?.statusCode}');

      String errorMsg = 'حدث خطأ في إنشاء الطلب';

      if (e.response?.data != null) {
        final data = e.response?.data;
        if (data is Map) {
          final errorMap = Map<String, dynamic>.from(data);
          return errorMap;
        } else if (data is String) {
          errorMsg = data;
        }
      }

      return {
        'success': false,
        'detail': errorMsg,
        'message': errorMsg,
      };
    } catch (e) {
      debugPrint('CREATE ORDER UNKNOWN ERROR: $e');
      return {
        'success': false,
        'detail': 'حدث خطأ غير متوقع: $e',
        'message': 'حدث خطأ غير متوقع',
      };
    }
  }

  /// Get current user's orders
  ///
  /// GET /orders/my
  Future<List<Order>> getMyOrders() async {
    try {
      final response = await _client.get('/orders/my');
      final data = response.data as Map<String, dynamic>;

      if (data['success'] == true && data['orders'] != null) {
        final ordersList = data['orders'] as List;
        return ordersList
            .map((orderData) =>
                Order.fromJson(orderData as Map<String, dynamic>))
            .toList();
      }

      return [];
    } catch (e) {
      debugPrint('GET ORDERS ERROR: $e');
      return [];
    }
  }

  /// Get store orders (for merchants)
  ///
  /// GET /orders/store
  Future<List<Order>> getStoreOrders() async {
    try {
      final response = await _client.get('/orders/store');
      final data = response.data as Map<String, dynamic>;

      if (data['success'] == true && data['orders'] != null) {
        final ordersList = data['orders'] as List;
        return ordersList
            .map((orderData) =>
                Order.fromJson(orderData as Map<String, dynamic>))
            .toList();
      }

      return [];
    } catch (e) {
      debugPrint('GET STORE ORDERS ERROR: $e');
      return [];
    }
  }

  /// Update order status (merchant/admin only)
  ///
  /// PATCH /orders/{order_id}/status
  Future<bool> updateOrderStatus({
    required String orderId,
    required String status,
  }) async {
    try {
      final response = await _client.patch('/orders/$orderId/status', data: {
        'status': status,
      });

      final data = response.data as Map<String, dynamic>;
      return data['success'] == true;
    } catch (e) {
      return false;
    }
  }

  /// Get single order details
  Future<Order?> getOrderById(String orderId) async {
    try {
      final response = await _client.get('/orders/$orderId');
      final data = response.data as Map<String, dynamic>;

      if (data['success'] == true && data['order'] != null) {
        return Order.fromJson(data['order'] as Map<String, dynamic>);
      }

      return null;
    } catch (e) {
      debugPrint('GET ORDER BY ID ERROR: $e');
      return null;
    }
  }

  /// Cancel an order
  Future<Map<String, dynamic>> cancelOrder(
    String orderId,
    String reason,
  ) async {
    try {
      final response = await _client.post(
        '/orders/$orderId/cancel',
        data: {'reason': reason},
      );

      return response.data as Map<String, dynamic>;
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }
}
