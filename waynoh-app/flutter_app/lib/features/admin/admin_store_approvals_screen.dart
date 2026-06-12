import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:heroicons/heroicons.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../core/theme/app_colors.dart';
import 'providers/admin_misc_providers.dart';

class AdminStoreApprovalsScreen extends HookConsumerWidget {
  const AdminStoreApprovalsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pendingAsync = ref.watch(pendingStoresProvider);
    final pendingStores = useState<List<Map<String, dynamic>>>(
        pendingAsync.value ?? []);

    // Sync local state when provider resolves
    ref.listen(pendingStoresProvider, (_, next) {
      next.whenData((stores) => pendingStores.value = stores);
    });

    final isLoading = useState(pendingAsync.isLoading);

    Future<void> loadPendingStores() async {
      isLoading.value = true;
      ref.invalidate(pendingStoresProvider);
      isLoading.value = false;
    }

    useEffect(() {
      loadPendingStores();
      return null;
    }, []);

    Future<void> approveStore(String storeId) async {
      await ref.read(storeApprovalProvider.notifier).approve(storeId);
      pendingStores.value =
          pendingStores.value.where((s) => s['id'] != storeId).toList();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('تم قبول المتجر بنجاح'),
            backgroundColor: Colors.green,
          ),
        );
      }
    }

    Future<void> rejectStore(String storeId) async {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16.r),
          ),
          title: Text('رفض المتجر',
              style: GoogleFonts.cairo(fontWeight: FontWeight.bold)),
          content: Text('هل أنت متأكد من رفض هذا المتجر؟',
              style: GoogleFonts.cairo()),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('إلغاء'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('رفض',
                  style: TextStyle(
                      color: Colors.red, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      );

      if (confirmed != true) return;

      await ref.read(storeApprovalProvider.notifier).reject(storeId);
      pendingStores.value =
          pendingStores.value.where((s) => s['id'] != storeId).toList();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('تم رفض المتجر'),
            backgroundColor: Colors.orange,
          ),
        );
      }
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        title: Text(
          'طلبات المتاجر',
          style: GoogleFonts.cairo(
            fontWeight: FontWeight.w800,
            color: const Color(0xFF1E293B),
            fontSize: 18.sp,
          ),
        ),
        leading: IconButton(
          onPressed: () => context.pop(),
          icon: const Icon(Icons.arrow_forward, color: Color(0xFF1E293B)),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(color: const Color(0xFFE2E8F0), height: 1),
        ),
      ),
      body: isLoading.value
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.primary500))
          : pendingStores.value.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const HeroIcon(HeroIcons.checkBadge,
                          size: 64, color: Color(0xFF22C55E)),
                      SizedBox(height: 16.h),
                      Text(
                        'لا توجد طلبات معلقة',
                        style: GoogleFonts.cairo(
                          fontSize: 18.sp,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF64748B),
                        ),
                      ),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: EdgeInsets.all(16.w),
                  itemCount: pendingStores.value.length,
                  itemBuilder: (ctx, index) {
                    final store = pendingStores.value[index];
                    return _PendingStoreCard(
                      store: store,
                      onApprove: () => approveStore(store['id']),
                      onReject: () => rejectStore(store['id']),
                    );
                  },
                ),
    );
  }
}

class _PendingStoreCard extends StatelessWidget {
  final Map<String, dynamic> store;
  final VoidCallback onApprove;
  final VoidCallback onReject;

  const _PendingStoreCard({
    required this.store,
    required this.onApprove,
    required this.onReject,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: EdgeInsets.only(bottom: 12.h),
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16.r),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          // Store name and logo
          Row(
            children: [
              // Approve / Reject buttons
              Row(
                children: [
                  _ActionButton(
                    label: 'قبول',
                    color: const Color(0xFF22C55E),
                    icon: HeroIcons.check,
                    onTap: onApprove,
                  ),
                  SizedBox(width: 8.w),
                  _ActionButton(
                    label: 'رفض',
                    color: const Color(0xFFEF4444),
                    icon: HeroIcons.xMark,
                    onTap: onReject,
                  ),
                ],
              ),
              const Spacer(),
              // Info
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    store['name'] ?? '—',
                    style: GoogleFonts.cairo(
                      fontSize: 16.sp,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF1E293B),
                    ),
                  ),
                  SizedBox(height: 2.h),
                  Text(
                    store['email'] ?? '—',
                    style: GoogleFonts.cairo(
                      fontSize: 12.sp,
                      color: const Color(0xFF94A3B8),
                    ),
                  ),
                ],
              ),
              SizedBox(width: 12.w),
              // Logo
              CircleAvatar(
                radius: 24,
                backgroundColor: const Color(0xFFF1F5F9),
                backgroundImage: (store['logoUrl'] != null &&
                        (store['logoUrl'] as String).isNotEmpty)
                    ? NetworkImage(store['logoUrl'])
                    : null,
                child: (store['logoUrl'] == null ||
                        (store['logoUrl'] as String).isEmpty)
                    ? const HeroIcon(HeroIcons.buildingStorefront,
                        color: Color(0xFF94A3B8), size: 20)
                    : null,
              ),
            ],
          ),
          SizedBox(height: 8.h),
          // Package badge
          Container(
            padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 3.h),
            decoration: BoxDecoration(
              color: const Color(0xFFEFF6FF),
              borderRadius: BorderRadius.circular(8.r),
            ),
            child: Text(
              'باقة: ${store['package'] ?? 'standard'}',
              style: GoogleFonts.cairo(
                fontSize: 11.sp,
                color: const Color(0xFF3B82F6),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  final String label;
  final Color color;
  final HeroIcons icon;
  final VoidCallback onTap;

  const _ActionButton({
    required this.label,
    required this.color,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 6.h),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(8.r),
          border: Border.all(color: color.withValues(alpha: 0.3)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: GoogleFonts.cairo(
                fontSize: 12.sp,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
            SizedBox(width: 4.w),
            HeroIcon(icon, size: 14, color: color),
          ],
        ),
      ),
    );
  }
}
