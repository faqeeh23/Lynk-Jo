// lib/features/admin/data/repositories/admin_repository_impl.dart

import 'dart:typed_data';
import 'package:fpdart/fpdart.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/exceptions/api_exception.dart';
import '../../../../core/models/admin_store_model.dart';
import '../../domain/repositories/admin_repository.dart';
import '../../models/store_stats.dart';
import '../data_sources/admin_remote_data_source.dart';

class AdminRepositoryImpl implements AdminRepository {
  const AdminRepositoryImpl(this._remote);
  final AdminRemoteDataSource _remote;

  @override
  Future<Either<Failure, List<StoreStats>>> getStoreStats() =>
      _wrap(() => _remote.getStoreStats());

  @override
  Future<Either<Failure, Map<String, dynamic>>> getKpi() =>
      _wrap(() => _remote.getKpi());

  @override
  Future<Either<Failure, Map<String, dynamic>>> getRevenueStats({int days = 14}) =>
      _wrap(() => _remote.getRevenueStats(days: days));

  @override
  Future<Either<Failure, List<dynamic>>> getTopProducts({int limit = 5}) =>
      _wrap(() => _remote.getTopProducts(limit: limit));

  @override
  Future<Either<Failure, List<dynamic>>> getOrderStatusDistribution() =>
      _wrap(() => _remote.getOrderStatusDistribution());

  @override
  Future<Either<Failure, List<Map<String, dynamic>>>> getAdminStores() =>
      _wrap(() => _remote.getAdminStores());

  @override
  Future<Either<Failure, Map<String, dynamic>>> createAdminStore({
    required String name, required String email, required String password, required String package,
  }) => _wrap(() => _remote.createAdminStore(name: name, email: email, password: password, package: package));

  @override
  Future<Either<Failure, Map<String, dynamic>>> updatePackage({required String storeId, required String package}) =>
      _wrap(() => _remote.updatePackage(storeId: storeId, package: package));

  @override
  Future<Either<Failure, List<AdminStore>>> getFeaturedStores() =>
      _wrap(() => _remote.getFeaturedStores());

  @override
  Future<Either<Failure, List<AdminStore>>> getAllAdminStores() =>
      _wrap(() => _remote.getAllAdminStores());

  @override
  Future<Either<Failure, void>> featureStore(String storeId, int days) =>
      _wrapVoid(() => _remote.featureStore(storeId, days));

  @override
  Future<Either<Failure, void>> unfeatureStore(String storeId) =>
      _wrapVoid(() => _remote.unfeatureStore(storeId));

  @override
  Future<Either<Failure, List<Map<String, dynamic>>>> getNotificationHistory() =>
      _wrap(() => _remote.getNotificationHistory());

  @override
  Future<Either<Failure, Map<String, dynamic>>> sendNotification(Map<String, dynamic> payload) =>
      _wrap(() => _remote.sendNotification(payload));

  @override
  Future<Either<Failure, List<dynamic>>> getSubscriptions() =>
      _wrap(() => _remote.getSubscriptions());

  @override
  Future<Either<Failure, Map<String, dynamic>>> updateSubscription(String storeId, Map<String, dynamic> data) =>
      _wrap(() => _remote.updateSubscription(storeId, data));

  @override
  Future<Either<Failure, Map<String, dynamic>>> createStoreWithMedia({
    required Map<String, dynamic> fields,
    Uint8List? logoBytes, String? logoName,
    Uint8List? bannerBytes, String? bannerName,
  }) => _wrap(() => _remote.createStoreWithMedia(
        fields: fields, logoBytes: logoBytes, logoName: logoName,
        bannerBytes: bannerBytes, bannerName: bannerName,
      ));

  @override
  Future<Either<Failure, List<Map<String, dynamic>>>> searchProducts(String query) =>
      _wrap(() => _remote.searchProducts(query));

  @override
  Future<Either<Failure, List<Map<String, dynamic>>>> searchStores(String query) =>
      _wrap(() => _remote.searchStores(query));

  @override
  Future<Either<Failure, List<Map<String, dynamic>>>> getCouponCompensations() =>
      _wrap(() => _remote.getCouponCompensations());

  @override
  Future<Either<Failure, void>> updateCouponCompensation(
          String id, Map<String, dynamic> data) =>
      _wrapVoid(() => _remote.updateCouponCompensation(id, data));

  @override
  Future<Either<Failure, List<Map<String, dynamic>>>> getSubscriptionStores() =>
      _wrap(() => _remote.getSubscriptionStores());

  @override
  Future<Either<Failure, void>> updateStoreSubscription(
          String storeId, Map<String, dynamic> data) =>
      _wrapVoid(() => _remote.updateStoreSubscription(storeId, data));

  @override
  Future<Either<Failure, List<Map<String, dynamic>>>> getAuditLog(
          {int limit = 200}) =>
      _wrap(() => _remote.getAuditLog(limit: limit));

  @override
  Future<Either<Failure, List<Map<String, dynamic>>>> getPendingStores() =>
      _wrap(() => _remote.getPendingStores());

  @override
  Future<Either<Failure, void>> approveStore(String storeId) =>
      _wrapVoid(() => _remote.approveStore(storeId));

  @override
  Future<Either<Failure, void>> rejectStore(String storeId) =>
      _wrapVoid(() => _remote.rejectStore(storeId));

  @override
  Future<Either<Failure, Map<String, dynamic>>> getStoreKpi(String storeId) =>
      _wrap(() => _remote.getStoreKpi(storeId));

  @override
  Future<Either<Failure, String>> exportData(String type) =>
      _wrap(() => _remote.exportData(type));

  Future<Either<Failure, T>> _wrap<T>(Future<T> Function() fn) async {
    try {
      return Right(await fn());
    } on ApiException catch (e) {
      if (e.statusCode == 401) return Left(UnauthorizedFailure());
      return Left(ServerFailure(e.arabicMessage, statusCode: e.statusCode));
    } catch (e) {
      return Left(UnexpectedFailure(e.toString()));
    }
  }

  Future<Either<Failure, void>> _wrapVoid(Future<void> Function() fn) async {
    try {
      await fn();
      return const Right(null);
    } on ApiException catch (e) {
      return Left(ServerFailure(e.arabicMessage, statusCode: e.statusCode));
    } catch (e) {
      return Left(UnexpectedFailure(e.toString()));
    }
  }
}
