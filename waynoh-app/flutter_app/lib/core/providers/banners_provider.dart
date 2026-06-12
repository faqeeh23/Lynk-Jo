// lib/core/providers/banners_provider.dart
// Banners state — depends ONLY on [BannerRepository].

import 'dart:typed_data';
import 'dart:async';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../models/banner_model.dart';
import 'repository_providers.dart';

class BannersNotifier extends AsyncNotifier<List<AppBanner>> {
  @override
  FutureOr<List<AppBanner>> build() async {
    final result =
        await ref.read(bannerRepositoryProvider).getBanners();
    return result.fold(
      (failure) => throw Exception(failure.message),
      (banners) => banners..sort((a, b) => a.order.compareTo(b.order)),
    );
  }

  Future<void> uploadBanner(
    Uint8List imageBytes,
    String imageName, {
    String? linkUrl,
  }) async {
    final result = await ref
        .read(bannerRepositoryProvider)
        .uploadBanner(imageBytes, imageName, linkUrl: linkUrl);
    result.fold(
      (failure) => throw Exception(failure.message),
      (_) {
        ref.invalidateSelf();
        future;
      },
    );
  }

  Future<void> deleteBanner(String bannerId) async {
    final previousData = state.value;
    if (previousData != null) {
      state = AsyncValue.data(previousData.where((b) => b.id != bannerId).toList());
    }

    final result =
        await ref.read(bannerRepositoryProvider).deleteBanner(bannerId);
    result.fold(
      (failure) {
        if (previousData != null) state = AsyncValue.data(previousData);
        throw Exception(failure.message);
      },
      (_) {
        ref.invalidateSelf();
      },
    );
  }

  Future<void> refresh() async {
    ref.invalidateSelf();
    await future;
  }
}

final bannersProvider =
    AsyncNotifierProvider<BannersNotifier, List<AppBanner>>(BannersNotifier.new);

final activeBannersCountProvider = Provider<int>((ref) {
  final banners = ref.watch(bannersProvider);
  return banners.value?.where((b) => b.isActive).length ?? 0;
});
