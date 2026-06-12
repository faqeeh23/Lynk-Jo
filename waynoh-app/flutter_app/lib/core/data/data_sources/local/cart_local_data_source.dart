// lib/core/data/data_sources/local/cart_local_data_source.dart
// SharedPreferences-backed cart persistence.

import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../models/cart_models.dart';

const _cartKey = 'waynoh_cart_data';

abstract interface class CartLocalDataSource {
  Future<Map<String, CartStoreSection>> loadCart();
  Future<void> saveCart(Map<String, CartStoreSection> storeCarts);
  Future<void> clearCart();
}

class CartLocalDataSourceImpl implements CartLocalDataSource {
  @override
  Future<Map<String, CartStoreSection>> loadCart() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonStr = prefs.getString(_cartKey);
      if (jsonStr == null || jsonStr.isEmpty) return {};
      final Map<String, dynamic> decoded = json.decode(jsonStr);
      return decoded.map((k, v) =>
          MapEntry(k, CartStoreSection.fromJson(v as Map<String, dynamic>)));
    } catch (e) {
      debugPrint('Cart load error: $e');
      return {};
    }
  }

  @override
  Future<void> saveCart(Map<String, CartStoreSection> storeCarts) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonStr =
          json.encode(storeCarts.map((k, v) => MapEntry(k, v.toJson())));
      await prefs.setString(_cartKey, jsonStr);
    } catch (e) {
      debugPrint('Cart save error: $e');
    }
  }

  @override
  Future<void> clearCart() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_cartKey);
  }
}
