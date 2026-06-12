// lib/core/domain/repositories/product_repository.dart
// Abstract contract for product data operations.
// Zero dependencies on Dio, Firebase, or any infrastructure library.

import 'package:fpdart/fpdart.dart';
import '../../error/failures.dart';
import '../../models/product_model.dart';
import '../../models/category_model.dart';

abstract interface class ProductRepository {
  Future<Either<Failure, List<Product>>> getProducts({
    int? limit,
    int? offset,
    String? category,
    String? storeId,
    Map<String, dynamic>? filters,
  });

  Future<Either<Failure, Product>> getProductById(String id);

  Future<Either<Failure, Product>> getProductByCode(String code);

  Future<Either<Failure, List<Product>>> searchProducts({
    required String query,
    Map<String, dynamic>? filters,
  });

  Future<Either<Failure, List<Product>>> getTrendingProducts({int limit = 10});

  Future<Either<Failure, List<Product>>> getNewArrivals({int limit = 10});

  Future<Either<Failure, List<Product>>> getFlashSales({int limit = 10});

  Future<Either<Failure, List<Product>>> getSimilarProducts(
    String productId, {
    int limit = 5,
  });

  Future<Either<Failure, List<Product>>> getCompleteTheLook(
    String productId, {
    int limit = 4,
  });

  Future<Either<Failure, bool>> getNotifyMeStatus(String productId);
  Future<Either<Failure, void>> subscribeNotifyMe(String productId);
  Future<Either<Failure, void>> unsubscribeNotifyMe(String productId);

  Future<Either<Failure, List<Map<String, String>>>> getSuggestions(
      String query, {int limit = 5});
}

abstract interface class CategoryRepository {
  Future<Either<Failure, List<Category>>> getCategories();
  Future<Either<Failure, List<Category>>> getMainCategories();
  Future<Either<Failure, List<Category>>> getSubCategories(String parentId);
}
