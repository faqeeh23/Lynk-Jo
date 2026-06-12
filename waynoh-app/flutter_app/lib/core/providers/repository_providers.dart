// lib/core/providers/repository_providers.dart
// Central DI wiring for all repository interfaces → implementations.
// Feature modules import a single named provider from here; nothing leaks
// data-layer details into the presentation.

import 'package:hooks_riverpod/hooks_riverpod.dart';

// Products / Categories
import '../data/data_sources/remote/product_remote_data_source.dart';
import '../data/repositories/product_repository_impl.dart';
import '../domain/repositories/product_repository.dart';
import 'api_providers.dart';

// Stores
import '../data/data_sources/remote/store_remote_data_source.dart';
import '../data/repositories/store_repository_impl.dart';
import '../domain/repositories/store_repository.dart';

// Favorites
import '../data/data_sources/remote/favorites_remote_data_source.dart';
import '../data/repositories/favorites_repository_impl.dart';
import '../domain/repositories/favorites_repository.dart';

// Banners
import '../data/data_sources/remote/banner_remote_data_source.dart';
import '../data/repositories/banner_repository_impl.dart';
import '../domain/repositories/banner_repository.dart';
import '../services/banners_api.dart';

// Cart
import '../data/data_sources/local/cart_local_data_source.dart';
import '../data/repositories/cart_repository_impl.dart';
import '../domain/repositories/cart_repository.dart';

// Orders
import 'package:cloud_firestore/cloud_firestore.dart';
import '../data/data_sources/remote/order_remote_data_source.dart';
import '../data/repositories/order_repository_impl.dart';
import '../domain/repositories/order_repository.dart';

// ── Products ──────────────────────────────────────────────────────────────────

final productRemoteDataSourceProvider =
    Provider<ProductRemoteDataSource>((ref) {
  return ProductRemoteDataSourceImpl(ref.read(apiClientProvider));
});

final productRepositoryProvider = Provider<ProductRepository>((ref) {
  return ProductRepositoryImpl(ref.read(productRemoteDataSourceProvider));
});

// ── Categories ────────────────────────────────────────────────────────────────

final categoryRemoteDataSourceProvider =
    Provider<CategoryRemoteDataSource>((ref) {
  return CategoryRemoteDataSourceImpl(ref.read(apiClientProvider));
});

final categoryRepositoryProvider = Provider<CategoryRepository>((ref) {
  return CategoryRepositoryImpl(ref.read(categoryRemoteDataSourceProvider));
});

// ── Stores ────────────────────────────────────────────────────────────────────

final storeRemoteDataSourceProvider =
    Provider<StoreRemoteDataSource>((ref) {
  return StoreRemoteDataSourceImpl(ref.read(apiClientProvider));
});

final storeRepositoryProvider = Provider<StoreRepository>((ref) {
  return StoreRepositoryImpl(ref.read(storeRemoteDataSourceProvider));
});

// ── Favorites ─────────────────────────────────────────────────────────────────

final favoritesRemoteDataSourceProvider =
    Provider<FavoritesRemoteDataSource>((ref) {
  return FavoritesRemoteDataSourceImpl(ref.read(apiClientProvider));
});

final favoritesRepositoryProvider = Provider<FavoritesRepository>((ref) {
  return FavoritesRepositoryImpl(ref.read(favoritesRemoteDataSourceProvider));
});

// ── Banners ───────────────────────────────────────────────────────────────────

final bannerRemoteDataSourceProvider = Provider<BannerRemoteDataSource>((ref) {
  return BannerRemoteDataSourceImpl(BannersApi(ref.read(apiClientProvider)));
});

final bannerRepositoryProvider = Provider<BannerRepository>((ref) {
  return BannerRepositoryImpl(ref.read(bannerRemoteDataSourceProvider));
});

// ── Cart ──────────────────────────────────────────────────────────────────────

final cartLocalDataSourceProvider = Provider<CartLocalDataSource>((ref) {
  return CartLocalDataSourceImpl();
});

final cartRepositoryProvider = Provider<CartRepository>((ref) {
  return CartRepositoryImpl(ref.read(cartLocalDataSourceProvider));
});

// ── Orders ────────────────────────────────────────────────────────────────────

final orderRemoteDataSourceProvider = Provider<OrderRemoteDataSource>((ref) {
  return OrderRemoteDataSourceImpl(
    ordersApi: ref.read(ordersApiProvider),
    firestore: FirebaseFirestore.instance,
  );
});

final orderRepositoryProvider = Provider<OrderRepository>((ref) {
  return OrderRepositoryImpl(ref.read(orderRemoteDataSourceProvider));
});
