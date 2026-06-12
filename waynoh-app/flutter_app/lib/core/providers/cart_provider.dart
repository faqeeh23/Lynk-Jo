import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/cart_models.dart';
import '../models/product_model.dart';
import '../models/store_model.dart';

const _cartKey = 'waynoh_cart_data';

/// Cart state class
class CartState {
  final Map<String, CartStoreSection> storeCarts;
  final bool isLoading;
  final String? error;

  CartState({
    required this.storeCarts,
    this.isLoading = false,
    this.error,
  });

  CartState copyWith({
    Map<String, CartStoreSection>? storeCarts,
    bool? isLoading,
    String? error,
  }) {
    return CartState(
      storeCarts: storeCarts ?? this.storeCarts,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }

  /// Get total number of items across all stores
  int get totalItemCount {
    return storeCarts.values.fold(0, (sum, section) => sum + section.itemCount);
  }

  /// Get grand total (all stores subtotals + delivery fees)
  double get grandTotal {
    return storeCarts.values.fold(0.0, (sum, section) => sum + section.total);
  }

  /// Get total delivery fees across all stores
  double get totalDeliveryFees {
    return storeCarts.values
        .fold(0.0, (sum, section) => sum + section.deliveryFee);
  }

  /// Get subtotal across all stores (without delivery)
  double get subtotal {
    return storeCarts.values
        .fold(0.0, (sum, section) => sum + section.subtotal);
  }

  /// Check if cart is empty
  bool get isEmpty => storeCarts.isEmpty;

  /// Get number of stores in cart
  int get storeCount => storeCarts.length;
}

/// Cart Notifier - manages multi-store cart logic with persistence
class CartNotifier extends Notifier<CartState> {
  @override
  CartState build() {
    _loadCart();
    return CartState(storeCarts: {});
  }

  /// ─── Persistence helpers ───

  Future<void> _loadCart() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonStr = prefs.getString(_cartKey);
      if (jsonStr != null && jsonStr.isNotEmpty) {
        final Map<String, dynamic> decoded = json.decode(jsonStr);
        final Map<String, CartStoreSection> loaded = {};
        decoded.forEach((key, value) {
          try {
            loaded[key] = CartStoreSection.fromJson(value);
          } catch (e) {
            debugPrint('Error parsing cart section $key: $e');
          }
        });
        if (loaded.isNotEmpty) {
          state = state.copyWith(storeCarts: loaded);
        }
      }
    } catch (e) {
      debugPrint('Error loading cart: $e');
    }
  }

  Future<void> _saveCart() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final Map<String, dynamic> data = {};
      state.storeCarts.forEach((key, section) {
        data[key] = section.toJson();
      });
      await prefs.setString(_cartKey, json.encode(data));
    } catch (e) {
      debugPrint('Error saving cart: $e');
    }
  }

  /// ─── Cart operations ───

  /// Add product to cart
  void addToCart({
    required Product product,
    required Store store,
    String? selectedSize,
    String? selectedColor,
    int quantity = 1,
  }) {
    final storeCarts = Map<String, CartStoreSection>.from(state.storeCarts);
    final storeId = store.id;

    if (storeCarts.containsKey(storeId)) {
      final existingSection = storeCarts[storeId]!;
      final existingItemIndex = existingSection.items.indexWhere(
        (item) => item.product.id == product.id,
      );

      if (existingItemIndex != -1) {
        final updatedItems = List<CartItem>.from(existingSection.items);
        updatedItems[existingItemIndex] =
            updatedItems[existingItemIndex].copyWith(
          quantity: updatedItems[existingItemIndex].quantity + quantity,
        );
        storeCarts[storeId] = existingSection.copyWith(items: updatedItems);
      } else {
        final newItem = CartItem(
          product: product,
          quantity: quantity,
          selectedSize: selectedSize,
          selectedColor: selectedColor,
        );
        storeCarts[storeId] = existingSection.copyWith(
          items: [...existingSection.items, newItem],
        );
      }
    } else {
      final newItem = CartItem(
        product: product,
        quantity: quantity,
        selectedSize: selectedSize,
        selectedColor: selectedColor,
      );
      storeCarts[storeId] = CartStoreSection(
        storeId: storeId,
        storeName: store.name,
        storeLogo: store.logoUrl,
        items: [newItem],
        // Initial fee is 0; checkout screen calculates the precise
        // amount via DeliveryFeesService per the user's governorate.
        deliveryFee: 0.0,
      );
    }

    state = state.copyWith(storeCarts: storeCarts);
    _saveCart();
  }

  /// Remove product from cart
  void removeFromCart(String storeId, String productId) {
    final storeCarts = Map<String, CartStoreSection>.from(state.storeCarts);

    if (storeCarts.containsKey(storeId)) {
      final section = storeCarts[storeId]!;
      final updatedItems =
          section.items.where((item) => item.product.id != productId).toList();

      if (updatedItems.isEmpty) {
        storeCarts.remove(storeId);
      } else {
        storeCarts[storeId] = section.copyWith(items: updatedItems);
      }

      state = state.copyWith(storeCarts: storeCarts);
      _saveCart();
    }
  }

  /// Remove entire store section from cart
  void removeStore(String storeId) {
    final storeCarts = Map<String, CartStoreSection>.from(state.storeCarts);
    storeCarts.remove(storeId);
    state = state.copyWith(storeCarts: storeCarts);
    _saveCart();
  }

  /// Update quantity of a specific item
  void updateQuantity(String storeId, String productId, int newQuantity) {
    if (newQuantity <= 0) {
      removeFromCart(storeId, productId);
      return;
    }

    final storeCarts = Map<String, CartStoreSection>.from(state.storeCarts);

    if (storeCarts.containsKey(storeId)) {
      final section = storeCarts[storeId]!;
      final updatedItems = section.items.map((item) {
        if (item.product.id == productId) {
          return item.copyWith(quantity: newQuantity);
        }
        return item;
      }).toList();

      storeCarts[storeId] = section.copyWith(items: updatedItems);
      state = state.copyWith(storeCarts: storeCarts);
      _saveCart();
    }
  }

  /// Increment item quantity by 1
  void incrementQuantity(String storeId, String productId) {
    final section = state.storeCarts[storeId];
    if (section != null) {
      final item =
          section.items.firstWhere((item) => item.product.id == productId);
      updateQuantity(storeId, productId, item.quantity + 1);
    }
  }

  /// Decrement item quantity by 1
  void decrementQuantity(String storeId, String productId) {
    final section = state.storeCarts[storeId];
    if (section != null) {
      final item =
          section.items.firstWhere((item) => item.product.id == productId);
      updateQuantity(storeId, productId, item.quantity - 1);
    }
  }

  /// Clear all items from a specific store
  void clearStoreCart(String storeId) {
    final storeCarts = Map<String, CartStoreSection>.from(state.storeCarts);
    storeCarts.remove(storeId);
    state = state.copyWith(storeCarts: storeCarts);
    _saveCart();
  }

  /// Clear entire cart (all stores)
  void clearAll() {
    state = CartState(storeCarts: {});
    _saveCart();
  }

  /// Get cart item count for a specific product (across all stores)
  int getProductQuantity(String productId) {
    int total = 0;
    for (var section in state.storeCarts.values) {
      for (var item in section.items) {
        if (item.product.id == productId) {
          total += item.quantity;
        }
      }
    }
    return total;
  }

  /// Check if a product is in cart
  bool isInCart(String productId) {
    return getProductQuantity(productId) > 0;
  }

  /// Check if cart has items from a different store
  bool hasItemsFromDifferentStore(String storeId) {
    if (state.storeCarts.isEmpty) return false;
    return state.storeCarts.keys.any((id) => id != storeId);
  }

  /// Get the name of the store currently in the cart (if any)
  String? get currentStoreName {
    if (state.storeCarts.isEmpty) return null;
    return state.storeCarts.values.first.storeName;
  }

  /// Clear cart and add item from a new store
  void replaceCartAndAdd({
    required Product product,
    required Store store,
    String? selectedSize,
    String? selectedColor,
    int quantity = 1,
  }) {
    state = CartState(storeCarts: {});
    addToCart(
      product: product,
      store: store,
      selectedSize: selectedSize,
      selectedColor: selectedColor,
      quantity: quantity,
    );
  }
}

/// Global cart provider
final cartProvider = NotifierProvider<CartNotifier, CartState>(() {
  return CartNotifier();
});

/// Convenience provider for total item count (for badge display)
final cartItemCountProvider = Provider<int>((ref) {
  return ref.watch(cartProvider).totalItemCount;
});

/// Convenience provider for grand total
final cartGrandTotalProvider = Provider<double>((ref) {
  return ref.watch(cartProvider).grandTotal;
});
