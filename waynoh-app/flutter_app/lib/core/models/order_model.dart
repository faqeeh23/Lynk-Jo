/// Order models for order management system
library;

class OrderItem {
  final String productId;
  final String name;
  final double price;
  final int quantity;
  final String? color;
  final String? size;
  final String? image;

  OrderItem({
    required this.productId,
    required this.name,
    required this.price,
    required this.quantity,
    this.color,
    this.size,
    this.image,
  });

  Map<String, dynamic> toJson() {
    return {
      'product_id': productId,
      'name': name,
      'price': price,
      'quantity': quantity,
      if (color != null) 'color': color,
      if (size != null) 'size': size,
      if (image != null) 'image': image,
    };
  }

  factory OrderItem.fromJson(Map<String, dynamic> json) {
    return OrderItem(
      productId: json['product_id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      price: (json['price'] ?? 0).toDouble(),
      quantity: json['quantity'] ?? 1,
      color: json['color']?.toString(),
      size: json['size']?.toString(),
      image: json['image']?.toString(),
    );
  }

  double get total => price * quantity;
}

class ShippingDetails {
  final String fullName;
  final String phoneNumber;
  final String governorate;
  final String detailedAddress;
  final double? latitude;
  final double? longitude;
  final String? mapsLink;

  ShippingDetails({
    required this.fullName,
    required this.phoneNumber,
    required this.governorate,
    required this.detailedAddress,
    this.latitude,
    this.longitude,
    this.mapsLink,
  });

  Map<String, dynamic> toJson() {
    return {
      'full_name': fullName,
      'phone_number': phoneNumber,
      'governorate': governorate,
      'detailed_address': detailedAddress,
      if (latitude != null) 'latitude': latitude,
      if (longitude != null) 'longitude': longitude,
      if (mapsLink != null) 'maps_link': mapsLink,
    };
  }

  factory ShippingDetails.fromJson(Map<String, dynamic> json) {
    return ShippingDetails(
      fullName: json['full_name']?.toString() ?? '',
      phoneNumber: json['phone_number']?.toString() ?? '',
      governorate: json['governorate']?.toString() ?? '',
      detailedAddress: json['detailed_address']?.toString() ?? '',
      latitude: json['latitude'] != null
          ? (json['latitude'] as num).toDouble()
          : null,
      longitude: json['longitude'] != null
          ? (json['longitude'] as num).toDouble()
          : null,
      mapsLink: json['maps_link']?.toString(),
    );
  }
}

class Order {
  final String id;
  final String buyerId;
  final String shopId;
  final String? storeName;
  final String status;
  final double totalPrice; // Kept for backward compatibility
  final String currency;
  final List<OrderItem> items;
  final ShippingDetails shippingDetails;
  final String? notes;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final List<StatusTimelineEntry> timeline;

  // Payment & Delivery
  final String paymentMethod; // 'cash', 'zaincash', 'cliq'
  final double deliveryFee;
  final double itemsSubtotal;

  // Financial Breakdown v2
  final double? subTotal; // Sum of all items (nullable for old orders)
  final double? discountAmount; // Coupon/promo discount
  final double? taxAmount; // VAT/Sales tax
  final double?
      grandTotal; // Final: subTotal + deliveryFee + taxAmount - discountAmount
  final String? couponCode; // Applied coupon

  // Cancellation & Rejection
  final String? rejectionReason; // Merchant's reason for rejecting
  final String? cancellationReason; // User/Merchant cancellation reason
  final String? cancelledBy; // 'user' or 'merchant'
  final DateTime? cancelledAt;

  // Idempotency
  final String? idempotencyKey; // Prevent duplicate orders

  Order({
    required this.id,
    required this.buyerId,
    required this.shopId,
    this.storeName,
    required this.status,
    required this.totalPrice,
    this.currency = 'JOD',
    required this.items,
    required this.shippingDetails,
    this.notes,
    this.createdAt,
    this.updatedAt,
    this.paymentMethod = 'cash',
    this.deliveryFee = 0.0,
    this.itemsSubtotal = 0.0,
    this.subTotal,
    this.discountAmount,
    this.taxAmount,
    this.grandTotal,
    this.couponCode,
    this.rejectionReason,
    this.cancellationReason,
    this.cancelledBy,
    this.cancelledAt,
    this.idempotencyKey,
    this.timeline = const [],
  });

  factory Order.fromJson(Map<String, dynamic> json) {
    return Order(
      id: json['id']?.toString() ?? '',
      buyerId: json['buyer_id']?.toString() ?? '',
      shopId: json['shop_id']?.toString() ?? '',
      storeName: json['store_name']?.toString(),
      status: json['status']?.toString() ?? 'pending',
      totalPrice: (json['total_price'] ?? 0).toDouble(),
      currency: json['currency']?.toString() ?? 'JOD',
      items: (json['items'] as List?)
              ?.map((item) => OrderItem.fromJson(item as Map<String, dynamic>))
              .toList() ??
          [],
      shippingDetails: ShippingDetails.fromJson(
          json['shipping_details'] as Map<String, dynamic>? ?? {}),
      notes: json['notes']?.toString(),
      paymentMethod: json['payment_method']?.toString() ?? 'cash',
      deliveryFee: (json['delivery_fee'] ?? 0).toDouble(),
      itemsSubtotal: (json['items_subtotal'] ?? 0).toDouble(),
      subTotal: json['sub_total'] != null
          ? (json['sub_total'] as num).toDouble()
          : null,
      discountAmount: json['discount_amount'] != null
          ? (json['discount_amount'] as num).toDouble()
          : null,
      taxAmount: json['tax_amount'] != null
          ? (json['tax_amount'] as num).toDouble()
          : null,
      grandTotal: json['grand_total'] != null
          ? (json['grand_total'] as num).toDouble()
          : null,
      couponCode: json['coupon_code']?.toString(),
      rejectionReason: json['rejection_reason']?.toString(),
      cancellationReason: json['cancellation_reason']?.toString(),
      cancelledBy: json['cancelled_by']?.toString(),
      cancelledAt: json['cancelled_at'] != null
          ? DateTime.tryParse(json['cancelled_at'].toString())
          : null,
      idempotencyKey: json['idempotency_key']?.toString(),
      timeline: (json['timeline'] as List?)
              ?.map((e) =>
                  StatusTimelineEntry.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
      updatedAt: json['updated_at'] != null
          ? DateTime.tryParse(json['updated_at'].toString())
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'buyer_id': buyerId,
      'shop_id': shopId,
      if (storeName != null) 'store_name': storeName,
      'status': status,
      'total_price': totalPrice,
      'currency': currency,
      'items': items.map((item) => item.toJson()).toList(),
      'shipping_details': shippingDetails.toJson(),
      'payment_method': paymentMethod,
      'delivery_fee': deliveryFee,
      'items_subtotal': itemsSubtotal,
      if (subTotal != null) 'sub_total': subTotal,
      if (discountAmount != null) 'discount_amount': discountAmount,
      if (taxAmount != null) 'tax_amount': taxAmount,
      if (grandTotal != null) 'grand_total': grandTotal,
      if (couponCode != null) 'coupon_code': couponCode,
      if (rejectionReason != null) 'rejection_reason': rejectionReason,
      if (cancellationReason != null) 'cancellation_reason': cancellationReason,
      if (cancelledBy != null) 'cancelled_by': cancelledBy,
      if (cancelledAt != null) 'cancelled_at': cancelledAt!.toIso8601String(),
      if (idempotencyKey != null) 'idempotency_key': idempotencyKey,
      if (notes != null) 'notes': notes,
      'timeline': timeline.map((e) => e.toJson()).toList(),
      if (createdAt != null) 'created_at': createdAt!.toIso8601String(),
      if (updatedAt != null) 'updated_at': updatedAt!.toIso8601String(),
    };
  }

  /// Get status display text in Arabic
  String get statusDisplayAr {
    switch (status.toLowerCase()) {
      case 'pending':
        return 'قيد الانتظار';
      case 'confirmed':
        return 'مؤكد';
      case 'shipped':
        return 'قيد الشحن';
      case 'delivered':
        return 'تم التوصيل';
      case 'cancelled':
        return 'ملغي';
      default:
        return status;
    }
  }

  /// Get status color
  String get statusColor {
    switch (status.toLowerCase()) {
      case 'pending':
        return '#FFA500'; // Orange
      case 'confirmed':
        return '#2196F3'; // Blue
      case 'shipped':
        return '#9C27B0'; // Purple
      case 'delivered':
        return '#4CAF50'; // Green
      case 'cancelled':
        return '#F44336'; // Red
      default:
        return '#9E9E9E'; // Grey
    }
  }
}

/// Represents a single entry in the order status timeline
class StatusTimelineEntry {
  final String status;
  final DateTime? timestamp;

  StatusTimelineEntry({required this.status, this.timestamp});

  factory StatusTimelineEntry.fromJson(Map<String, dynamic> json) {
    return StatusTimelineEntry(
      status: json['status']?.toString() ?? '',
      timestamp: json['timestamp'] != null
          ? DateTime.tryParse(json['timestamp'].toString())
          : null,
    );
  }

  Map<String, dynamic> toJson() => {
        'status': status,
        if (timestamp != null) 'timestamp': timestamp!.toIso8601String(),
      };

  /// Get Arabic display text
  String get statusDisplayAr {
    switch (status.toLowerCase()) {
      case 'pending':
        return 'تم استلام الطلب';
      case 'confirmed':
        return 'تم تأكيد الطلب';
      case 'processing':
        return 'قيد التجهيز';
      case 'shipped':
        return 'تم الشحن';
      case 'delivered':
        return 'تم التوصيل';
      case 'cancelled':
        return 'تم الإلغاء';
      default:
        return status;
    }
  }
}
