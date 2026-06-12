import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../core/theme/app_colors.dart';

class StickyFiltersBar extends StatefulWidget {
  final List<String> availableFilters;
  final List<String> selectedFilters;
  final Function(List<String>) onFiltersChanged;

  const StickyFiltersBar({
    super.key,
    required this.availableFilters,
    required this.selectedFilters,
    required this.onFiltersChanged,
  });

  @override
  State<StickyFiltersBar> createState() => _StickyFiltersBarState();
}

class _StickyFiltersBarState extends State<StickyFiltersBar> {
  void _toggleFilter(String filter) {
    final updatedFilters = List<String>.from(widget.selectedFilters);
    if (updatedFilters.contains(filter)) {
      updatedFilters.remove(filter);
    } else {
      updatedFilters.add(filter);
    }
    widget.onFiltersChanged(updatedFilters);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 48.h,
      color: Colors.white,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
        itemCount: widget.availableFilters.length,
        separatorBuilder: (_, __) => SizedBox(width: 8.w),
        itemBuilder: (context, index) {
          final filter = widget.availableFilters[index];
          final isSelected = widget.selectedFilters.contains(filter);

          return GestureDetector(
            onTap: () {
              // Add light haptic feedback if desired
              _toggleFilter(filter);
            },
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 4.h),
              decoration: BoxDecoration(
                color: isSelected ? AppColors.primaryColor : Colors.white,
                borderRadius: BorderRadius.circular(20.r),
                border: Border.all(
                  color: isSelected ? AppColors.primaryColor : AppColors.neutral300,
                ),
              ),
              child: Center(
                child: Text(
                  filter,
                  style: GoogleFonts.cairo(
                    fontSize: 12.sp,
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                    color: isSelected ? Colors.white : AppColors.neutral700,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
