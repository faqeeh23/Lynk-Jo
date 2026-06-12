/// User model for authentication and profile data
class User {
  final String uid;
  final String email;
  final String? name;
  final String? displayName;
  final String? phone;
  final String? photoUrl;
  final String? city;
  final String role; // 'user' | 'store' | 'admin'
  final String? storeId;
  final bool isVerified;
  final DateTime? createdAt;
  final List<String>? favorites;
  final List<String>? following;

  User({
    required this.uid,
    required this.email,
    this.name,
    this.displayName,
    this.phone,
    this.photoUrl,
    this.city,
    this.role = 'user',
    this.storeId,
    this.isVerified = false,
    this.createdAt,
    this.favorites,
    this.following,
  });

  /// Create User from JSON (API response)
  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      uid: json['uid'] ?? json['id'] ?? '',
      email: json['email'] ?? '',
      name: json['name'],
      displayName: json['displayName'],
      phone: json['phone'],
      photoUrl: json['photoURL'] ?? json['photoUrl'],
      city: json['city'],
      role: json['position'] ?? json['role'] ?? 'user',
      storeId: json['store_id'] ?? json['storeId'],
      isVerified: json['isVerified'] ?? false,
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString())
          : null,
      favorites: (json['favorites'] as List?)?.cast<String>(),
      following: (json['following'] as List?)?.cast<String>(),
    );
  }

  /// Convert User to JSON for API requests
  Map<String, dynamic> toJson() {
    return {
      'id': uid,
      'uid': uid,
      'email': email,
      'name': name,
      'displayName': displayName,
      'phone': phone,
      'photoUrl': photoUrl,
      'city': city,
      'position': role,
      'store_id': storeId,
      'isVerified': isVerified,
    };
  }

  /// Create a copy with updated fields
  User copyWith({
    String? name,
    String? phone,
    String? photoUrl,
    String? city,
    String? storeId,
    bool? isVerified,
    List<String>? favorites,
    List<String>? following,
  }) {
    return User(
      uid: uid,
      email: email,
      name: name ?? this.name,
      displayName: displayName,
      phone: phone ?? this.phone,
      photoUrl: photoUrl ?? this.photoUrl,
      city: city ?? this.city,
      role: role,
      storeId: storeId ?? this.storeId,
      isVerified: isVerified ?? this.isVerified,
      createdAt: createdAt,
      favorites: favorites ?? this.favorites,
      following: following ?? this.following,
    );
  }

  /// Check if user is a merchant (store owner)
  bool get isMerchant => role == 'store' && storeId != null;

  /// Check if user is an admin
  bool get isAdmin => role == 'admin';
}
