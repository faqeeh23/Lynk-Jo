import 'package:flutter/material.dart';

/// Defines the rendering type for a filter group
enum FilterType {
  chips,
  colorPicker,
  rangeSlider,
}

/// Represents a single group of filter options shown in the FilterBottomSheet.
/// Each group can have a different UI representation based on its [filterType].
class FilterGroupModel {
  /// Display label for the filter group (e.g., 'المقاس', 'اللون', 'السعر')
  final String filterName;

  /// Determines how the options are rendered in the UI
  final FilterType filterType;

  /// Available option values. For rangeSlider, use the [initialRange] instead.
  final List<String> options;

  /// If true, a user can select multiple values from this group (e.g., sizes S, M, L).
  /// If false, selecting a new value deselects the previous one (e.g., color).
  final bool isMultiSelect;

  /// Required for [FilterType.rangeSlider]. Defines the initial min/max range.
  final RangeValues? initialRange;

  /// Maximum value for the range slider (e.g., max price)
  final double? rangeMax;

  const FilterGroupModel({
    required this.filterName,
    required this.filterType,
    this.options = const [],
    this.isMultiSelect = false,
    this.initialRange,
    this.rangeMax,
  }) : assert(
          filterType != FilterType.rangeSlider || initialRange != null,
          'initialRange is required for rangeSlider type',
        );

  /// Builds a standard product filter configuration for a category screen.
  /// This is the default set of filters used when no backend config is available.
  static List<FilterGroupModel> defaultProductFilters() {
    return [
      const FilterGroupModel(
        filterName: 'نوع المتجر',
        filterType: FilterType.chips,
        options: ['متجر فعلي', 'أونلاين'],
        isMultiSelect: false,
      ),
      const FilterGroupModel(
        filterName: 'المقاس',
        filterType: FilterType.chips,
        options: ['XS', 'S', 'M', 'L', 'XL', 'XXL'],
        isMultiSelect: true,
      ),
      FilterGroupModel(
        filterName: 'اللون',
        filterType: FilterType.colorPicker,
        options: [
          '#E8453C', // Coral Red
          '#202644', // Navy Blue
          '#93D5E3', // Teal
          '#FFFFFF', // White
          '#000000', // Black
          '#F5E642', // Yellow
          '#4CAF50', // Green
          '#FF9800', // Orange
        ],
        isMultiSelect: true,
      ),
      const FilterGroupModel(
        filterName: 'السعر (دينار أردني)',
        filterType: FilterType.rangeSlider,
        initialRange: RangeValues(0, 200),
        rangeMax: 500,
      ),
    ];
  }
}
