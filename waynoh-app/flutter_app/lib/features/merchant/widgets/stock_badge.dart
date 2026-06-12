import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:heroicons/heroicons.dart';
import '../models/inventory.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class StockBadge extends StatelessWidget {
  final int stockQuantity;
  final int threshold;
  final bool trackInventory;

  const StockBadge({
    super.key,
    required this.stockQuantity,
    this.threshold = 5,
    this.trackInventory = false,
  });

  @override
  Widget build(BuildContext context) {
    if (!trackInventory) {
      return const SizedBox.shrink();
    }

    final level = StockLevelExtension.fromQuantity(stockQuantity, threshold);
    final (color, icon) = _getStyleForLevel(level);

    return Container(
      padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8.r),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '$stockQuantity',
            style: GoogleFonts.cairo(
              fontSize: 12.sp,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          SizedBox(width: 4.w),
          HeroIcon(icon, size: 14, color: color),
        ],
      ),
    );
  }

  (Color, HeroIcons) _getStyleForLevel(StockLevel level) {
    switch (level) {
      case StockLevel.outOfStock:
        return (const Color(0xFFEF4444), HeroIcons.xCircle);
      case StockLevel.low:
        return (const Color(0xFFF59E0B), HeroIcons.exclamationTriangle);
      case StockLevel.medium:
        return (const Color(0xFF3B82F6), HeroIcons.archiveBox);
      case StockLevel.adequate:
        return (const Color(0xFF10B981), HeroIcons.checkCircle);
    }
  }
}
