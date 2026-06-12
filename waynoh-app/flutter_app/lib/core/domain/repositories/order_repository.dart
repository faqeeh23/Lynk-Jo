// lib/core/domain/repositories/order_repository.dart
// Abstract contract for order operations.

import 'package:fpdart/fpdart.dart' hide Order;
import '../../error/failures.dart';
import '../../models/order_model.dart';

abstract interface class OrderRepository {
  Future<Either<Failure, List<Order>>> getMyOrders();

  Future<Either<Failure, List<Order>>> getStoreOrders();

  Future<Either<Failure, Order?>> getOrderById(String orderId);

  /// Real-time order updates stream (Firestore).
  Stream<Order?> watchOrder(String orderId);

  Future<Either<Failure, Map<String, dynamic>>> createOrder(
      Map<String, dynamic> orderData);

  Future<Either<Failure, void>> cancelOrder(String orderId);
}
