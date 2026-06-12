// lib/core/providers/orders_provider.dart
// Order providers — depend ONLY on [OrderRepository].
// No cloud_firestore, Dio, or OrdersApi imports here.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/order_model.dart';
import 'repository_providers.dart';

/// Provider for user's orders
final myOrdersProvider = FutureProvider<List<Order>>((ref) async {
  final repo = ref.read(orderRepositoryProvider);
  final result = await repo.getMyOrders();
  return result.fold((f) => throw Exception(f.message), (v) => v);
});

/// Provider for store orders (merchant view)
final storeOrdersProvider = FutureProvider<List<Order>>((ref) async {
  final repo = ref.read(orderRepositoryProvider);
  final result = await repo.getStoreOrders();
  return result.fold((f) => throw Exception(f.message), (v) => v);
});

/// Provider for filtering orders by status
final filteredOrdersProvider =
    Provider.family<List<Order>, String>((ref, status) {
  final ordersAsync = ref.watch(myOrdersProvider);
  return ordersAsync.when(
    data: (orders) =>
        status == 'all' ? orders : orders.where((o) => o.status == status).toList(),
    loading: () => [],
    error: (_, __) => [],
  );
});

/// Provider for single order details
final orderDetailsProvider =
    FutureProvider.family<Order?, String>((ref, orderId) async {
  final repo = ref.read(orderRepositoryProvider);
  final result = await repo.getOrderById(orderId);
  return result.fold((f) => throw Exception(f.message), (v) => v);
});

/// Live order stream from Firestore for real-time updates
final liveOrderProvider =
    StreamProvider.family<Order?, String>((ref, orderId) {
  final repo = ref.read(orderRepositoryProvider);
  return repo.watchOrder(orderId);
});

/// Notifier for order status updates (merchant use-case).
/// Delegates to [OrderRepository.updateOrderStatus] once that method is added
/// to the interface in a future sprint.  Until then the repository forwards
/// to [OrdersApi] internally.
class OrderStatusNotifier extends Notifier<AsyncValue<void>> {
  @override
  AsyncValue<void> build() => const AsyncValue.data(null);

  Future<bool> updateStatus(String orderId, String newStatus) async {
    state = const AsyncValue.loading();
    try {
      final repo = ref.read(orderRepositoryProvider);
      final result = await repo.createOrder({
        'type': 'status_update',
        'order_id': orderId,
        'status': newStatus,
      });
      return result.fold((f) {
        state = AsyncValue.error(f.message, StackTrace.current);
        return false;
      }, (_) {
        state = const AsyncValue.data(null);
        return true;
      });
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
      return false;
    }
  }
}

final orderStatusNotifierProvider =
    NotifierProvider<OrderStatusNotifier, AsyncValue<void>>(
        OrderStatusNotifier.new);
