// lib/core/data/data_sources/remote/order_remote_data_source.dart
// Handles REST API + Firestore streaming for order data.

import 'package:cloud_firestore/cloud_firestore.dart' hide Order;
import '../../../models/order_model.dart';
import '../../../services/orders_api.dart';

abstract interface class OrderRemoteDataSource {
  Future<List<Order>> getMyOrders();
  Future<List<Order>> getStoreOrders();
  Future<Order?> getOrderById(String orderId);
  Stream<Order?> watchOrder(String orderId);
  Future<Map<String, dynamic>> createOrder(Map<String, dynamic> orderData);
  Future<void> cancelOrder(String orderId);
}

class OrderRemoteDataSourceImpl implements OrderRemoteDataSource {
  const OrderRemoteDataSourceImpl({
    required OrdersApi ordersApi,
    required FirebaseFirestore firestore,
  })  : _api = ordersApi,
        _firestore = firestore;

  final OrdersApi _api;
  final FirebaseFirestore _firestore;

  @override
  Future<List<Order>> getMyOrders() => _api.getMyOrders();

  @override
  Future<List<Order>> getStoreOrders() => _api.getStoreOrders();

  @override
  Future<Order?> getOrderById(String orderId) => _api.getOrderById(orderId);

  @override
  Stream<Order?> watchOrder(String orderId) {
    return _firestore
        .collection('orders')
        .doc(orderId)
        .snapshots()
        .map((snapshot) {
      if (!snapshot.exists) return null;
      final data = Map<String, dynamic>.from(snapshot.data()!);
      data['id'] = snapshot.id;
      // Normalise Timestamps → ISO strings
      for (final key in ['created_at', 'updated_at']) {
        if (data[key] is Timestamp) {
          data[key] = (data[key] as Timestamp).toDate().toIso8601String();
        }
      }
      return Order.fromJson(data);
    });
  }

  @override
  Future<Map<String, dynamic>> createOrder(
      Map<String, dynamic> orderData) async {
    final rawItems =
        (orderData['items'] as List?)?.cast<Map<String, dynamic>>() ?? [];
    final items = rawItems
        .map((j) => OrderItem(
              productId: j['product_id']?.toString() ?? '',
              name: j['name']?.toString() ?? '',
              price: (j['price'] ?? 0).toDouble(),
              quantity: (j['quantity'] ?? 1) as int,
              color: j['color']?.toString(),
              size: j['size']?.toString(),
              image: j['image']?.toString(),
            ))
        .toList();

    final shipping = orderData['shipping_details'] as Map<String, dynamic>?;
    final shippingDetails = shipping != null
        ? ShippingDetails(
            fullName: shipping['full_name']?.toString() ?? '',
            phoneNumber: shipping['phone_number']?.toString() ?? '',
            governorate: shipping['governorate']?.toString() ?? '',
            detailedAddress: shipping['detailed_address']?.toString() ?? '',
          )
        : ShippingDetails(
            fullName: '',
            phoneNumber: '',
            governorate: '',
            detailedAddress: '',
          );

    return await _api.createOrder(
      shopId: orderData['shop_id']?.toString() ??
          orderData['store_id']?.toString() ??
          '',
      items: items,
      totalPrice: (orderData['total_price'] ?? 0).toDouble(),
      shippingDetails: shippingDetails,
      notes: orderData['notes']?.toString(),
      idempotencyKey: orderData['idempotency_key']?.toString(),
      couponCode: orderData['coupon_code']?.toString(),
      discountAmount: orderData['discount_amount'] != null
          ? (orderData['discount_amount'] as num).toDouble()
          : null,
    );
  }

  @override
  Future<void> cancelOrder(String orderId) async {
    await _api.cancelOrder(orderId, '');
  }
}
