// lib/core/domain/repositories/banner_repository.dart

import 'dart:typed_data';
import 'package:fpdart/fpdart.dart';
import '../../error/failures.dart';
import '../../models/banner_model.dart';

abstract interface class BannerRepository {
  Future<Either<Failure, List<AppBanner>>> getBanners();

  Future<Either<Failure, AppBanner>> uploadBanner(
    Uint8List imageBytes,
    String imageName, {
    String? linkUrl,
  });

  Future<Either<Failure, void>> deleteBanner(String bannerId);
}
