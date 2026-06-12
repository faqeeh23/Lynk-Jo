import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/models/filter_group_model.dart';
import '../../core/theme/app_colors.dart';
import 'dynamic_filter_section.dart';

/// Shows a premium modal bottom sheet with dynamic filter groups.
///
/// Uses **temporary state** — the parent screen is NEVER mutated until
/// the user explicitly taps "تطبيق الفلاتر". "مسح الكل" clears only
/// the local copy of selected filters.
///
/// Usage:
/// ```dart
/// FilterBottomSheet.show(
///   context,
///   filterGroups: FilterGroupModel.defaultProductFilters(),
///   initialFilters: _appliedFilters,
///   onApplyFilters: (filters) {
///     setState(() => _appliedFilters = filters);
///   },
/// );
/// ```
class FilterBottomSheet extends StatefulWidget {
  final List<FilterGroupModel> filterGroups;
  final Map<String, dynamic> initialFilters;
  final void Function(Map<String, dynamic> selectedFilters) onApplyFilters;

  const FilterBottomSheet({
    super.key,
    required this.filterGroups,
    required this.initialFilters,
    required this.onApplyFilters,
  });

  /// Convenience method to show the bottom sheet
  static void show(
    BuildContext context, {
    required List<FilterGroupModel> filterGroups,
    required Map<String, dynamic> initialFilters,
    required void Function(Map<String, dynamic>) onApplyFilters,
  }) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => FilterBottomSheet(
        filterGroups: filterGroups,
        initialFilters: Map<String, dynamic>.from(initialFilters),
        onApplyFilters: onApplyFilters,
      ),
    );
  }

  @override
  State<FilterBottomSheet> createState() => _FilterBottomSheetState();
}

class _FilterBottomSheetState extends State<FilterBottomSheet> {
  // 🔑 TEMPORARY state — never escapes to parent until Apply is tapped
  late Map<String, dynamic> _tempFilters;

  @override
  void initState() {
    super.initState();
    // Deep-copy to avoid aliasing the parent's map (clone nested Lists too)
    _tempFilters = _deepCopyFilters(widget.initialFilters);
  }

  void _onFilterChanged(String groupName, dynamic value) {
    setState(() {
      if (value == null) {
        _tempFilters.remove(groupName);
      } else {
        _tempFilters[groupName] = value;
      }
    });
  }

  void _clearAll() {
    setState(() {
      _tempFilters.clear();
    });
  }

  void _applyFilters() {
    // Build API-ready payload: deep-copy and serialize RangeValues
    final payload = _deepCopyFilters(_tempFilters);
    for (final key in payload.keys.toList()) {
      final v = payload[key];
      if (v is RangeValues) {
        payload[key] = {'min': v.start.round(), 'max': v.end.round()};
      }
    }
    widget.onApplyFilters(payload);
    Navigator.of(context).pop();
  }

  int get _activeFilterCount {
    int count = 0;
    for (final v in _tempFilters.values) {
      if (v == null) continue;
      if (v is List && v.isEmpty) continue;
      count++;
    }
    return count;
  }

  /// Creates a deep copy of a filters map, cloning nested [List] values
  /// to prevent aliasing between parent and bottom sheet state.
  static Map<String, dynamic> _deepCopyFilters(Map<String, dynamic> source) {
    return source.map((key, value) {
      if (value is List) {
        return MapEntry(key, List<dynamic>.from(value));
      }
      return MapEntry(key, value);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: DraggableScrollableSheet(
        initialChildSize: 0.8,
        minChildSize: 0.4,
        maxChildSize: 0.95,
        expand: false,
        builder: (context, scrollController) {
          return Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
            ),
            child: Column(
              children: [
                // ── Drag Handle ──────────────────────────────────────
                SizedBox(height: 12.h),
                Center(
                  child: Container(
                    width: 40.w,
                    height: 4.h,
                    decoration: BoxDecoration(
                      color: AppColors.neutral300,
                      borderRadius: BorderRadius.circular(2.r),
                    ),
                  ),
                ),
                SizedBox(height: 16.h),

                // ── Header ───────────────────────────────────────────
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 20.w),
                  child: Row(
                    children: [
                      // Clear All — far right in RTL = start
                      TextButton(
                        onPressed: _activeFilterCount > 0 ? _clearAll : null,
                        style: TextButton.styleFrom(
                          padding: EdgeInsets.zero,
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        child: Text(
                          'مسح الكل',
                          style: GoogleFonts.cairo(
                            fontSize: 13.sp,
                            fontWeight: FontWeight.w600,
                            color: _activeFilterCount > 0
                                ? const Color(0xFFE8453C)
                                : AppColors.neutral400,
                          ),
                        ),
                      ),

                      // Title centered
                      Expanded(
                        child: Text(
                          'تصفية',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.cairo(
                            fontSize: 17.sp,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primaryColor,
                          ),
                        ),
                      ),

                      // Close button
                      GestureDetector(
                        onTap: () => Navigator.of(context).pop(),
                        child: Icon(
                          Icons.close_rounded,
                          size: 22.sp,
                          color: AppColors.neutral500,
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: 8.h),
                Divider(color: AppColors.neutral100, height: 1),

                // ── Scrollable Filter Body ────────────────────────────
                Expanded(
                  child: SingleChildScrollView(
                    controller: scrollController,
                    padding: EdgeInsets.fromLTRB(20.w, 20.h, 20.w, 16.h),
                    child: DynamicFilterSection(
                      filterGroups: widget.filterGroups,
                      tempFilters: _tempFilters,
                      onFilterChanged: _onFilterChanged,
                    ),
                  ),
                ),

                // ── Sticky Footer — Apply Button ──────────────────────
                SafeArea(
                  top: false,
                  child: Container(
                    padding:
                        EdgeInsets.symmetric(horizontal: 20.w, vertical: 12.h),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      border: Border(
                        top: BorderSide(
                            color: AppColors.neutral100, width: 1),
                      ),
                    ),
                    child: SizedBox(
                      width: double.infinity,
                      height: 52.h,
                      child: ElevatedButton(
                        onPressed: _applyFilters,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primaryColor,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12.r),
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              'تطبيق الفلاتر',
                              style: GoogleFonts.cairo(
                                fontSize: 15.sp,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                            if (_activeFilterCount > 0) ...[
                              SizedBox(width: 8.w),
                              Container(
                                padding: EdgeInsets.symmetric(
                                    horizontal: 8.w, vertical: 2.h),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.25),
                                  borderRadius: BorderRadius.circular(12.r),
                                ),
                                child: Text(
                                  '$_activeFilterCount',
                                  style: GoogleFonts.cairo(
                                    fontSize: 12.sp,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
