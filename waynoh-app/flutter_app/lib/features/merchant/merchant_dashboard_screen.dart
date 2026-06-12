import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:heroicons/heroicons.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../../core/error/failures.dart';
import '../../core/providers/auth_provider.dart';
import '../../core/services/analytics_service.dart';
import '../../core/theme/app_colors.dart';
import 'presentation/providers/merchant_repository_provider.dart';
import 'merchant_inventory_screen.dart'; // F13
import 'merchant_reports_screen.dart';
import 'merchant_reviews_screen.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'widgets/sentiment_dashboard_widget.dart';

/// Dashboard lifecycle when loading store + analytics.
enum _MerchantDashPhase { loading, noStore, loadError, ready }

class MerchantDashboardScreen extends HookConsumerWidget {
  const MerchantDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authProvider);
    final user = authState.user;

    final store = useState<Map<String, dynamic>?>(null);
    final stats = useState({
      'products': 0,
      'followers': 0,
      'rating': 0.0,
      'views': 0,
    });
    final isLoading = useState(true);
    final isRefreshing = useState(false);
    final dashPhase = useState(_MerchantDashPhase.loading);
    final loadErrorMsg = useState<String?>(null);
    final isRetrying = useState(false);

    Future<void> loadData() async {
      if (user == null) return;
      if (loadErrorMsg.value != null) {
        isRetrying.value = true;
      }
      final hadStore = store.value != null;
      try {
        final uid = user['uid'] ?? user['id'] ?? '';
        debugPrint('🔍 Loading merchant dashboard for UID: $uid');

        final storeResult =
            await ref.read(merchantRepositoryProvider).getMyStore(uid);
        await storeResult.fold(
          (f) async {
            debugPrint('❌ getMyStore: ${f.message}');
            if (!hadStore) {
              if (f is NoMerchantStoreFailure) {
                dashPhase.value = _MerchantDashPhase.noStore;
                loadErrorMsg.value = null;
                if (!isRefreshing.value) {
                  ref.read(analyticsProvider).logMerchantNoStoreViewed();
                }
              } else {
                dashPhase.value = _MerchantDashPhase.loadError;
                loadErrorMsg.value = f.message;
              }
            }
          },
          (myStore) async {
            debugPrint('✅ Found store: ${myStore['name']} (ID: ${myStore['id']})');
            store.value = myStore;
            dashPhase.value = _MerchantDashPhase.ready;
            loadErrorMsg.value = null;
            final sid = myStore['id']?.toString() ?? '';

            final analyticsResult = await ref
                .read(merchantRepositoryProvider)
                .getStoreAnalytics(sid);

            analyticsResult.fold(
              (_) {
                // Fallback from store data
                stats.value = {
                  'products': 0,
                  'followers': myStore['followers_count'] ?? 0,
                  'rating': (myStore['rating'] ?? 0.0).toDouble(),
                  'views': 0,
                };
              },
              (data) {
                final analytics = data['analytics'] ?? data;
                stats.value = {
                  'products': analytics['total_products'] ?? 0,
                  'followers':
                      analytics['followers'] ?? myStore['followers_count'] ?? 0,
                  'rating': (analytics['rating'] ?? myStore['rating'] ?? 0.0)
                      .toDouble(),
                  'views': analytics['page_visits'] ?? 0,
                };
                debugPrint('✅ Stats loaded: ${stats.value}');
              },
            );
          },
        );
      } catch (e) {
        debugPrint('❌ Error loading merchant dashboard: $e');
        if (store.value == null) {
          dashPhase.value = _MerchantDashPhase.loadError;
          loadErrorMsg.value = e.toString();
        }
      } finally {
        isLoading.value = false;
        isRefreshing.value = false;
        isRetrying.value = false;
      }
    }

    useEffect(() {
      loadData();
      return null;
    }, [user != null]);

    if (isLoading.value) {
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const CircularProgressIndicator(color: AppColors.primary500),
              SizedBox(height: 15.h),
              const Text("جاري تحميل لوحة التحكم...",
                  style: TextStyle(fontFamily: 'Cairo')),
            ],
          ),
        ),
      );
    }

    if (dashPhase.value == _MerchantDashPhase.noStore) {
      return Scaffold(
        appBar: AppBar(
          elevation: 0,
          backgroundColor: Colors.white,
          leading: const BackButton(color: Colors.black),
        ),
        body: RefreshIndicator(
          onRefresh: () async {
            isRefreshing.value = true;
            await loadData();
          },
          child: ListView(
            padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 32.h),
            physics: const AlwaysScrollableScrollPhysics(),
            children: [
              _NoStoreHero(),
              SizedBox(height: 28.h),
              Text(
                'ابدأ البيع في دقائق',
                textAlign: TextAlign.center,
                style: GoogleFonts.cairo(
                  fontSize: 22.sp,
                  fontWeight: FontWeight.w800,
                  color: const Color(0xFF0F172A),
                ),
              ),
              SizedBox(height: 10.h),
              Text(
                'أنشئ متجرك لعرض منتجاتك وإدارة الطلبات والمتابعين من لوحة تحكم واحدة.',
                textAlign: TextAlign.center,
                style: GoogleFonts.cairo(
                  fontSize: 14.sp,
                  color: const Color(0xFF64748B),
                  height: 1.5,
                ),
              ),
              SizedBox(height: 32.h),
              FilledButton(
                onPressed: () {
                  ref
                      .read(analyticsProvider)
                      .logMerchantCreateStoreCtaTapped();
                  context.push('/merchant/create-store');
                },
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primary600,
                  padding: EdgeInsets.symmetric(vertical: 16.h, horizontal: 8.w),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16.r),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.add_business, color: Colors.white),
                    SizedBox(width: 10.w),
                    Text(
                      'إنشاء متجر',
                      style: GoogleFonts.cairo(
                        color: Colors.white,
                        fontSize: 16.sp,
                        fontWeight: FontWeight.w800,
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

    if (dashPhase.value == _MerchantDashPhase.loadError) {
      return Scaffold(
        appBar: AppBar(
          elevation: 0,
          backgroundColor: Colors.white,
          leading: const BackButton(color: Colors.black),
        ),
        body: Center(
          child: Padding(
            padding: EdgeInsets.all(24.w),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const HeroIcon(HeroIcons.exclamationTriangle,
                    size: 56, color: Color(0xFFF59E0B)),
                SizedBox(height: 16.h),
                Text(
                  'تعذر تحميل بيانات المتجر',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.cairo(
                    fontSize: 18.sp,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SizedBox(height: 8.h),
                Text(
                  loadErrorMsg.value ?? '',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.cairo(
                    fontSize: 13.sp,
                    color: const Color(0xFF64748B),
                  ),
                ),
                SizedBox(height: 24.h),
                if (isRetrying.value)
                  const CircularProgressIndicator(color: AppColors.primary500)
                else
                  FilledButton(
                    onPressed: loadData,
                    child: Text(
                      'إعادة المحاولة',
                      style: GoogleFonts.cairo(fontWeight: FontWeight.w700),
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
    }

    if (store.value == null) {
      return Scaffold(
        body: Center(
          child: Text(
            'جارٍ تجهيز لوحة التحكم…',
            style: GoogleFonts.cairo(
              color: const Color(0xFF64748B),
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: Column(
        children: [
          // Header with Store Info
          _MerchantHeader(store: store.value!),

          Expanded(
            child: RefreshIndicator(
              onRefresh: () async {
                isRefreshing.value = true;
                await loadData();
              },
              color: AppColors.primary500,
              child: SingleChildScrollView(
                padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 20.h),
                physics: const AlwaysScrollableScrollPhysics(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    // Stats Grid
                    _StatsGrid(stats: stats.value),

                    SizedBox(height: 20.h),

                    // AI Sentiment Dashboard
                    SentimentDashboardWidget(
                      storeId: store.value!['id'],
                    ),

                    SizedBox(height: 30.h),
                    Text(
                      "إدارة المتجر",
                      style: GoogleFonts.cairo(
                          fontSize: 18.sp,
                          fontWeight: FontWeight.bold,
                          color: const Color(0xFF1E293B)),
                    ),
                    SizedBox(height: 15.h),

                    // Action Grid
                    _ActionGrid(storeId: store.value!['id']),

                    SizedBox(height: 30.h),
                    // View Store Button
                    SizedBox(
                      width: double.infinity,
                      child: TextButton.icon(
                        onPressed: () =>
                            context.push('/store/${store.value!['id']}'),
                        style: TextButton.styleFrom(
                          backgroundColor:
                              AppColors.primary500.withValues(alpha: 0.1),
                          padding: EdgeInsets.symmetric(vertical: 16.h),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16.r)),
                        ),
                        icon: const HeroIcon(HeroIcons.eye,
                            size: 20, color: AppColors.primary500),
                        label: Text(
                          "معاينة متجري",
                          style: GoogleFonts.cairo(
                              fontSize: 16.sp,
                              fontWeight: FontWeight.bold,
                              color: AppColors.primary500),
                        ),
                      ),
                    ),
                    SizedBox(height: 50.h),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MerchantHeader extends StatelessWidget {
  final Map<String, dynamic> store;
  const _MerchantHeader({required this.store});

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 140),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColors.primary600, AppColors.primary800],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(30)),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: EdgeInsets.only(bottom: 8.h),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 10.w),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    IconButton(
                        onPressed: () => context.go('/'),
                        icon: const Icon(Icons.arrow_forward,
                            color: Colors.white)),
                    Text("لوحة التاجر",
                        style: GoogleFonts.cairo(
                            fontSize: 18.sp,
                            fontWeight: FontWeight.bold,
                            color: Colors.white)),
                    SizedBox(width: 48.w),
                  ],
                ),
              ),
              Container(
                margin: EdgeInsets.symmetric(horizontal: 20.w, vertical: 6.h),
                padding: EdgeInsets.all(12.w),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20.r),
                  boxShadow: [
                    BoxShadow(
                        color: Colors.black.withValues(alpha: 0.1),
                        blurRadius: 10,
                        offset: const Offset(0, 5))
                  ],
                ),
                child: Row(
                  textDirection: TextDirection.rtl,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(15.r),
                      child: Image.network(
                        store['logoUrl'] ?? 'https://placehold.co/100x100/png',
                        width: 55,
                        height: 55,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) => Container(
                          width: 55,
                          height: 55,
                          decoration: BoxDecoration(
                            color: Colors.grey[300],
                            borderRadius: BorderRadius.circular(15.r),
                          ),
                          child: const Icon(Icons.store,
                              color: Colors.grey, size: 30),
                        ),
                      ),
                    ),
                    SizedBox(width: 15.w),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(store['name'] ?? '',
                              style: GoogleFonts.cairo(
                                  fontSize: 17.sp, fontWeight: FontWeight.bold),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis),
                          Text(store['category'] ?? '',
                              style: GoogleFonts.cairo(
                                  fontSize: 11.sp, color: Colors.grey)),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Flexible(
                                child: Text("${store['rating'] ?? 'جديد'}",
                                    style: GoogleFonts.cairo(
                                        fontSize: 11.sp,
                                        fontWeight: FontWeight.bold,
                                        color: const Color(0xFFFFB800)),
                                    overflow: TextOverflow.ellipsis),
                              ),
                              SizedBox(width: 4.w),
                              const Icon(Icons.star,
                                  size: 13, color: Color(0xFFFFB800)),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatsGrid extends StatelessWidget {
  final Map<String, dynamic> stats;
  const _StatsGrid({required this.stats});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      direction: Axis.horizontal,
      textDirection: TextDirection.rtl,
      children: [
        _StatCard(
          label: "المنتجات",
          value: "${stats['products']}",
          icon: HeroIcons.squares2x2,
          color: AppColors.primary500,
          isPrimary: true,
        ),
        _StatCard(
          label: "مشاهدات",
          value: "${stats['views']}",
          icon: HeroIcons.eye,
          color: const Color(0xFFF59E0B),
        ),
        _StatCard(
          label: "متابعين",
          value: "${stats['followers']}",
          icon: HeroIcons.heart,
          color: const Color(0xFFEF4444),
        ),
        _StatCard(
          label: "التقييم",
          value: "${stats['rating']}",
          icon: HeroIcons.star,
          color: const Color(0xFF3B82F6),
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final HeroIcons icon;
  final Color color;
  final bool isPrimary;

  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
    this.isPrimary = false,
  });

  @override
  Widget build(BuildContext context) {
    final width = (MediaQuery.of(context).size.width - 50) / 2;
    return Container(
      width: width,
      padding: EdgeInsets.all(15.w),
      decoration: BoxDecoration(
        color: isPrimary ? color : Colors.white,
        borderRadius: BorderRadius.circular(16.r),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 10,
              offset: const Offset(0, 4))
        ],
      ),
      child: Column(
        children: [
          Container(
            padding: EdgeInsets.all(8.w),
            decoration: BoxDecoration(
              color: isPrimary
                  ? Colors.white.withValues(alpha: 0.2)
                  : color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12.r),
            ),
            child: HeroIcon(icon,
                size: 22, color: isPrimary ? Colors.white : color),
          ),
          SizedBox(height: 10.h),
          Text(value,
              style: GoogleFonts.cairo(
                  fontSize: 18.sp,
                  fontWeight: FontWeight.bold,
                  color: isPrimary ? Colors.white : const Color(0xFF1E293B))),
          Text(label,
              style: GoogleFonts.cairo(
                  fontSize: 11.sp,
                  color: isPrimary
                      ? Colors.white.withValues(alpha: 0.8)
                      : Colors.grey)),
        ],
      ),
    );
  }
}

class _ActionGrid extends StatelessWidget {
  final String storeId;
  const _ActionGrid({required this.storeId});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Primary Large Action
        _LargeActionCard(
          title: "منتجاتي",
          subtitle: "إضافة وتعديل المعروضات",
          icon: HeroIcons.shoppingBag,
          onTap: () => context.push('/merchant/products'),
        ),
        SizedBox(height: 15.h),
        Row(
          children: [
            _SmallActionCard(
              title: "الإعدادات",
              subtitle: "تعديل الملف",
              icon: HeroIcons.cog6Tooth,
              color: Colors.grey,
              onTap: () => context.push('/merchant/settings'),
            ),
            SizedBox(width: 15.w),
            _SmallActionCard(
              title: "العروض",
              subtitle: "إدارة الخصومات",
              icon: HeroIcons.ticket,
              color: const Color(0xFFEF4444),
              onTap: () => context.push('/merchant/offers'),
            ),
          ],
        ),
        SizedBox(height: 15.h),
        Row(
          children: [
            _SmallActionCard(
              title: "الطلبات",
              subtitle: "إدارة طلبات الزبائن",
              icon: HeroIcons.clipboardDocumentList,
              color: const Color(0xFF10B981),
              onTap: () => context.push('/merchant/orders'),
            ),
            SizedBox(width: 15.w),
            _SmallActionCard(
              title: "الرسائل",
              subtitle: "تواصل مع الزبائن",
              icon: HeroIcons.chatBubbleLeftRight,
              color: const Color(0xFF3B82F6),
              onTap: () => context.push('/merchant/messages'),
            ),
          ],
        ),
        SizedBox(height: 15.h),
        Row(
          children: [
            _SmallActionCard(
              title: "أسعار التوصيل",
              subtitle: "حسب المحافظة",
              icon: HeroIcons.truck,
              color: const Color(0xFFF59E0B),
              onTap: () => context.push('/merchant/delivery-fees'),
            ),
            SizedBox(width: 15.w),
            _SmallActionCard(
              title: "الاشتراك",
              subtitle: "إدارة اشتراكك",
              icon: HeroIcons.creditCard,
              color: const Color(0xFF059669),
              onTap: () => context.push('/merchant/subscription'),
            ),
          ],
        ),
        SizedBox(height: 15.h),
        Row(
          children: [
            _SmallActionCard(
              title: "التقارير",
              subtitle: "الإيرادات والإحصائيات",
              icon: HeroIcons.chartBar,
              color: const Color(0xFF6366F1),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => MerchantReportsScreen(storeId: storeId),
                ),
              ),
            ),
            SizedBox(width: 15.w),
            _SmallActionCard(
              title: "التقييمات",
              subtitle: "ردّ على تقييمات الزبائن",
              icon: HeroIcons.star,
              color: const Color(0xFFFFB800),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => MerchantReviewsScreen(storeId: storeId),
                ),
              ),
            ),
          ],
        ),
        SizedBox(height: 15.h),
        // F13: Inventory management — full width
        _LargeActionCard(
          title: 'المخزون',
          subtitle: 'تتبع الكميات والمنتجات',
          icon: HeroIcons.archiveBox,
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => MerchantInventoryScreen(storeId: storeId),
            ),
          ),
        ),
      ],
    );
  }
}

class _LargeActionCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final HeroIcons icon;
  final VoidCallback onTap;

  const _LargeActionCard(
      {required this.title,
      required this.subtitle,
      required this.icon,
      required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20.r),
      child: Container(
        padding: EdgeInsets.all(20.w),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
              colors: [AppColors.primary500, AppColors.primary600]),
          borderRadius: BorderRadius.circular(20.r),
          boxShadow: [
            BoxShadow(
                color: AppColors.primary500.withValues(alpha: 0.3),
                blurRadius: 12,
                offset: const Offset(0, 6))
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(title,
                    style: GoogleFonts.cairo(
                        fontSize: 20.sp,
                        fontWeight: FontWeight.bold,
                        color: Colors.white)),
                Text(subtitle,
                    style: GoogleFonts.cairo(
                        fontSize: 12.sp,
                        color: Colors.white.withValues(alpha: 0.8))),
              ],
            ),
            SizedBox(width: 20.w),
            Container(
              padding: EdgeInsets.all(12.w),
              decoration: const BoxDecoration(
                  color: Colors.white, shape: BoxShape.circle),
              child: HeroIcon(icon, size: 28, color: AppColors.primary500),
            ),
          ],
        ),
      ),
    );
  }
}

class _SmallActionCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final HeroIcons icon;
  final Color color;
  final VoidCallback onTap;

  const _SmallActionCard(
      {required this.title,
      required this.subtitle,
      required this.icon,
      required this.color,
      required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20.r),
        child: Container(
          padding: EdgeInsets.all(15.w),
          height: 140,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20.r),
            boxShadow: [
              BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 10,
                  offset: const Offset(0, 4))
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: EdgeInsets.all(10.w),
                decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(14.r)),
                child: HeroIcon(icon, size: 24, color: color),
              ),
              SizedBox(height: 10.h),
              Text(title,
                  style: GoogleFonts.cairo(
                      fontSize: 16.sp, fontWeight: FontWeight.bold)),
              Text(subtitle,
                  style: GoogleFonts.cairo(fontSize: 10.sp, color: Colors.grey),
                  textAlign: TextAlign.center),
            ],
          ),
        ),
      ),
    );
  }
}

class _NoStoreHero extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        padding: EdgeInsets.all(24.w),
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(
            colors: [Color(0xFF6366F1), Color(0xFF8B5CF6)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          boxShadow: [
            BoxShadow(
              color: Color(0x40000000),
              blurRadius: 20,
              offset: Offset(0, 8),
            ),
          ],
        ),
        child: const Icon(
          Icons.storefront,
          size: 56,
          color: Colors.white,
        ),
      ),
    );
  }
}
