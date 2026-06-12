// lib/core/data/repositories/order_repository_impl.dart

import 'package:fpdart/fpdart.dart' hide Order;
import '../../error/failures.dart';
import '../../exceptions/api_exception.dart';
import '../../models/order_model.dart';
import '../../domain/repositories/order_repository.dart';
import '../data_sources/remote/order_remote_data_source.dart';

class OrderRepositoryImpl implements OrderRepository {
  const OrderRepositoryImpl(this._remote);
  final OrderRemoteDataSource _remote;

  @override
  Future<Either<Failure, List<Order>>> getMyOrders() =>
      _wrap(() => _remote.getMyOrders());

  @override
  Future<Either<Failure, List<Order>>> getStoreOrders() =>
      _wrap(() => _remote.getStoreOrders());

  @override
  Future<Either<Failure, Order?>> getOrderById(String orderId) =>
      _wrap(() => _remote.getOrderById(orderId));

  @override
  Stream<Order?> watchOrder(String orderId) => _remote.watchOrder(orderId);

  @override
  Future<Either<Failure, Map<String, dynamic>>> createOrder(
      Map<String, dynamic> orderData) =>
      _wrap(() => _remote.createOrder(orderData));

  @override
  Future<Either<Failure, void>> cancelOrder(String orderId) =>
      _wrap(() async {
        await _remote.cancelOrder(orderId);
      });

  Future<Either<Failure, T>> _wrap<T>(Future<T> Function() fn) async {
    try {
      return Right(await fn());
    } on ApiException catch (e) {
      if (e.statusCode == 401) return Left(AuthFailure());
      if (e.statusCode == 404) return Left(NotFoundFailure(e.arabicMessage));
      return Left(ServerFailure(e.arabicMessage, statusCode: e.statusCode));
    } catch (e) {
      return Left(UnexpectedFailure(e.toString()));
    }
  }
}
