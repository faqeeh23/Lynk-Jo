// lib/core/data/repositories/cart_repository_impl.dart

import 'package:fpdart/fpdart.dart';
import '../../error/failures.dart';
import '../../models/cart_models.dart';
import '../../domain/repositories/cart_repository.dart';
import '../data_sources/local/cart_local_data_source.dart';

class CartRepositoryImpl implements CartRepository {
  const CartRepositoryImpl(this._local);
  final CartLocalDataSource _local;

  @override
  Future<Either<Failure, Map<String, CartStoreSection>>> loadCart() async {
    try {
      return Right(await _local.loadCart());
    } catch (e) {
      return Left(CacheFailure('خطأ في تحميل السلة: ${e.toString()}'));
    }
  }

  @override
  Future<Either<Failure, void>> saveCart(
      Map<String, CartStoreSection> storeCarts) async {
    try {
      await _local.saveCart(storeCarts);
      return const Right(null);
    } catch (e) {
      return Left(CacheFailure('خطأ في حفظ السلة: ${e.toString()}'));
    }
  }

  @override
  Future<Either<Failure, void>> clearCart() async {
    try {
      await _local.clearCart();
      return const Right(null);
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }
}
