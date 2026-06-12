// lib/core/models/address_model.dart
class SavedAddress {
  final String id;
  final String label; // "منزل", "عمل", "أخرى"
  final String fullName;
  final String phoneNumber;
  final String governorate;
  final String city;
  final String detailedAddress;
  final String? buildingNumber;
  final String? floor;
  final String? specialDirections;
  final bool isDefault;

  SavedAddress({
    required this.id,
    required this.label,
    required this.fullName,
    required this.phoneNumber,
    required this.governorate,
    required this.city,
    required this.detailedAddress,
    this.buildingNumber,
    this.floor,
    this.specialDirections,
    this.isDefault = false,
  });

  factory SavedAddress.fromJson(Map<String, dynamic> json) {
    return SavedAddress(
      id: json['id'] ?? '',
      label: json['label'] ?? 'أخرى',
      fullName: json['full_name'] ?? '',
      phoneNumber: json['phone_number'] ?? '',
      governorate: json['governorate'] ?? '',
      city: json['city'] ?? '',
      detailedAddress: json['detailed_address'] ?? '',
      buildingNumber: json['building_number'],
      floor: json['floor'],
      specialDirections: json['special_directions'],
      isDefault: json['is_default'] ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'label': label,
      'full_name': fullName,
      'phone_number': phoneNumber,
      'governorate': governorate,
      'city': city,
      'detailed_address': detailedAddress,
      'building_number': buildingNumber,
      'floor': floor,
      'special_directions': specialDirections,
      'is_default': isDefault,
    };
  }

  // Helper method to get formatted address for display
  String get formattedAddress {
    final parts = <String>[
      detailedAddress,
      if (buildingNumber != null && buildingNumber!.isNotEmpty)
        'مبنى $buildingNumber',
      if (floor != null && floor!.isNotEmpty) 'طابق $floor',
      city,
      governorate,
    ];
    return parts.join(', ');
  }

  // Helper for short display (for cards)
  String get shortAddress {
    return '$city, $governorate';
  }

  SavedAddress copyWith({
    String? id,
    String? label,
    String? fullName,
    String? phoneNumber,
    String? governorate,
    String? city,
    String? detailedAddress,
    String? buildingNumber,
    String? floor,
    String? specialDirections,
    bool? isDefault,
  }) {
    return SavedAddress(
      id: id ?? this.id,
      label: label ?? this.label,
      fullName: fullName ?? this.fullName,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      governorate: governorate ?? this.governorate,
      city: city ?? this.city,
      detailedAddress: detailedAddress ?? this.detailedAddress,
      buildingNumber: buildingNumber ?? this.buildingNumber,
      floor: floor ?? this.floor,
      specialDirections: specialDirections ?? this.specialDirections,
      isDefault: isDefault ?? this.isDefault,
    );
  }
}
