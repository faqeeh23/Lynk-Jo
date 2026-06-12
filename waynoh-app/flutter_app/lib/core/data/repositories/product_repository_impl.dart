// lib/core/data/repositories/product_repository_impl.dart
// Translates data-source calls + raw exceptions into domain Failures.

import 'package:fpdart/fpdart.dart';
import '../../error/failures.dart';
import '../../exceptions/api_exception.dart';
import '../../models/product_model.dart';
import '../../models/category_model.dart';
import '../../domain/repositories/product_repository.dart';
import '../data_sources/remote/product_remote_data_source.dart';

class ProductRepositoryImpl implements ProductRepository {
  const ProductRepositoryImpl(this._remote);
  final ProductRemoteDataSource _remote;

  @override
  Future<Either<Failure, List<Product>>> getProducts({
    int? limit,
    int? offset,
    String? category,
    String? storeId,
    Map<String, dynamic>? filters,
  }) =>
      _wrap(() => _remote.getProducts(
            limit: limit,
            offset: offset,
            category: category,
            storeId: storeId,
            filters: filters,
          ));

  @override
  Future<Either<Failure, Product>> getProductById(String id) =>
      _wrap(() => _remote.getProductById(id));

  @override
  Future<Either<Failure, Product>> getProductByCode(String code) =>
      _wrap(() => _remote.getProductByCode(code));

  @override
  Future<Either<Failure, List<Product>>> searchProducts({
    required String query,
    Map<String, dynamic>? filters,
  }) =>
      _wrap(() => _remote.searchProducts(query: query, filters: filters));

  @override
  Future<Either<Failure, List<Product>>> getTrendingProducts(
          {int limit = 10}) =>
      _wrap(() => _remote.getTrendingProducts(limit: limit));

  @override
  Future<Either<Failure, List<Product>>> getNewArrivals({int limit = 10}) =>
      _wrap(() => _remote.getNewArrivals(limit: limit));

  @override
  Future<Either<Failure, List<Product>>> getFlashSales({int limit = 10}) =>
      _wrap(() => _remote.getFlashSales(limit: limit));

  @override
  Future<Either<Failure, List<Product>>> getSimilarProducts(
    String productId, {
    int limit = 5,
  }) =>
      _wrap(() => _remote.getSimilarProducts(productId, limit: limit));

  @override
  Future<Either<Failure, List<Product>>> getCompleteTheLook(
    String productId, {
    int limit = 4,
  }) =>
      _wrap(() => _remote.getCompleteTheLook(productId, limit: limit));

  @override
  Future<Either<Failure, bool>> getNotifyMeStatus(String productId) =>
      _wrap(() => _remote.getNotifyMeStatus(productId));

  @override
  Future<Either<Failure, void>> subscribeNotifyMe(String productId) =>
      _wrap(() => _remote.subscribeNotifyMe(productId));

  @override
  Future<Either<Failure, void>> unsubscribeNotifyMe(String productId) =>
      _wrap(() => _remote.unsubscribeNotifyMe(productId));

  @override
  Future<Either<Failure, List<Map<String, String>>>> getSuggestions(
          String query, {int limit = 5}) =>
      _wrap(() => _remote.getSuggestions(query, limit: limit));

  Future<Either<Failure, T>> _wrap<T>(Future<T> Function() fn) async {
    try {
      return Right(await fn());
    } on ApiException catch (e) {
      if (e.statusCode == 404) return Left(NotFoundFailure(e.arabicMessage));
      if (e.statusCode == 401) return Left(AuthFailure());
      return Left(ServerFailure(e.arabicMessage, statusCode: e.statusCode));
    } catch (e) {
      return Left(UnexpectedFailure(e.toString()));
    }
  }
}

class CategoryRepositoryImpl implements CategoryRepository {
  const CategoryRepositoryImpl(this._remote);
  final CategoryRemoteDataSource _remote;

  @override
  Future<Either<Failure, List<Category>>> getCategories() =>
      _wrap(() => _remote.getCategories());

  @override
  Future<Either<Failure, List<Category>>> getMainCategories() =>
      _wrap(() => _remote.getMainCategories());

  @override
  Future<Either<Failure, List<Category>>> getSubCategories(String parentId) =>
      _wrap(() => _remote.getSubCategories(parentId));

  Future<Either<Failure, T>> _wrap<T>(Future<T> Function() fn) async {
    try {
      return Right(await fn());
    } on ApiException catch (e) {
      return Left(ServerFailure(e.arabicMessage, statusCode: e.statusCode));
    } catch (e) {
      return Left(UnexpectedFailure(e.toString()));
    }
  }
}
