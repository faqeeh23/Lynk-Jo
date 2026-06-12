// lib/features/admin/admin_subscriptions_screen.dart
// Admin screen to manage all store subscriptions — view, extend, renew

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:heroicons/heroicons.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../core/theme/app_colors.dart';
import 'presentation/providers/admin_repository_provider.dart';

class AdminSubscriptionsScreen extends ConsumerStatefulWidget {
  const AdminSubscriptionsScreen({super.key});

  @override
  ConsumerState<AdminSubscriptionsScreen> createState() =>
      _AdminSubscriptionsScreenState();
}

class _AdminSubscriptionsScreenState
    extends ConsumerState<AdminSubscriptionsScreen>
    with SingleTickerProviderStateMixin {
  List<Map<String, dynamic>> _stores = [];
  bool _loading = true;
  String? _error;
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _fetchStores();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _fetchStores() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final result = await ref.read(adminRepositoryProvider).getSubscriptionStores();
      result.fold(
        (f) => setState(() {
          _error = f.message;
          _loading = false;
        }),
        (allStores) => setState(() {
          _stores = allStores;
          _loading = false;
        }),
      );
    } catch (e) {
      setState(() {
        _error = 'حدث خطأ أثناء جلب بيانات المتاجر';
        _loading = false;
      });
    }
  }

  /// Filter stores by subscription status
  List<Map<String, dynamic>> _filterStores(String tab) {
    switch (tab) {
      case 'all':
        return _stores;
      case 'active':
        return _stores
            .where((s) =>
                s['subscription_status'] == 'active' &&
                s['subscription_end'] != null)
            .toList();
      case 'expiring':
        return _stores.where((s) {
          final endStr = s['subscription_end'];
          if (endStr == null) return false;
          try {
            final end = DateTime.parse(endStr);
            final days = end.difference(DateTime.now()).inDays;
            return days >= 0 && days <= 7;
          } catch (_) {
            return false;
          }
        }).toList();
      case 'inactive':
        return _stores
            .where((s) =>
                s['subscription_status'] == 'inactive' ||
                s['subscription_status'] == 'grace_period')
            .toList();
      default:
        return _stores;
    }
  }

  Future<void> _showExtendDialog(Map<String, dynamic> store) async {
    String selectedMonths = '1';
    await showDialog(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20.r)),
          title: Text(
            'تمديد اشتراك ${store['name']}',
            style:
                GoogleFonts.cairo(fontWeight: FontWeight.bold, fontSize: 16.sp),
          ),
          content: StatefulBuilder(
            builder: (context, setDialogState) {
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _buildSubInfo(store),
                  SizedBox(height: 16.h),
                  DropdownButtonFormField<String>(
                    initialValue: selectedMonths,
                    decoration: InputDecoration(
                      labelText: 'مدة التمديد',
                      labelStyle: GoogleFonts.cairo(),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12.r),
                      ),
                      contentPadding: EdgeInsets.symmetric(
                          horizontal: 16.w, vertical: 12.h),
                    ),
                    items: [
                      DropdownMenuItem(
                          value: '1',
                          child: Text('شهر واحد', style: GoogleFonts.cairo())),
                      DropdownMenuItem(
                          value: '3',
                          child: Text('3 أشهر', style: GoogleFonts.cairo())),
                      DropdownMenuItem(
                          value: '6',
                          child: Text('6 أشهر', style: GoogleFonts.cairo())),
                      DropdownMenuItem(
                          value: '12',
                          child: Text('سنة كاملة', style: GoogleFonts.cairo())),
                    ],
                    onChanged: (v) =>
                        setDialogState(() => selectedMonths = v ?? '1'),
                  ),
                ],
              );
            },
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text('إلغاء',
                  style: GoogleFonts.cairo(color: AppColors.neutral500)),
            ),
            ElevatedButton(
              onPressed: () async {
                Navigator.pop(ctx);
                await _extendSubscription(store['id'], selectedMonths);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryColor,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12.r)),
              ),
              child: Text('تمديد',
                  style: GoogleFonts.cairo(fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSubInfo(Map<String, dynamic> store) {
    final status = store['subscription_status'] ?? 'لا يوجد';
    final endStr = store['subscription_end'];
    String endLabel = '—';
    String daysLabel = '—';

    if (endStr != null) {
      try {
        final end = DateTime.parse(endStr);
        endLabel =
            '${end.year}/${end.month.toString().padLeft(2, '0')}/${end.day.toString().padLeft(2, '0')}';
        final days = end.difference(DateTime.now()).inDays;
        daysLabel = '$days يوم';
      } catch (_) {}
    }

    final statusColor = status == 'active'
        ? const Color(0xFF10B981)
        : status == 'grace_period'
            ? const Color(0xFFF59E0B)
            : const Color(0xFFEF4444);
    final statusLabel = status == 'active'
        ? 'نشط'
        : status == 'grace_period'
            ? 'فترة سماح'
            : status == 'inactive'
                ? 'غير نشط'
                : 'بدون اشتراك';

    return Container(
      padding: EdgeInsets.all(12.w),
      decoration: BoxDecoration(
        color: const Color(0xFFF9FAFB),
        borderRadius: BorderRadius.circular(12.r),
      ),
      child: Column(
        children: [
          _infoRow('الحالة', statusLabel, statusColor),
          SizedBox(height: 6.h),
          _infoRow('تاريخ الانتهاء', endLabel, AppColors.neutral700),
          SizedBox(height: 6.h),
          _infoRow('الأيام المتبقية', daysLabel, AppColors.neutral700),
        ],
      ),
    );
  }

  Widget _infoRow(String label, String value, Color valueColor) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label,
            style: GoogleFonts.cairo(
                fontSize: 12.sp, color: AppColors.neutral500)),
        Text(value,
            style: GoogleFonts.cairo(
                fontSize: 12.sp,
                fontWeight: FontWeight.w700,
                color: valueColor)),
      ],
    );
  }

  Future<void> _extendSubscription(String storeId, String months) async {
    final result = await ref
        .read(adminRepositoryProvider)
        .updateStoreSubscription(storeId, {'subscription_months': months});
    if (mounted) {
      result.fold(
        (f) => ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('فشل تمديد الاشتراك ❌', style: GoogleFonts.cairo()),
            backgroundColor: AppColors.errorColor,
          ),
        ),
        (_) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('تم تمديد الاشتراك بنجاح ✅',
                  style: GoogleFonts.cairo(fontWeight: FontWeight.bold)),
              backgroundColor: AppColors.successColor,
            ),
          );
          _fetchStores();
        },
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFFF3F4F6),
        body: SafeArea(
          child: Column(
            children: [
              // Header
              Padding(
                padding: EdgeInsets.fromLTRB(20.w, 16.h, 20.w, 0),
                child: _buildHeader(),
              ),
              SizedBox(height: 16.h),

              // Tab Bar
              Container(
                margin: EdgeInsets.symmetric(horizontal: 20.w),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14.r),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.04),
                      blurRadius: 10,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: TabBar(
                  controller: _tabController,
                  labelStyle: GoogleFonts.cairo(
                      fontSize: 12.sp, fontWeight: FontWeight.w800),
                  unselectedLabelStyle: GoogleFonts.cairo(
                      fontSize: 12.sp, fontWeight: FontWeight.w500),
                  labelColor: AppColors.primaryColor,
                  unselectedLabelColor: AppColors.neutral400,
                  indicatorColor: AppColors.primaryColor,
                  indicatorSize: TabBarIndicatorSize.label,
                  dividerColor: Colors.transparent,
                  tabs: const [
                    Tab(text: 'الكل'),
                    Tab(text: 'نشط'),
                    Tab(text: 'ينتهي قريباً'),
                    Tab(text: 'معطل'),
                  ],
                ),
              ),
              SizedBox(height: 16.h),

              // Content
              Expanded(
                child: _loading
                    ? const Center(
                        child: CircularProgressIndicator(
                            color: AppColors.primaryColor))
                    : _error != null
                        ? _buildErrorState()
                        : TabBarView(
                            controller: _tabController,
                            children: [
                              _buildStoreList('all'),
                              _buildStoreList('active'),
                              _buildStoreList('expiring'),
                              _buildStoreList('inactive'),
                            ],
                          ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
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
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'إدارة الاشتراكات',
                style: GoogleFonts.cairo(
                  fontSize: 20.sp,
                  fontWeight: FontWeight.w900,
                  color: AppColors.neutral900,
                ),
              ),
              Text(
                'عرض وتمديد اشتراكات المتاجر',
                style: GoogleFonts.cairo(
                  fontSize: 12.sp,
                  fontWeight: FontWeight.w500,
                  color: AppColors.neutral500,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.error_outline,
              size: 48, color: AppColors.errorColor.withValues(alpha: 0.7)),
          SizedBox(height: 16.h),
          Text(_error!, style: GoogleFonts.cairo(color: AppColors.neutral700)),
          SizedBox(height: 16.h),
          ElevatedButton.icon(
            onPressed: _fetchStores,
            icon: const Icon(Icons.refresh, size: 18),
            label: Text('إعادة المحاولة',
                style: GoogleFonts.cairo(fontWeight: FontWeight.bold)),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryColor,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12.r)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStoreList(String tab) {
    final stores = _filterStores(tab);
    if (stores.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const HeroIcon(HeroIcons.inbox, size: 48, color: AppColors.neutral300),
            SizedBox(height: 12.h),
            Text(
              'لا توجد متاجر في هذا القسم',
              style: GoogleFonts.cairo(
                  fontSize: 14.sp, color: AppColors.neutral400),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _fetchStores,
      color: AppColors.primaryColor,
      child: ListView.separated(
        padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 4.h),
        itemCount: stores.length,
        separatorBuilder: (_, __) => SizedBox(height: 12.h),
        itemBuilder: (context, index) => _StoreSubscriptionCard(
          store: stores[index],
          onExtend: () => _showExtendDialog(stores[index]),
        ),
      ),
    );
  }
}

// ─── Store Subscription Card ─────────────────────────────────────────────────

class _StoreSubscriptionCard extends StatelessWidget {
  final Map<String, dynamic> store;
  final VoidCallback onExtend;

  const _StoreSubscriptionCard({required this.store, required this.onExtend});

  @override
  Widget build(BuildContext context) {
    final name = store['name'] ?? 'متجر بدون اسم';
    final logo = store['logoUrl'];
    final status = store['subscription_status'] ?? 'none';
    final endStr = store['subscription_end'];
    final package = store['package'] ?? 'standard';

    // Calculate days remaining
    int? daysRemaining;
    if (endStr != null) {
      try {
        final end = DateTime.parse(endStr);
        daysRemaining = end.difference(DateTime.now()).inDays;
      } catch (_) {}
    }

    // Status config
    final isLifetime = endStr == null && status != 'inactive';
    Color statusColor;
    String statusLabel;
    IconData statusIcon;

    if (isLifetime) {
      statusColor = const Color(0xFF6366F1);
      statusLabel = 'بدون حد';
      statusIcon = Icons.all_inclusive;
    } else if (status == 'active') {
      if (daysRemaining != null && daysRemaining <= 7) {
        statusColor = const Color(0xFFF59E0B);
        statusLabel = 'ينتهي قريباً';
        statusIcon = Icons.warning_amber_rounded;
      } else {
        statusColor = const Color(0xFF10B981);
        statusLabel = 'نشط';
        statusIcon = Icons.check_circle;
      }
    } else if (status == 'grace_period') {
      statusColor = const Color(0xFFF59E0B);
      statusLabel = 'فترة سماح';
      statusIcon = Icons.warning_amber_rounded;
    } else {
      statusColor = const Color(0xFFEF4444);
      statusLabel = 'غير نشط';
      statusIcon = Icons.block;
    }

    // Package label
    final pkgLabels = {
      'standard': 'أساسي',
      'pro': 'برو',
      'premium': 'بريميوم',
    };

    return Container(
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18.r),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          // Top: Logo + Name + Status badge
          Row(
            children: [
              // Store logo
              ClipRRect(
                borderRadius: BorderRadius.circular(12.r),
                child: logo != null
                    ? Image.network(
                        logo,
                        width: 48,
                        height: 48,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => _placeholderLogo(),
                      )
                    : _placeholderLogo(),
              ),
              SizedBox(width: 12.w),
              // Name + Package
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: GoogleFonts.cairo(
                        fontSize: 14.sp,
                        fontWeight: FontWeight.w800,
                        color: AppColors.neutral900,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      pkgLabels[package] ?? package,
                      style: GoogleFonts.cairo(
                        fontSize: 11.sp,
                        color: AppColors.neutral400,
                      ),
                    ),
                  ],
                ),
              ),
              // Status badge
              Container(
                padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10.r),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(statusIcon, size: 14, color: statusColor),
                    SizedBox(width: 4.w),
                    Text(
                      statusLabel,
                      style: GoogleFonts.cairo(
                        fontSize: 11.sp,
                        fontWeight: FontWeight.w800,
                        color: statusColor,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          SizedBox(height: 12.h),

          // Bottom: Days remaining + Expiry date + Extend button
          Row(
            children: [
              // Days remaining
              if (daysRemaining != null) ...[
                _infoChip(
                  icon: Icons.timer_outlined,
                  label: '$daysRemaining يوم',
                  color: daysRemaining <= 3
                      ? const Color(0xFFEF4444)
                      : daysRemaining <= 7
                          ? const Color(0xFFF59E0B)
                          : const Color(0xFF10B981),
                ),
                SizedBox(width: 8.w),
              ],
              // Expiry date
              if (endStr != null)
                _infoChip(
                  icon: Icons.calendar_today_outlined,
                  label: _formatDate(endStr),
                  color: AppColors.neutral500,
                ),
              const Spacer(),
              // Extend button
              SizedBox(
                height: 34,
                child: ElevatedButton.icon(
                  onPressed: onExtend,
                  icon: const Icon(Icons.add, size: 16),
                  label: Text('تمديد',
                      style: GoogleFonts.cairo(
                          fontSize: 12.sp, fontWeight: FontWeight.w800)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryColor,
                    foregroundColor: Colors.white,
                    padding: EdgeInsets.symmetric(horizontal: 14.w),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10.r)),
                    elevation: 0,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _infoChip(
      {required IconData icon, required String label, required Color color}) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(8.r),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: color),
          SizedBox(width: 4.w),
          Text(
            label,
            style: GoogleFonts.cairo(
                fontSize: 11.sp, fontWeight: FontWeight.w600, color: color),
          ),
        ],
      ),
    );
  }

  Widget _placeholderLogo() {
    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        color: AppColors.neutral100,
        borderRadius: BorderRadius.circular(12.r),
      ),
      child: const Icon(Icons.store, color: AppColors.neutral400, size: 24),
    );
  }

  String _formatDate(String? isoDate) {
    if (isoDate == null) return '—';
    try {
      final date = DateTime.parse(isoDate);
      return '${date.month}/${date.day}';
    } catch (_) {
      return isoDate;
    }
  }
}
