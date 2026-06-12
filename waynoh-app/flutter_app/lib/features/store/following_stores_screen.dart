import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart' hide Store;
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:heroicons/heroicons.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../../core/providers/auth_provider.dart';
import '../../core/providers/api_providers.dart'; // userApiProvider
import '../../core/providers/following_provider.dart';
import '../../core/theme/app_colors.dart';
import '../../shared/cards/store_card.dart';
import '../../shared/widgets/login_prompt.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class FollowingStoresScreen extends HookConsumerWidget {
  const FollowingStoresScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authProvider);
    final allFollowing = useState<List<Store>>([]);
    final isLoading = useState(true);
    final isRefreshing = useState(false);

    // Watch followingProvider — rebuilds when any follow state changes
    final followingState = ref.watch(followingProvider);

    Future<void> fetchFollowing() async {
      if (!authState.isAuthenticated || authState.user == null) {
        isLoading.value = false;
        return;
      }
      try {
        final userId = authState.user!['id'] ?? authState.user!['uid'];
        if (userId == null) {
          isLoading.value = false;
          return;
        }
        final list =
            await ref.read(userApiProvider).getFollowingStores(userId);
        allFollowing.value = list;

        // Seed provider state — these stores ARE followed (no API calls needed)
        ref.read(followingProvider.notifier).setFollowingBatch(
              list.map((s) => s.id).toList(),
            );
      } catch (e) {
        debugPrint('Error fetching following stores: $e');
      } finally {
        isLoading.value = false;
        isRefreshing.value = false;
      }
    }

    useEffect(() {
      fetchFollowing();
      return null;
    }, [authState.isAuthenticated]);

    Future<void> handleRefresh() async {
      isRefreshing.value = true;
      await fetchFollowing();
    }

    // Dynamic filtering — hides unfollowed stores instantly
    final visibleStores = allFollowing.value.where((store) {
      // If followingState has an explicit false for this store, hide it
      // If followingState has no entry (null), keep showing it (server said it's followed)
      return followingState[store.id] != false;
    }).toList();

    if (!authState.isAuthenticated) {
      return const LoginPrompt(
        title: "المتاجر المتابعة",
        message: "قم بتسجيل الدخول لعرض المتاجر التي تتابعها",
        icon: HeroIcons.buildingStorefront,
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        title: Text(
          "المتاجر المتابعة",
          style: GoogleFonts.cairo(
              fontWeight: FontWeight.w800,
              color: const Color(0xFF1E293B),
              fontSize: 18.sp),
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
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: handleRefresh,
              color: AppColors.primary500,
              child: visibleStores.isEmpty
                  ? _EmptyFollowing(onExplore: () => context.push('/stores'))
                  : AnimatedSwitcher(
                      duration: const Duration(milliseconds: 300),
                      child: ListView.separated(
                        key: ValueKey(visibleStores.length),
                        padding: EdgeInsets.all(20.w),
                        itemCount: visibleStores.length,
                        separatorBuilder: (ctx, i) => SizedBox(height: 15.h),
                        itemBuilder: (ctx, index) {
                          final store = visibleStores[index];
                          return StoreCard(
                            store: store,
                            onTap: () => context.push('/store/${store.id}'),
                          );
                        },
                      ),
                    ),
            ),
    );
  }
}

class _EmptyFollowing extends StatelessWidget {
  final VoidCallback onExplore;
  const _EmptyFollowing({required this.onExplore});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      child: Container(
        height: MediaQuery.of(context).size.height * 0.7,
        padding: EdgeInsets.all(20.w),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 140,
              height: 140,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: Color(0xFFF1F5F9),
              ),
              child: const Center(
                child: HeroIcon(HeroIcons.buildingStorefront,
                    size: 60, color: Color(0xFFCBD5E1)),
              ),
            ),
            SizedBox(height: 20.h),
            Text("لا تتابع أي متاجر",
                style: GoogleFonts.cairo(
                    fontSize: 20.sp,
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFF1E293B))),
            SizedBox(height: 10.h),
            Text(
              "تابع متاجرك المفضلة ليظهر لك كل جديد لديهم هنا.",
              textAlign: TextAlign.center,
              style: GoogleFonts.cairo(
                  fontSize: 14.sp, color: const Color(0xFF94A3B8), height: 1.5),
            ),
            SizedBox(height: 30.h),
            ElevatedButton(
              onPressed: onExplore,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary500,
                padding: EdgeInsets.symmetric(horizontal: 30.w, vertical: 14.h),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12.r)),
              ),
              child: Text("اكتشف المتاجر",
                  style: GoogleFonts.cairo(
                      fontSize: 15.sp,
                      fontWeight: FontWeight.w700,
                      color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }
}
