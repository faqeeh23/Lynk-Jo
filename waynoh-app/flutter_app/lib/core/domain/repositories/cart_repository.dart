// lib/core/domain/repositories/cart_repository.dart
// Abstract contract for cart persistence (local + remote sync).

import 'package:fpdart/fpdart.dart';
import '../../error/failures.dart';
import '../../models/cart_models.dart';

abstract interface class CartRepository {
  /// Load persisted cart from local storage.
  Future<Either<Failure, Map<String, CartStoreSection>>> loadCart();

  /// Persist the entire cart to local storage.
  Future<Either<Failure, void>> saveCart(
      Map<String, CartStoreSection> storeCarts);

  /// Clear all cart data from local storage.
  Future<Either<Failure, void>> clearCart();
}
