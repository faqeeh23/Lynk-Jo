/// Inventory action types
enum InventoryAction {
  set, // Set exact quantity
  add, // Add to current quantity
  subtract, // Subtract from current quantity
}

/// Extension for InventoryAction enum
extension InventoryActionExtension on InventoryAction {
  String get value {
    switch (this) {
      case InventoryAction.set:
        return 'set';
      case InventoryAction.add:
        return 'add';
      case InventoryAction.subtract:
        return 'subtract';
    }
  }

  String get arabicLabel {
    switch (this) {
      case InventoryAction.set:
        return 'تعيين';
      case InventoryAction.add:
        return 'إضافة';
      case InventoryAction.subtract:
        return 'خصم';
    }
  }
}

/// Inventory update request model
class InventoryUpdate {
  final String productId;
  final int quantity;
  final InventoryAction action;
  final bool? trackInventory;

  InventoryUpdate({
    required this.productId,
    required this.quantity,
    required this.action,
    this.trackInventory,
  });

  Map<String, dynamic> toJson() {
    return {
      'quantity': quantity,
      'action': action.value,
      if (trackInventory != null) 'track_inventory': trackInventory,
    };
  }
}

/// Stock level enum for display
enum StockLevel {
  outOfStock, // 0
  low, // 1-5
  medium, // 6-20
  adequate, // 21+
}

extension StockLevelExtension on StockLevel {
  String get arabicLabel {
    switch (this) {
      case StockLevel.outOfStock:
        return 'نفذت الكمية';
      case StockLevel.low:
        return 'كمية قليلة';
      case StockLevel.medium:
        return 'كمية متوسطة';
      case StockLevel.adequate:
        return 'كمية كافية';
    }
  }

  static StockLevel fromQuantity(int quantity, int threshold) {
    if (quantity == 0) return StockLevel.outOfStock;
    if (quantity <= threshold) return StockLevel.low;
    if (quantity <= 20) return StockLevel.medium;
    return StockLevel.adequate;
  }
}
