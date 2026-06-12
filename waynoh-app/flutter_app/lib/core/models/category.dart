import 'package:flutter/material.dart';

/// Category model for home screen navigation
/// Immutable data class with const constructor for performance
@immutable
class Category {
  final int id;
  final String name;
  final IconData icon;
  final Color color;

  const Category({
    required this.id,
    required this.name,
    required this.icon,
    required this.color,
  });

  /// Factory constructor for creating from JSON (future API support)
  factory Category.fromJson(Map<String, dynamic> json) {
    return Category(
      id: json['id'] as int,
      name: json['name'] as String,
      icon: _iconFromString(json['icon'] as String? ?? 'category'),
      color: Color(json['color'] as int? ?? 0xFF4A70A9),
    );
  }

  /// Convert to JSON for caching
  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'icon': icon.codePoint.toString(),
        'color': color.toARGB32(),
      };

  /// Helper to map string icon names to IconData
  static IconData _iconFromString(String name) {
    const iconMap = {
      'female': Icons.female,
      'person': Icons.person,
      'child_care': Icons.child_care,
      'directions_walk': Icons.directions_walk,
      'card_giftcard': Icons.card_giftcard,
      'diamond': Icons.diamond,
      'accessibility_new': Icons.accessibility_new,
    };
    return iconMap[name] ?? Icons.category;
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Category &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          name == other.name;

  @override
  int get hashCode => id.hashCode ^ name.hashCode;
}

/// Static list of predefined categories
/// Using const for compile-time optimization
const List<Category> defaultCategories = [
  Category(
    id: 1,
    name: 'نسائي',
    icon: Icons.female,
    color: Color(0xFFFF6B6B),
  ),
  Category(
    id: 2,
    name: 'رجالي',
    icon: Icons.person,
    color: Color(0xFF4A70A9),
  ),
  Category(
    id: 3,
    name: 'أطفال',
    icon: Icons.child_care,
    color: Color(0xFFFFD93D),
  ),
  Category(
    id: 4,
    name: 'أحذية',
    icon: Icons.directions_walk,
    color: Color(0xFF6C5CE7),
  ),
  Category(
    id: 5,
    name: 'هدايا',
    icon: Icons.card_giftcard,
    color: Color(0xFFFF9F1C),
  ),
  Category(
    id: 6,
    name: 'إكسسوارات',
    icon: Icons.diamond,
    color: Color(0xFF00CEC9),
  ),
  Category(
    id: 7,
    name: 'عبايات',
    icon: Icons.accessibility_new,
    color: Color(0xFF2D3436),
  ),
];
