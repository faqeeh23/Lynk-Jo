// lib/core/models/home_config_model.dart
// Home configuration model

class SectionConfig {
  final bool enabled;
  final int order;

  SectionConfig({
    required this.enabled,
    required this.order,
  });

  factory SectionConfig.fromJson(Map<String, dynamic> json) {
    return SectionConfig(
      enabled: json['enabled'] as bool? ?? true,
      order: json['order'] as int? ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'enabled': enabled,
      'order': order,
    };
  }
}

class HomeConfig {
  final Map<String, SectionConfig> sections;
  final String? updatedAt;
  final String? updatedBy;

  HomeConfig({
    required this.sections,
    this.updatedAt,
    this.updatedBy,
  });

  factory HomeConfig.fromJson(Map<String, dynamic> json) {
    final sectionsMap = json['sections'] as Map<String, dynamic>? ?? {};
    final sections = sectionsMap.map(
      (key, value) => MapEntry(
        key,
        SectionConfig.fromJson(value as Map<String, dynamic>),
      ),
    );

    return HomeConfig(
      sections: sections,
      updatedAt: json['updated_at'] as String?,
      updatedBy: json['updated_by'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'sections': sections.map((key, value) => MapEntry(key, value.toJson())),
      if (updatedAt != null) 'updated_at': updatedAt,
      if (updatedBy != null) 'updated_by': updatedBy,
    };
  }

  /// Get ordered list of enabled section names
  List<String> get orderedEnabledSections {
    final entries = sections.entries.where((e) => e.value.enabled).toList();
    entries.sort((a, b) => a.value.order.compareTo(b.value.order));
    return entries.map((e) => e.key).toList();
  }

  /// Check if a section is enabled
  bool isSectionEnabled(String sectionName) {
    return sections[sectionName]?.enabled ?? false;
  }
}
