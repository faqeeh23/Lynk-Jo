// lib/core/providers/recently_viewed_provider.dart
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/product_model.dart';

const _kRecentlyViewedKey = 'recently_viewed_products';
const _kMaxItems = 10;

class RecentlyViewedNotifier extends Notifier<List<Product>> {
  @override
  List<Product> build() {
    _load();
    return [];
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getStringList(_kRecentlyViewedKey) ?? [];
      final products = raw
          .map((e) {
            try {
              return Product.fromJson(jsonDecode(e) as Map<String, dynamic>);
            } catch (_) {
              return null;
            }
          })
          .whereType<Product>()
          .toList();
      state = products;
    } catch (e) {
      debugPrint('RecentlyViewedProvider: error loading — $e');
    }
  }

  Future<void> addProduct(Product product) async {
    // Remove if already exists (to move it to front)
    final updated = [
      product,
      ...state.where((p) => p.id != product.id),
    ].take(_kMaxItems).toList();
    state = updated;
    await _persist(updated);
  }

  Future<void> _persist(List<Product> products) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = products.map((p) => jsonEncode(p.toJson())).toList();
      await prefs.setStringList(_kRecentlyViewedKey, raw);
    } catch (e) {
      debugPrint('RecentlyViewedProvider: error persisting — $e');
    }
  }

  void clear() {
    state = [];
    SharedPreferences.getInstance().then((p) => p.remove(_kRecentlyViewedKey));
  }
}

final recentlyViewedProvider =
    NotifierProvider<RecentlyViewedNotifier, List<Product>>(() {
  return RecentlyViewedNotifier();
});
