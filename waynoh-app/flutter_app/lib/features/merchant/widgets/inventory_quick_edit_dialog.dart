import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:heroicons/heroicons.dart';
import '../../../core/exceptions/api_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../models/inventory.dart';
import '../services/inventory_api.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class InventoryQuickEditDialog extends StatefulWidget {
  final String productId;
  final String productName;
  final int currentStock;
  final InventoryApi inventoryApi;

  const InventoryQuickEditDialog({
    super.key,
    required this.productId,
    required this.productName,
    required this.currentStock,
    required this.inventoryApi,
  });

  @override
  State<InventoryQuickEditDialog> createState() =>
      _InventoryQuickEditDialogState();
}

class _InventoryQuickEditDialogState extends State<InventoryQuickEditDialog> {
  bool _isLoading = false;

  Future<void> _updateStock(InventoryAction action, int amount) async {
    if (widget.productId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('معرّف المنتج غير صالح'),
          backgroundColor: Color(0xFFEF4444),
        ),
      );
      return;
    }
    setState(() => _isLoading = true);
    // Capture while this route is still mounted; do not use [context] after pop.
    final messenger = ScaffoldMessenger.of(context);

    try {
      final update = InventoryUpdate(
        productId: widget.productId,
        quantity: amount,
        action: action,
        trackInventory: true,
      );

      await widget.inventoryApi.updateInventory(update);

      if (!mounted) return;
      Navigator.of(context).pop(true);
      messenger.showSnackBar(
        const SnackBar(
          content: Text('تم تحديث الكمية بنجاح'),
          backgroundColor: Color(0xFF10B981),
        ),
      );
    } on ApiException catch (e) {
      if (mounted) {
        messenger.showSnackBar(
          SnackBar(
            content: Text(e.arabicMessage),
            backgroundColor: const Color(0xFFEF4444),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        messenger.showSnackBar(
          SnackBar(
            content: Text('فشل التحديث: $e'),
            backgroundColor: const Color(0xFFEF4444),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24.r)),
      child: Container(
        padding: EdgeInsets.all(24.w),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close, color: Color(0xFF64748B)),
                ),
                Text(
                  'تحديث الكمية',
                  style: GoogleFonts.cairo(
                    fontSize: 18.sp,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFF1E293B),
                  ),
                ),
                SizedBox(width: 40.w),
              ],
            ),
            SizedBox(height: 16.h),

            // Product Name
            Text(
              widget.productName,
              style: GoogleFonts.cairo(
                fontSize: 14.sp,
                color: const Color(0xFF64748B),
              ),
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            SizedBox(height: 24.h),

            // Current Stock Display
            Container(
              padding: EdgeInsets.all(16.w),
              decoration: BoxDecoration(
                color: const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(16.r),
              ),
              child: Column(
                children: [
                  Text(
                    'الكمية الحالية',
                    style: GoogleFonts.cairo(
                      fontSize: 12.sp,
                      color: const Color(0xFF64748B),
                    ),
                  ),
                  SizedBox(height: 4.h),
                  Text(
                    '${widget.currentStock}',
                    style: GoogleFonts.cairo(
                      fontSize: 32.sp,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primary500,
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: 24.h),

            // Quick Actions
            Text(
              'إجراءات سريعة',
              style: GoogleFonts.cairo(
                fontSize: 14.sp,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: 12.h),

            // Quick Add/Subtract Buttons
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _QuickButton(
                  label: '+1',
                  enabled: !_isLoading,
                  onTap: () => _updateStock(InventoryAction.add, 1),
                  color: const Color(0xFF10B981),
                  icon: HeroIcons.plus,
                ),
                _QuickButton(
                  label: '+5',
                  enabled: !_isLoading,
                  onTap: () => _updateStock(InventoryAction.add, 5),
                  color: const Color(0xFF10B981),
                  icon: HeroIcons.plusCircle,
                ),
                _QuickButton(
                  label: '-5',
                  enabled: !_isLoading,
                  onTap: () => _updateStock(InventoryAction.subtract, 5),
                  color: const Color(0xFFF59E0B),
                  icon: HeroIcons.minusCircle,
                ),
                _QuickButton(
                  label: '-1',
                  enabled: !_isLoading,
                  onTap: () => _updateStock(InventoryAction.subtract, 1),
                  color: const Color(0xFFF59E0B),
                  icon: HeroIcons.minus,
                ),
              ],
            ),
            SizedBox(height: 16.h),

            // Set to Zero
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _isLoading
                    ? null
                    : () => _updateStock(InventoryAction.set, 0),
                style: OutlinedButton.styleFrom(
                  padding: EdgeInsets.symmetric(vertical: 14.h),
                  side: const BorderSide(color: Color(0xFFEF4444)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12.r),
                  ),
                ),
                icon: const HeroIcon(HeroIcons.xCircle,
                    size: 18, color: Color(0xFFEF4444)),
                label: Text(
                  'نفذت الكمية',
                  style: GoogleFonts.cairo(
                    color: const Color(0xFFEF4444),
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),

            if (_isLoading) ...[
              SizedBox(height: 16.h),
              const CircularProgressIndicator(color: AppColors.primary500),
            ],
          ],
        ),
      ),
    );
  }
}

class _QuickButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  final Color color;
  final HeroIcons icon;
  final bool enabled;

  const _QuickButton({
    required this.label,
    required this.onTap,
    required this.color,
    required this.icon,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: enabled ? 1 : 0.45,
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(12.r),
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(12.r),
          ),
          child: Column(
            children: [
              HeroIcon(icon, size: 20, color: color),
              SizedBox(height: 4.h),
              Text(
                label,
                style: GoogleFonts.cairo(
                  fontSize: 14.sp,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
