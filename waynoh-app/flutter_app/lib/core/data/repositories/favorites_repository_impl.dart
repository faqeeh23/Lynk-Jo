// lib/core/data/repositories/favorites_repository_impl.dart

import 'package:fpdart/fpdart.dart';
import '../../error/failures.dart';
import '../../exceptions/api_exception.dart';
import '../../models/product_model.dart';
import '../../domain/repositories/favorites_repository.dart';
import '../data_sources/remote/favorites_remote_data_source.dart';

class FavoritesRepositoryImpl implements FavoritesRepository {
  const FavoritesRepositoryImpl(this._remote);
  final FavoritesRemoteDataSource _remote;

  @override
  Future<Either<Failure, List<Product>>> getFavorites() async {
    try {
      return Right(await _remote.getFavorites());
    } on ApiException catch (e) {
      if (e.statusCode == 404) return const Right([]);
      if (e.statusCode == 401) return const Right([]);
      return Left(ServerFailure(e.arabicMessage, statusCode: e.statusCode));
    } catch (e) {
      return Left(UnexpectedFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> addToFavorites(String productId) =>
      _wrapVoid(() => _remote.addToFavorites(productId));

  @override
  Future<Either<Failure, void>> removeFromFavorites(String productId) =>
      _wrapVoid(() => _remote.removeFromFavorites(productId));

  @override
  Future<Either<Failure, bool>> isFavorite(String productId) =>
      _wrap(() => _remote.isFavorite(productId));

  @override
  Future<Either<Failure, bool>> toggleFavorite(String productId) =>
      _wrap(() => _remote.toggleFavorite(productId));

  Future<Either<Failure, T>> _wrap<T>(Future<T> Function() fn) async {
    try {
      return Right(await fn());
    } on ApiException catch (e) {
      if (e.statusCode == 401) return Left(AuthFailure());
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
      if (e.statusCode == 401) return Left(AuthFailure());
      return Left(ServerFailure(e.arabicMessage, statusCode: e.statusCode));
    } catch (e) {
      return Left(UnexpectedFailure(e.toString()));
    }
  }
}
