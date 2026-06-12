class Review {
  final String id;
  final String userId;
  final String userName;
  final String? userPhoto;
  final String orderId;
  final String productId;
  final String storeId;
  final int rating;
  final String comment;
  final List<String> images;
  final DateTime? createdAt;
  // Merchant reply
  final String? merchantReply;
  final DateTime? merchantRepliedAt;

  Review({
    required this.id,
    required this.userId,
    required this.userName,
    this.userPhoto,
    required this.orderId,
    required this.productId,
    required this.storeId,
    required this.rating,
    this.comment = '',
    this.images = const [],
    this.createdAt,
    this.merchantReply,
    this.merchantRepliedAt,
  });

  factory Review.fromJson(Map<String, dynamic> json) {
    return Review(
      id: json['id'] ?? '',
      userId: json['user_id'] ?? '',
      userName: json['user_name'] ?? 'مستخدم',
      userPhoto: json['user_photo'],
      orderId: json['order_id'] ?? '',
      productId: json['product_id'] ?? '',
      storeId: json['store_id'] ?? '',
      rating: (json['rating'] ?? 0) is int
          ? json['rating']
          : (json['rating'] as num).toInt(),
      comment: json['comment'] ?? '',
      images: (json['images'] as List?)?.cast<String>() ?? [],
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
      merchantReply: json['merchant_reply'],
      merchantRepliedAt: json['merchant_replied_at'] != null
          ? DateTime.tryParse(json['merchant_replied_at'].toString())
          : null,
    );
  }

  Review copyWith({String? merchantReply, DateTime? merchantRepliedAt}) {
    return Review(
      id: id,
      userId: userId,
      userName: userName,
      userPhoto: userPhoto,
      orderId: orderId,
      productId: productId,
      storeId: storeId,
      rating: rating,
      comment: comment,
      images: images,
      createdAt: createdAt,
      merchantReply: merchantReply ?? this.merchantReply,
      merchantRepliedAt: merchantRepliedAt ?? this.merchantRepliedAt,
    );
  }
}

class ReviewStats {
  final double averageRating;
  final int totalReviews;
  final Map<int, int> ratingBreakdown;

  ReviewStats({
    required this.averageRating,
    required this.totalReviews,
    required this.ratingBreakdown,
  });

  factory ReviewStats.fromJson(Map<String, dynamic> json) {
    final breakdownRaw =
        json['rating_breakdown'] as Map<String, dynamic>? ?? {};
    final breakdown = <int, int>{};
    breakdownRaw.forEach((key, value) {
      breakdown[int.parse(key)] = (value as num).toInt();
    });
    return ReviewStats(
      averageRating: (json['average_rating'] ?? 0).toDouble(),
      totalReviews: (json['total_reviews'] ?? 0) is int
          ? json['total_reviews']
          : (json['total_reviews'] as num).toInt(),
      ratingBreakdown: breakdown,
    );
  }
}
