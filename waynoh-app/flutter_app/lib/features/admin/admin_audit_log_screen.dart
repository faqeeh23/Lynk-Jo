import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:heroicons/heroicons.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../core/theme/app_colors.dart';
import 'providers/admin_misc_providers.dart';

// ──────────────────────────────────────────────────────────────────────
// Screen
// ──────────────────────────────────────────────────────────────────────

class AdminAuditLogScreen extends HookConsumerWidget {
  const AdminAuditLogScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final logsAsync = ref.watch(auditLogProvider);
    final searchCtrl = useTextEditingController();
    final filter = useState('');

    useEffect(() {
      searchCtrl.addListener(() => filter.value = searchCtrl.text.trim());
      return searchCtrl.dispose;
    }, []);

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppColors.backgroundColor,
        body: Stack(
          children: [
            // Background gradient
            Positioned.fill(
              child: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFFF3F4F6), Color(0xFFE5E7EB)],
                  ),
                ),
              ),
            ),
            SafeArea(
              child: Column(
                children: [
                  _buildHeader(context),
                  // Search bar
                  Padding(
                    padding:
                        EdgeInsets.symmetric(horizontal: 20.w, vertical: 8.h),
                    child: TextField(
                      controller: searchCtrl,
                      style: GoogleFonts.cairo(fontSize: 14.sp),
                      decoration: InputDecoration(
                        hintText: 'ابحث بالإجراء أو المعرّف…',
                        hintStyle: GoogleFonts.cairo(
                            fontSize: 13.sp, color: AppColors.neutral400),
                        prefixIcon: const Icon(Icons.search, size: 20),
                        filled: true,
                        fillColor: Colors.white,
                        contentPadding: EdgeInsets.symmetric(
                            horizontal: 16.w, vertical: 12.h),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14.r),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: logsAsync.when(
                      data: (logs) {
                        final shown = filter.value.isEmpty
                            ? logs
                            : logs
                                .where((l) =>
                                    (l['action'] ?? '')
                                        .toString()
                                        .contains(filter.value) ||
                                    (l['target_id'] ?? '')
                                        .toString()
                                        .contains(filter.value) ||
                                    (l['admin_id'] ?? '')
                                        .toString()
                                        .contains(filter.value))
                                .toList();

                        if (shown.isEmpty) {
                          return Center(
                            child: Text(
                              'لا توجد سجلات',
                              style: GoogleFonts.cairo(
                                fontSize: 16.sp,
                                color: AppColors.neutral500,
                              ),
                            ),
                          );
                        }

                        return ListView.builder(
                          padding: EdgeInsets.fromLTRB(20.w, 8.h, 20.w, 80.h),
                          physics: const BouncingScrollPhysics(),
                          itemCount: shown.length,
                          itemBuilder: (ctx, i) => _AuditLogTile(log: shown[i]),
                        );
                      },
                      loading: () =>
                          const Center(child: CircularProgressIndicator()),
                      error: (e, _) => Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const HeroIcon(HeroIcons.exclamationCircle,
                                size: 48, color: AppColors.errorColor),
                            SizedBox(height: 12.h),
                            Text(
                              'خطأ في تحميل السجلات',
                              style: GoogleFonts.cairo(
                                  fontSize: 16.sp, color: AppColors.errorColor),
                            ),
                            SizedBox(height: 12.h),
                            ElevatedButton(
                              onPressed: () =>
                                  ref.invalidate(auditLogProvider),
                              style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.primaryColor,
                                  foregroundColor: Colors.white),
                              child: Text('إعادة المحاولة',
                                  style: GoogleFonts.cairo()),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Padding(
      padding: EdgeInsets.all(20.w),
      child: Row(
        children: [
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: IconButton(
              icon: const HeroIcon(HeroIcons.arrowRight, size: 20),
              color: AppColors.neutral800,
              onPressed: () => context.pop(),
            ),
          ),
          SizedBox(width: 16.w),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'سجل النشاطات',
                style: GoogleFonts.cairo(
                  fontSize: 20.sp,
                  fontWeight: FontWeight.w900,
                  color: AppColors.neutral900,
                ),
              ),
              Text(
                'جميع إجراءات المشرفين',
                style: GoogleFonts.cairo(
                  fontSize: 12.sp,
                  color: AppColors.neutral500,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ──────────────────────────────────────────────────────────────────────
// Audit Log Tile
// ──────────────────────────────────────────────────────────────────────

class _AuditLogTile extends StatelessWidget {
  final Map<String, dynamic> log;
  const _AuditLogTile({required this.log});

  static const _actionColors = {
    'approve_store': Color(0xFF22C55E),
    'reject_store': Color(0xFFEF4444),
    'delete_product': Color(0xFFEF4444),
    'delete_store': Color(0xFFEF4444),
    'update_subscription': Color(0xFF3B82F6),
    'export_orders': Color(0xFF8B5CF6),
    'export_products': Color(0xFF8B5CF6),
  };

  Color _color(String action) =>
      _actionColors[action] ?? const Color(0xFF6B7280);

  @override
  Widget build(BuildContext context) {
    final action = log['action']?.toString() ?? '—';
    final adminId = log['admin_id']?.toString() ?? '—';
    final targetId = log['target_id']?.toString() ?? '';
    final createdAt = log['created_at']?.toString() ?? '';
    final color = _color(action);

    // Format date nicely if possible
    String displayDate = createdAt;
    try {
      final dt = DateTime.parse(createdAt).toLocal();
      displayDate =
          '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')} '
          '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
    } catch (_) {}

    return Container(
      margin: EdgeInsets.only(bottom: 10.h),
      padding: EdgeInsets.all(14.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16.r),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10.r),
            ),
            child: HeroIcon(
              HeroIcons.clipboardDocumentList,
              color: color,
              size: 20,
            ),
          ),
          SizedBox(width: 12.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  action,
                  style: GoogleFonts.cairo(
                    fontSize: 13.sp,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
                if (adminId.isNotEmpty)
                  Text(
                    'المشرف: $adminId',
                    style: GoogleFonts.cairo(
                      fontSize: 11.sp,
                      color: AppColors.neutral600,
                    ),
                  ),
                if (targetId.isNotEmpty)
                  Text(
                    'الهدف: $targetId',
                    style: GoogleFonts.cairo(
                      fontSize: 11.sp,
                      color: AppColors.neutral500,
                    ),
                  ),
              ],
            ),
          ),
          SizedBox(width: 8.w),
          Text(
            displayDate,
            style: GoogleFonts.cairo(
              fontSize: 10.sp,
              color: AppColors.neutral400,
            ),
            textAlign: TextAlign.end,
          ),
        ],
      ),
    );
  }
}
