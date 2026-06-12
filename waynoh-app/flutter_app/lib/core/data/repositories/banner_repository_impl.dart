// lib/core/data/repositories/banner_repository_impl.dart

import 'dart:typed_data';
import 'package:fpdart/fpdart.dart';
import '../../error/failures.dart';
import '../../exceptions/api_exception.dart';
import '../../models/banner_model.dart';
import '../../domain/repositories/banner_repository.dart';
import '../data_sources/remote/banner_remote_data_source.dart';

class BannerRepositoryImpl implements BannerRepository {
  const BannerRepositoryImpl(this._remote);
  final BannerRemoteDataSource _remote;

  @override
  Future<Either<Failure, List<AppBanner>>> getBanners() =>
      _wrap(() => _remote.getBanners());

  @override
  Future<Either<Failure, AppBanner>> uploadBanner(
    Uint8List imageBytes,
    String imageName, {
    String? linkUrl,
  }) =>
      _wrap(() => _remote.uploadBanner(imageBytes, imageName, linkUrl: linkUrl));

  @override
  Future<Either<Failure, void>> deleteBanner(String bannerId) =>
      _wrapVoid(() => _remote.deleteBanner(bannerId));

  Future<Either<Failure, T>> _wrap<T>(Future<T> Function() fn) async {
    try {
      return Right(await fn());
    } on ApiException catch (e) {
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
