// lib/features/admin/widgets/store_pie_chart.dart
// Pie Chart Widget for Store Success/Failure Rates

import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class StorePieChart extends StatelessWidget {
  final int successfulOrders;
  final int failedOrders;

  const StorePieChart({
    super.key,
    required this.successfulOrders,
    required this.failedOrders,
  });

  @override
  Widget build(BuildContext context) {
    final total = successfulOrders + failedOrders;

    if (total == 0) {
      return const SizedBox.shrink();
    }

    return SizedBox(
      height: 200,
      child: Row(
        children: [
          Expanded(
            child: PieChart(
              PieChartData(
                sections: [
                  PieChartSectionData(
                    value: successfulOrders.toDouble(),
                    title:
                        '${((successfulOrders / total) * 100).toStringAsFixed(0)}%',
                    color: Colors.green,
                    radius: 60,
                    titleStyle: GoogleFonts.cairo(
                      fontSize: 14.sp,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                  PieChartSectionData(
                    value: failedOrders.toDouble(),
                    title:
                        '${((failedOrders / total) * 100).toStringAsFixed(0)}%',
                    color: Colors.red,
                    radius: 60,
                    titleStyle: GoogleFonts.cairo(
                      fontSize: 14.sp,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ],
                sectionsSpace: 2,
                centerSpaceRadius: 30,
                borderData: FlBorderData(show: false),
              ),
            ),
          ),
          SizedBox(width: 24.w),
          // Legend
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _LegendItem(
                color: Colors.green,
                label: 'ناجحة',
                value: successfulOrders,
              ),
              SizedBox(height: 12.h),
              _LegendItem(
                color: Colors.red,
                label: 'فاشلة',
                value: failedOrders,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════
// LEGEND ITEM
// ═══════════════════════════════════════════════════════════════════════

class _LegendItem extends StatelessWidget {
  final Color color;
  final String label;
  final int value;

  const _LegendItem({
    required this.color,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 16,
          height: 16,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(4.r),
          ),
        ),
        SizedBox(width: 8.w),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: GoogleFonts.cairo(
                fontSize: 13.sp,
                color: Colors.grey[600],
              ),
            ),
            Text(
              value.toString(),
              style: GoogleFonts.cairo(
                fontSize: 16.sp,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
