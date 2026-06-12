// lib/core/providers/products_provider.dart
// Products state providers — depend ONLY on [ProductRepository].
// No Dio, ApiClient, or ProductsApi imports here.

import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../models/product_model.dart';
import 'repository_providers.dart';

// ── List & detail ─────────────────────────────────────────────────────────────

final productsProvider = FutureProvider<List<Product>>((ref) async {
  final repo = ref.read(productRepositoryProvider);
  final result = await repo.getProducts(limit: 50);
  return result.fold((f) => throw Exception(f.message), (v) => v);
});

final productDetailProvider =
    FutureProvider.family<Product, String>((ref, productId) async {
  final repo = ref.read(productRepositoryProvider);
  final result = await repo.getProductById(productId);
  return result.fold((f) => throw Exception(f.message), (v) => v);
});

// ── Discovery feeds ────────────────────────────────────────────────────────────

final trendingProductsProvider = FutureProvider<List<Product>>((ref) async {
  final repo = ref.read(productRepositoryProvider);
  final result = await repo.getTrendingProducts(limit: 10);
  return result.fold((f) => throw Exception(f.message), (v) => v);
});

final newArrivalsProvider = FutureProvider<List<Product>>((ref) async {
  final repo = ref.read(productRepositoryProvider);
  final result = await repo.getNewArrivals(limit: 10);
  return result.fold((f) => throw Exception(f.message), (v) => v);
});

// ── Filtered feeds ─────────────────────────────────────────────────────────────

final productsByCategoryProvider =
    FutureProvider.family<List<Product>, String>((ref, category) async {
  final repo = ref.read(productRepositoryProvider);
  final result = await repo.getProducts(category: category, limit: 50);
  return result.fold((f) => throw Exception(f.message), (v) => v);
});

final productsByStoreProvider =
    FutureProvider.family<List<Product>, String>((ref, storeId) async {
  final repo = ref.read(productRepositoryProvider);
  final result = await repo.getProducts(storeId: storeId, limit: 100);
  return result.fold((f) => throw Exception(f.message), (v) => v);
});

// ── Search ──────────────────────────────────────────────────────────────────────

final searchResultsProvider =
    FutureProvider.family<List<Product>, String>((ref, query) async {
  if (query.isEmpty) return [];
  final repo = ref.read(productRepositoryProvider);
  final result = await repo.searchProducts(query: query);
  return result.fold((f) => throw Exception(f.message), (v) => v);
});

// ── Recommendations ────────────────────────────────────────────────────────────

final similarProductsProvider =
    FutureProvider.family<List<Product>, String>((ref, productId) async {
  final repo = ref.read(productRepositoryProvider);
  final result = await repo.getSimilarProducts(productId, limit: 5);
  return result.fold((f) => [], (v) => v);
});

final completeTheLookProvider =
    FutureProvider.family<List<Product>, String>((ref, productId) async {
  final repo = ref.read(productRepositoryProvider);
  final result = await repo.getCompleteTheLook(productId, limit: 4);
  return result.fold((f) => [], (v) => v);
});
