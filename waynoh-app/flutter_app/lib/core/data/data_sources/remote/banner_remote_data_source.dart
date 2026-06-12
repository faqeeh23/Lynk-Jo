// lib/core/data/data_sources/remote/banner_remote_data_source.dart

import 'dart:typed_data';
import '../../../models/banner_model.dart';
import '../../../services/banners_api.dart';

abstract interface class BannerRemoteDataSource {
  Future<List<AppBanner>> getBanners();
  Future<AppBanner> uploadBanner(Uint8List imageBytes, String imageName, {String? linkUrl});
  Future<void> deleteBanner(String bannerId);
}

class BannerRemoteDataSourceImpl implements BannerRemoteDataSource {
  const BannerRemoteDataSourceImpl(this._api);
  final BannersApi _api;

  @override
  Future<List<AppBanner>> getBanners() => _api.getBanners();

  @override
  Future<AppBanner> uploadBanner(Uint8List imageBytes, String imageName, {String? linkUrl}) =>
      _api.uploadBanner(imageBytes, imageName, linkUrl: linkUrl);

  @override
  Future<void> deleteBanner(String bannerId) => _api.deleteBanner(bannerId);
}
