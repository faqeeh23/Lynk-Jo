import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/models/filter_group_model.dart';
import '../../core/theme/app_colors.dart';

/// Renders a list of [FilterGroupModel] items as a scrollable section.
/// Used inside [FilterBottomSheet].
///
/// [tempFilters] is the mutable map that holds the current (uncommitted) selections.
/// [onFilterChanged] fires every time a user toggles a chip, color, or slider.
class DynamicFilterSection extends StatelessWidget {
  final List<FilterGroupModel> filterGroups;
  final Map<String, dynamic> tempFilters;
  final void Function(String groupName, dynamic value) onFilterChanged;

  const DynamicFilterSection({
    super.key,
    required this.filterGroups,
    required this.tempFilters,
    required this.onFilterChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: filterGroups
          .map((group) => Padding(
                padding: EdgeInsets.only(bottom: 24.h),
                child: _buildGroup(context, group),
              ))
          .toList(),
    );
  }

  Widget _buildGroup(BuildContext context, FilterGroupModel group) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Group Title
        Text(
          group.filterName,
          style: GoogleFonts.cairo(
            fontSize: 15.sp,
            fontWeight: FontWeight.bold,
            color: AppColors.neutral900,
          ),
        ),
        SizedBox(height: 12.h),
        // Group Content by type
        switch (group.filterType) {
          FilterType.chips => _buildChips(group),
          FilterType.colorPicker => _buildColorPicker(group),
          FilterType.rangeSlider => _buildRangeSlider(group),
        },
        // Divider
        SizedBox(height: 8.h),
        Divider(color: AppColors.neutral100, height: 1),
      ],
    );
  }

  // ─── CHIPS ───────────────────────────────────────────────────────────
  Widget _buildChips(FilterGroupModel group) {
    final selected = _getSelectedList(group.filterName);

    return Wrap(
      spacing: 8.w,
      runSpacing: 8.h,
      children: group.options.map((opt) {
        final isActive = selected.contains(opt);
        return GestureDetector(
          onTap: () {
            if (group.isMultiSelect) {
              final newList = List<String>.from(selected);
              if (isActive) {
                newList.remove(opt);
              } else {
                newList.add(opt);
              }
              onFilterChanged(group.filterName, newList);
            } else {
              onFilterChanged(group.filterName, isActive ? null : opt);
            }
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
            decoration: BoxDecoration(
              color: isActive ? AppColors.primaryColor : const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(20.r),
              border: Border.all(
                color: isActive ? AppColors.primaryColor : AppColors.accentColor,
                width: 1.5,
              ),
            ),
            child: Text(
              opt,
              style: GoogleFonts.cairo(
                fontSize: 13.sp,
                fontWeight: isActive ? FontWeight.bold : FontWeight.w600,
                color: isActive ? Colors.white : AppColors.primaryColor,
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  // ─── COLOR PICKER ─────────────────────────────────────────────────────
  Widget _buildColorPicker(FilterGroupModel group) {
    final selected = _getSelectedList(group.filterName);

    return Wrap(
      spacing: 12.w,
      runSpacing: 12.h,
      children: group.options.map((hexColor) {
        final isActive = selected.contains(hexColor);
        Color color;
        try {
          color = Color(
              int.parse(hexColor.replaceFirst('#', '0xFF')));
        } catch (_) {
          color = Colors.grey;
        }

        return GestureDetector(
          onTap: () {
            if (group.isMultiSelect) {
              final newList = List<String>.from(selected);
              if (isActive) {
                newList.remove(hexColor);
              } else {
                newList.add(hexColor);
              }
              onFilterChanged(group.filterName, newList);
            } else {
              onFilterChanged(group.filterName, isActive ? null : hexColor);
            }
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            width: 38.w,
            height: 38.w,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              border: Border.all(
                color: isActive
                    ? AppColors.primaryColor
                    : AppColors.neutral300,
                width: isActive ? 3 : 1.5,
              ),
              boxShadow: isActive
                  ? [
                      BoxShadow(
                        color: color.withValues(alpha: 0.4),
                        blurRadius: 8,
                        spreadRadius: 2,
                      )
                    ]
                  : [],
            ),
            child: isActive
                ? Icon(
                    Icons.check_rounded,
                    size: 18.sp,
                    color: color.computeLuminance() > 0.5
                        ? Colors.black
                        : Colors.white,
                  )
                : null,
          ),
        );
      }).toList(),
    );
  }

  // ─── RANGE SLIDER ─────────────────────────────────────────────────────
  Widget _buildRangeSlider(FilterGroupModel group) {
    // Handle both RangeValues (from slider interaction) and Map (from serialized re-open)
    final raw = tempFilters[group.filterName];
    RangeValues? savedRange;
    if (raw is RangeValues) {
      savedRange = raw;
    } else if (raw is Map) {
      final min = (raw['min'] as num?)?.toDouble();
      final max = (raw['max'] as num?)?.toDouble();
      if (min != null && max != null) savedRange = RangeValues(min, max);
    }
    final range = savedRange ?? group.initialRange ?? const RangeValues(0, 100);
    final maxVal = group.rangeMax ?? 500;

    return Column(
      children: [
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 4.w),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _RangeLabel('${range.start.round()} د.أ'),
              _RangeLabel('${range.end.round()} د.أ'),
            ],
          ),
        ),
        SliderTheme(
          data: SliderThemeData(
            activeTrackColor: AppColors.accentColor,
            inactiveTrackColor: AppColors.neutral200,
            thumbColor: AppColors.primaryColor,
            overlayColor: AppColors.accentColor.withValues(alpha: 0.2),
            valueIndicatorColor: AppColors.primaryColor,
            trackHeight: 4,
          ),
          child: RangeSlider(
            values: range,
            min: 0,
            max: maxVal,
            divisions: (maxVal / 5).round(),
            labels: RangeLabels(
              '${range.start.round()} د.أ',
              '${range.end.round()} د.أ',
            ),
            onChanged: (newRange) {
              onFilterChanged(group.filterName, newRange);
            },
          ),
        ),
      ],
    );
  }

  // ─── HELPERS ──────────────────────────────────────────────────────────
  List<String> _getSelectedList(String groupName) {
    final val = tempFilters[groupName];
    if (val is List<String>) return val;
    if (val is String) return [val];
    return [];
  }
}

class _RangeLabel extends StatelessWidget {
  final String text;
  const _RangeLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
      decoration: BoxDecoration(
        color: AppColors.primaryColor,
        borderRadius: BorderRadius.circular(8.r),
      ),
      child: Text(
        text,
        style: GoogleFonts.cairo(
          fontSize: 12.sp,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
      ),
    );
  }
}
