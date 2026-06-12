import 'product_model.dart';

/// Represents a single product item in the cart with its quantity
class CartItem {
  final Product product;
  final int quantity;
  final String? selectedSize;
  final String? selectedColor;

  CartItem({
    required this.product,
    required this.quantity,
    this.selectedSize,
    this.selectedColor,
  });

  /// Calculate total price for this item (price × quantity)
  double get itemTotal => product.discountedPrice * quantity;

  /// Create a copy with updated fields
  CartItem copyWith({
    Product? product,
    int? quantity,
    String? selectedSize,
    String? selectedColor,
  }) {
    return CartItem(
      product: product ?? this.product,
      quantity: quantity ?? this.quantity,
      selectedSize: selectedSize ?? this.selectedSize,
      selectedColor: selectedColor ?? this.selectedColor,
    );
  }

  /// Convert to JSON for local storage
  Map<String, dynamic> toJson() {
    return {
      'product': product.toJson(),
      'quantity': quantity,
      'selectedSize': selectedSize,
      'selectedColor': selectedColor,
    };
  }

  /// Create from JSON (from local storage)
  factory CartItem.fromJson(Map<String, dynamic> json) {
    return CartItem(
      product: Product.fromJson(json['product']),
      quantity: json['quantity'] ?? 1,
      selectedSize: json['selectedSize'],
      selectedColor: json['selectedColor'],
    );
  }
}

/// Represents all cart items from a single store
class CartStoreSection {
  final String storeId;
  final String storeName;
  final String? storeLogo;
  final List<CartItem> items;
  final double deliveryFee;

  CartStoreSection({
    required this.storeId,
    required this.storeName,
    this.storeLogo,
    required this.items,
    this.deliveryFee = 2.0, // Default delivery fee in JOD
  });

  /// Calculate subtotal (sum of all item totals, excluding delivery)
  double get subtotal {
    return items.fold(0.0, (sum, item) => sum + item.itemTotal);
  }

  /// Calculate total for this store (subtotal + delivery fee)
  double get total => subtotal + deliveryFee;

  /// Get total number of items in this store section
  int get itemCount {
    return items.fold(0, (sum, item) => sum + item.quantity);
  }

  /// Create a copy with updated fields
  CartStoreSection copyWith({
    String? storeId,
    String? storeName,
    String? storeLogo,
    List<CartItem>? items,
    double? deliveryFee,
  }) {
    return CartStoreSection(
      storeId: storeId ?? this.storeId,
      storeName: storeName ?? this.storeName,
      storeLogo: storeLogo ?? this.storeLogo,
      items: items ?? this.items,
      deliveryFee: deliveryFee ?? this.deliveryFee,
    );
  }

  /// Convert to JSON for local storage
  Map<String, dynamic> toJson() {
    return {
      'storeId': storeId,
      'storeName': storeName,
      'storeLogo': storeLogo,
      'items': items.map((item) => item.toJson()).toList(),
      'deliveryFee': deliveryFee,
    };
  }

  /// Create from JSON (from local storage)
  factory CartStoreSection.fromJson(Map<String, dynamic> json) {
    return CartStoreSection(
      storeId: json['storeId'],
      storeName: json['storeName'],
      storeLogo: json['storeLogo'],
      items: (json['items'] as List)
          .map((item) => CartItem.fromJson(item))
          .toList(),
      deliveryFee: json['deliveryFee']?.toDouble() ?? 2.0,
    );
  }
}
