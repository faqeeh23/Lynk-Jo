// lib/core/domain/repositories/favorites_repository.dart

import 'package:fpdart/fpdart.dart';
import '../../error/failures.dart';
import '../../models/product_model.dart';

abstract interface class FavoritesRepository {
  Future<Either<Failure, List<Product>>> getFavorites();
  Future<Either<Failure, void>> addToFavorites(String productId);
  Future<Either<Failure, void>> removeFromFavorites(String productId);
  Future<Either<Failure, bool>> isFavorite(String productId);
  Future<Either<Failure, bool>> toggleFavorite(String productId);
}
