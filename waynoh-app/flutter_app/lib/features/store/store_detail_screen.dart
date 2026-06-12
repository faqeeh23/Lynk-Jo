import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart' hide Store;
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:heroicons/heroicons.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:fpdart/fpdart.dart';
import '../../core/error/failures.dart';
import '../../core/models/product_model.dart';
import '../../core/providers/api_providers.dart'; // chatApiProvider
import '../../core/providers/repository_providers.dart';
import '../../core/theme/app_colors.dart';
import '../../shared/cards/product_card.dart';
import '../../shared/cards/store_card.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../../core/providers/following_provider.dart';
import '../../core/providers/auth_provider.dart';
import '../../shared/widgets/login_prompt.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../core/utils/share_helper.dart';

class StoreDetailScreen extends HookConsumerWidget {
  final String storeId;

  const StoreDetailScreen({super.key, required this.storeId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // --- State ---
    final store = useState<Map<String, dynamic>?>(null);
    final products = useState<List<Product>>([]);
    final isLoading = useState(true);
    final showWorkingHours = useState(false);
    final isFollowProcessing = useState(false);

    // Watch following state
    final isFollowing = ref.watch(isFollowingProvider(storeId));
    final followingNotifier = ref.read(followingProvider.notifier);

    // --- Fetch Data ---
    Future<void> fetchData() async {
      final results = await Future.wait([
        ref.read(storeRepositoryProvider).getStoreById(storeId),
        ref.read(productRepositoryProvider).getProducts(storeId: storeId),
      ]);

      final storeResult =
          results[0] as Either<Failure, Map<String, dynamic>>;
      final productsResult =
          results[1] as Either<Failure, List<Product>>;

      storeResult.fold(
        (f) => debugPrint("Error fetching store: ${f.message}"),
        (data) => store.value = data['store'] as Map<String, dynamic>? ?? data,
      );
      productsResult.fold(
        (f) => debugPrint("Error fetching products: ${f.message}"),
        (list) => products.value = list,
      );
      isLoading.value = false;
    }

    useEffect(() {
      debugPrint("🏪 [StoreDetail] useEffect fired for storeId: $storeId");
      debugPrint(
          "🏪 [StoreDetail] cached follow state: ${ref.read(followingProvider)[storeId]}");
      fetchData();
      // Check follow status independently (runs even if store/products fetch fails)
      followingNotifier.checkFollowStatus(storeId).then((_) {
        debugPrint(
            "🏪 [StoreDetail] checkFollowStatus completed — state: ${ref.read(followingProvider)[storeId]}");
      });
      // Track store page view (fire-and-forget)
      ref.read(storeRepositoryProvider).trackStoreVisit(storeId);
      return null;
    }, [storeId]);

    if (isLoading.value) {
      return Scaffold(
        backgroundColor: Colors.white,
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircularProgressIndicator(color: AppColors.primary500),
              SizedBox(height: 16.h),
              Text('جاري التحميل...',
                  style: GoogleFonts.cairo(color: AppColors.neutral500)),
            ],
          ),
        ),
      );
    }

    if (store.value == null) {
      return Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          leading: IconButton(
            onPressed: () => context.pop(),
            icon: const Icon(Icons.arrow_back_ios, color: AppColors.neutral800),
          ),
        ),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.store_mall_directory_outlined,
                  size: 64, color: AppColors.neutral300),
              SizedBox(height: 16.h),
              Text("المتجر غير موجود",
                  style: GoogleFonts.cairo(
                      fontSize: 18.sp, color: AppColors.neutral600)),
            ],
          ),
        ),
      );
    }

    // Parse store data
    final storeName = store.value!['name_ar'] ?? store.value!['name'] ?? 'متجر';
    final logoUrl = store.value!['logoUrl'] ?? store.value!['logo'];
    final coverUrl = store.value!['bannerUrl'] ?? store.value!['banner'];
    final category = store.value!['category']?.toString() ?? 'عام';
    final location = store.value!['location'] ??
        store.value!['city'] ??
        store.value!['governorate'] ??
        'الأردن';
    final governorate = store.value!['governorate']?.toString() ?? '';
    final rating = (store.value!['rating'] ?? 0).toDouble();
    final followers =
        store.value!['followers_count'] ?? store.value!['followerCount'] ?? 0;
    final isVerified =
        store.value!['is_verified'] ?? store.value!['isVerified'] ?? false;
    final phone = store.value!['phone']?.toString();
    final whatsapp = store.value!['whatsapp_phone']?.toString() ?? phone;
    final instagram = store.value!['instagram_link']?.toString();
    final facebook = store.value!['facebook_link']?.toString();
    final mapsLink = store.value!['maps_link']?.toString() ??
        store.value!['google_maps_link']?.toString();
    final description = store.value!['bio']?.toString() ??
        store.value!['description']?.toString() ??
        '';
    final isOnline = store.value!['store_type'] == 'online';
    final productsCount = products.value.length;

    // Safe casting for working hours
    Map<String, dynamic>? workingHours;
    if (store.value!['working_hours'] != null) {
      try {
        workingHours =
            Map<String, dynamic>.from(store.value!['working_hours'] as Map);
      } catch (e) {
        debugPrint('Error parsing working hours: $e');
      }
    }

    // Memoize store open status — avoid recalculating on every rebuild
    final isStoreOpen = useMemoized(
      () => _isStoreOpen(workingHours ?? {}),
      [workingHours],
    );

    // Safe casting for delivery cities
    List<String> deliveryCities = [];
    if (store.value!['delivery_cities'] != null) {
      try {
        deliveryCities = (store.value!['delivery_cities'] as List)
            .map((e) => e?.toString() ?? '')
            .where((e) => e.isNotEmpty)
            .toList();
      } catch (e) {
        debugPrint('Error parsing delivery cities: $e');
      }
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      body: CustomScrollView(
        slivers: [
          // 1. Header with Cover & Logo
          SliverToBoxAdapter(
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                // Cover Image
                Container(
                  height: 200,
                  width: double.infinity,
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        AppColors.primary600,
                        AppColors.primary400,
                      ],
                    ),
                  ),
                  child: coverUrl != null
                      ? CachedNetworkImage(
                          imageUrl: coverUrl,
                          fit: BoxFit.cover,
                          placeholder: (context, url) => Container(
                            decoration: const BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  AppColors.primary600,
                                  AppColors.primary400,
                                ],
                              ),
                            ),
                          ),
                          errorWidget: (context, url, error) => Container(
                            decoration: const BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  AppColors.primary600,
                                  AppColors.primary400,
                                ],
                              ),
                            ),
                            child: Center(
                              child: Text(
                                storeName,
                                style: GoogleFonts.cairo(
                                  fontSize: 32.sp,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white.withValues(alpha: 0.3),
                                ),
                              ),
                            ),
                          ),
                        )
                      : Center(
                          child: Text(
                            storeName,
                            style: GoogleFonts.cairo(
                              fontSize: 32.sp,
                              fontWeight: FontWeight.bold,
                              color: Colors.white.withValues(alpha: 0.3),
                            ),
                          ),
                        ),
                ),

                // Back Button
                Positioned(
                  top: MediaQuery.of(context).padding.top + 8,
                  right: 16.w,
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.3),
                      shape: BoxShape.circle,
                    ),
                    child: IconButton(
                      onPressed: () => context.pop(),
                      icon: const Icon(Icons.arrow_back_ios_new,
                          size: 20, color: Colors.white),
                    ),
                  ),
                ),

                // Share Button
                Positioned(
                  top: MediaQuery.of(context).padding.top + 8,
                  left: 16.w,
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.3),
                      shape: BoxShape.circle,
                    ),
                    child: IconButton(
                      onPressed: () {
                        ref.read(shareHelperProvider).shareStore(
                              storeId: storeId,
                              storeName: storeName,
                            );
                      },
                      icon: const Icon(Icons.share,
                          size: 20, color: Colors.white),
                    ),
                  ),
                ),

                // Logo Overlapping
                Positioned(
                  bottom: -40,
                  left: 0.w,
                  right: 0.w,
                  child: Center(
                    child: Container(
                      width: 90,
                      height: 90,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 4),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.1),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: ClipOval(
                        child: logoUrl != null
                            ? CachedNetworkImage(
                                imageUrl: logoUrl,
                                fit: BoxFit.cover,
                                placeholder: (context, url) =>
                                    Container(color: AppColors.neutral100),
                                errorWidget: (context, url, error) =>
                                    _buildLogoPlaceholder(storeName),
                              )
                            : _buildLogoPlaceholder(storeName),
                      ),
                    ),
                  ),
                ),

                // Store Type Badge - Top Left
                Positioned(
                  top: MediaQuery.of(context).padding.top + 60,
                  left: 16.w,
                  child: Container(
                    padding:
                        EdgeInsets.symmetric(horizontal: 10.w, vertical: 5.h),
                    decoration: BoxDecoration(
                      color: isOnline ? Colors.blue : Colors.green,
                      borderRadius: BorderRadius.circular(20.r),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.2),
                          blurRadius: 4,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          isOnline ? Icons.language : Icons.storefront,
                          size: 14,
                          color: Colors.white,
                        ),
                        SizedBox(width: 4.w),
                        Text(
                          isOnline ? 'أونلاين' : 'متجر فعلي',
                          style: GoogleFonts.cairo(
                            fontSize: 11.sp,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Spacing for overlapping logo
          SliverToBoxAdapter(child: SizedBox(height: 50.h)),

          // 2. Store Info Card
          SliverToBoxAdapter(
            child: Container(
              margin: EdgeInsets.symmetric(horizontal: 16.w),
              padding: EdgeInsets.all(20.w),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20.r),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                children: [
                  // Store Name & Verified
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Flexible(
                        child: Text(
                          storeName,
                          textAlign: TextAlign.center,
                          style: GoogleFonts.cairo(
                            fontSize: 22.sp,
                            fontWeight: FontWeight.bold,
                            color: AppColors.neutral900,
                          ),
                        ),
                      ),
                      if (isVerified) ...[
                        SizedBox(width: 6.w),
                        const Icon(Icons.verified,
                            size: 22, color: AppColors.primary500),
                      ],
                    ],
                  ),

                  SizedBox(height: 4.h),

                  // Category
                  Text(
                    category,
                    style: GoogleFonts.cairo(
                      fontSize: 14.sp,
                      color: AppColors.neutral500,
                    ),
                  ),

                  SizedBox(height: 12.h),

                  // Location Row
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.location_on,
                          size: 16, color: Colors.red),
                      SizedBox(width: 4.w),
                      Text(
                        location,
                        style: GoogleFonts.cairo(
                          fontSize: 13.sp,
                          color: AppColors.neutral600,
                        ),
                      ),
                    ],
                  ),

                  SizedBox(height: 16.h),

                  // Stats Row
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _buildStatItem(
                        icon: Icons.star_rounded,
                        iconColor: Colors.amber,
                        value: rating == 0 ? 'جديد' : rating.toStringAsFixed(1),
                        label: 'التقييم',
                      ),
                      _buildDivider(),
                      _buildStatItem(
                        icon: Icons.people_alt_rounded,
                        iconColor: AppColors.primary500,
                        value: _formatNumber(followers),
                        label: 'متابع',
                      ),
                      _buildDivider(),
                      _buildStatItem(
                        icon: Icons.shopping_bag_rounded,
                        iconColor: Colors.green,
                        value: productsCount.toString(),
                        label: 'منتج',
                      ),
                    ],
                  ),

                  SizedBox(height: 20.h),

                  // Action Buttons
                  Row(
                    children: [
                      // Follow Button
                      Expanded(
                        child: GestureDetector(
                          onTap: () async {
                            // Prevent spam clicking
                            if (isFollowProcessing.value) return;

                            final authState = ref.read(authProvider);
                            if (!authState.isAuthenticated ||
                                authState.user == null) {
                              showDialog(
                                context: context,
                                builder: (context) => const LoginPrompt(
                                  title: "متابعة المتجر",
                                  message:
                                      "قم بتسجيل الدخول لمتابعة هذا المتجر",
                                  icon: HeroIcons.userPlus,
                                ),
                              );
                              return;
                            }

                            isFollowProcessing.value = true;

                            // Capture previous state for rollback
                            final previousStore = store.value!;
                            final currentCount = followers is int
                                ? followers
                                : int.tryParse(followers.toString()) ?? 0;

                            // Optimistic Update
                            final newCount = isFollowing
                                ? (currentCount > 0 ? currentCount - 1 : 0)
                                : currentCount + 1;

                            store.value = {
                              ...previousStore,
                              'followers_count': newCount,
                              'followerCount': newCount
                            };

                            try {
                              // Toggle follow in provider (API call)
                              await followingNotifier.toggleFollow(
                                storeId,
                                storeName: store.value?['name'],
                              );
                              debugPrint(
                                  '✅ [StoreDetail] Follow toggled successfully — now: ${ref.read(followingProvider)[storeId]}');
                            } catch (e) {
                              debugPrint('❌ [StoreDetail] Follow error: $e');
                              // Rollback UI
                              if (context.mounted) {
                                store.value = previousStore;
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('فشل في تحديث المتابعة'),
                                    backgroundColor: Colors.red,
                                  ),
                                );
                              }
                            } finally {
                              isFollowProcessing.value = false;
                            }
                          },
                          child: Container(
                            height: 48,
                            decoration: BoxDecoration(
                              gradient: isFollowing
                                  ? null
                                  : AppColors.primaryGradient,
                              color: isFollowing ? AppColors.neutral100 : null,
                              borderRadius: BorderRadius.circular(12.r),
                            ),
                            child: Center(
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    isFollowing ? Icons.check : Icons.add,
                                    size: 18,
                                    color: isFollowing
                                        ? AppColors.neutral600
                                        : Colors.white,
                                  ),
                                  SizedBox(width: 6.w),
                                  Text(
                                    isFollowing ? 'متابَع' : 'متابعة',
                                    style: GoogleFonts.cairo(
                                      fontSize: 14.sp,
                                      fontWeight: FontWeight.bold,
                                      color: isFollowing
                                          ? AppColors.neutral600
                                          : Colors.white,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      SizedBox(width: 12.w),

                      // Message Button - Navigate to chat
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: AppColors.primary500,
                          borderRadius: BorderRadius.circular(12.r),
                        ),
                        child: IconButton(
                          onPressed: () async {
                            final authState = ref.read(authProvider);
                            if (!authState.isAuthenticated ||
                                authState.user == null) {
                              showDialog(
                                context: context,
                                builder: (context) => const LoginPrompt(
                                  title: "مراسلة المتجر",
                                  message:
                                      "قم بتسجيل الدخول لمراسلة هذا المتجر",
                                  icon: HeroIcons.chatBubbleLeftRight,
                                ),
                              );
                              return;
                            }

                            // Use API to get or create chat
                            try {
                              final chatApi = ref.read(chatApiProvider);
                              final chatData =
                                  await chatApi.getOrCreateChat(storeId);
                              final chatId = chatData['id'];

                              if (context.mounted) {
                                context.push('/chat/$chatId', extra: {
                                  'title': storeName,
                                  'avatar': logoUrl,
                                  'recipientId': storeId,
                                  'storeName': storeName,
                                  'storeImage': logoUrl,
                                });
                              }
                            } catch (e) {
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                        'فشل في فتح المحادثة، حاول مرة أخرى'),
                                    backgroundColor: Colors.red,
                                  ),
                                );
                              }
                            }
                          },
                          icon: const Icon(Icons.chat_bubble_outline,
                              color: Colors.white, size: 22),
                        ),
                      ),

                      if (phone != null) ...[
                        SizedBox(width: 8.w),
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: AppColors.neutral100,
                            borderRadius: BorderRadius.circular(12.r),
                          ),
                          child: IconButton(
                            onPressed: () {
                              launchUrl(Uri.parse('tel:$phone'));
                            },
                            icon: const Icon(Icons.phone,
                                color: AppColors.neutral700, size: 22),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ),

          SliverToBoxAdapter(child: SizedBox(height: 16.h)),

          // 3. Description (if exists)
          if (description.isNotEmpty)
            SliverToBoxAdapter(
              child: Container(
                margin: EdgeInsets.symmetric(horizontal: 16.w),
                padding: EdgeInsets.all(16.w),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16.r),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.info_outline,
                            size: 18, color: AppColors.primary500),
                        SizedBox(width: 8.w),
                        Text(
                          'عن المتجر',
                          style: GoogleFonts.cairo(
                            fontSize: 16.sp,
                            fontWeight: FontWeight.bold,
                            color: AppColors.neutral800,
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 8.h),
                    Text(
                      description,
                      style: GoogleFonts.tajawal(
                        fontSize: 14.sp,
                        height: 1.6,
                        color: AppColors.neutral600,
                      ),
                    ),
                  ],
                ),
              ),
            ),

          if (description.isNotEmpty)
            SliverToBoxAdapter(child: SizedBox(height: 16.h)),

          // 3.6. Working Hours (Collapsible) - Only for physical stores
          if (workingHours != null && !isOnline)
            SliverToBoxAdapter(
              child: Container(
                margin: EdgeInsets.symmetric(horizontal: 16.w),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16.r),
                ),
                child: Column(
                  children: [
                    // Header Button
                    GestureDetector(
                      onTap: () =>
                          showWorkingHours.value = !showWorkingHours.value,
                      child: Container(
                        padding: EdgeInsets.all(16.w),
                        child: Row(
                          children: [
                            const Icon(Icons.access_time,
                                size: 18, color: Colors.green),
                            SizedBox(width: 8.w),
                            Text(
                              'ساعات العمل',
                              style: GoogleFonts.cairo(
                                fontSize: 14.sp,
                                fontWeight: FontWeight.bold,
                                color: AppColors.neutral800,
                              ),
                            ),
                            SizedBox(width: 8.w),
                            Container(
                              padding: EdgeInsets.symmetric(
                                  horizontal: 8.w, vertical: 3.h),
                              decoration: BoxDecoration(
                                color: isStoreOpen
                                    ? Colors.green.withValues(alpha: 0.1)
                                    : Colors.red.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(12.r),
                              ),
                              child: Text(
                                isStoreOpen ? 'مفتوح' : 'مغلق',
                                style: GoogleFonts.cairo(
                                  fontSize: 10.sp,
                                  fontWeight: FontWeight.bold,
                                  color:
                                      isStoreOpen ? Colors.green : Colors.red,
                                ),
                              ),
                            ),
                            const Spacer(),
                            Icon(
                              showWorkingHours.value
                                  ? Icons.keyboard_arrow_up
                                  : Icons.keyboard_arrow_down,
                              color: AppColors.neutral500,
                            ),
                          ],
                        ),
                      ),
                    ),
                    // Expandable Content
                    if (showWorkingHours.value)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                        child: Column(
                          children: [
                            'sat',
                            'sun',
                            'mon',
                            'tue',
                            'wed',
                            'thu',
                            'fri'
                          ]
                              .map((day) =>
                                  _buildWorkingHourRow(day, workingHours!))
                              .toList(),
                        ),
                      ),
                  ],
                ),
              ),
            ),

          if (workingHours != null && !isOnline)
            SliverToBoxAdapter(child: SizedBox(height: 16.h)),

          // 3.7. Delivery Cities
          if (deliveryCities.isNotEmpty)
            SliverToBoxAdapter(
              child: Container(
                margin: EdgeInsets.symmetric(horizontal: 16.w),
                padding: EdgeInsets.all(16.w),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16.r),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.local_shipping,
                            size: 18, color: Colors.orange),
                        SizedBox(width: 8.w),
                        Text(
                          'مناطق التوصيل',
                          style: GoogleFonts.cairo(
                            fontSize: 16.sp,
                            fontWeight: FontWeight.bold,
                            color: AppColors.neutral800,
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 12.h),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: deliveryCities
                          .map((city) => Container(
                                padding: EdgeInsets.symmetric(
                                    horizontal: 12.w, vertical: 6.h),
                                decoration: BoxDecoration(
                                  color: AppColors.primary50,
                                  borderRadius: BorderRadius.circular(20.r),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(Icons.location_on,
                                        size: 14, color: AppColors.primary500),
                                    SizedBox(width: 4.w),
                                    Text(
                                      city,
                                      style: GoogleFonts.cairo(
                                        fontSize: 12.sp,
                                        color: AppColors.primary600,
                                      ),
                                    ),
                                  ],
                                ),
                              ))
                          .toList(),
                    ),
                  ],
                ),
              ),
            ),

          if (deliveryCities.isNotEmpty)
            SliverToBoxAdapter(child: SizedBox(height: 16.h)),

          // 3.8. Contact Info
          SliverToBoxAdapter(
            child: Container(
              margin: EdgeInsets.symmetric(horizontal: 16.w),
              padding: EdgeInsets.all(16.w),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16.r),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.contact_mail,
                          size: 18, color: AppColors.primary500),
                      SizedBox(width: 8.w),
                      Text(
                        'معلومات التواصل',
                        style: GoogleFonts.cairo(
                          fontSize: 16.sp,
                          fontWeight: FontWeight.bold,
                          color: AppColors.neutral800,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 12.h),
                  if (phone != null)
                    _buildContactRow(Icons.phone, 'الهاتف', phone, () {
                      launchUrl(Uri.parse('tel:$phone'));
                    }),
                  if (governorate.isNotEmpty)
                    _buildContactRow(
                        Icons.location_city, 'المحافظة', governorate, null),
                  if (location.isNotEmpty)
                    _buildContactRow(
                        Icons.location_on, 'الموقع', location, null),
                  // Google Maps Button
                  if (mapsLink != null && mapsLink.isNotEmpty)
                    Padding(
                      padding: EdgeInsets.only(top: 12.h),
                      child: GestureDetector(
                        onTap: () => launchUrl(Uri.parse(mapsLink),
                            mode: LaunchMode.externalApplication),
                        child: Container(
                          padding: EdgeInsets.symmetric(
                              horizontal: 16.w, vertical: 12.h),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFF4285F4), Color(0xFF34A853)],
                            ),
                            borderRadius: BorderRadius.circular(12.r),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.map,
                                  color: Colors.white, size: 20),
                              SizedBox(width: 8.w),
                              Text(
                                'عرض على خرائط جوجل',
                                style: GoogleFonts.cairo(
                                  fontSize: 14.sp,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),

          SliverToBoxAdapter(child: SizedBox(height: 16.h)),

          // 4. Social Links (if exist) - Icons only
          if ((instagram != null && instagram.isNotEmpty) ||
              whatsapp != null ||
              (facebook != null && facebook.isNotEmpty))
            SliverToBoxAdapter(
              child: Container(
                margin: EdgeInsets.symmetric(horizontal: 16.w),
                padding: EdgeInsets.all(16.w),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16.r),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.share,
                            size: 18, color: AppColors.primary500),
                        SizedBox(width: 8.w),
                        Text(
                          'تابعنا على',
                          style: GoogleFonts.cairo(
                            fontSize: 16.sp,
                            fontWeight: FontWeight.bold,
                            color: AppColors.neutral800,
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 12.h),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.start,
                      children: [
                        if (instagram != null && instagram.isNotEmpty)
                          GestureDetector(
                            onTap: () => launchUrl(Uri.parse(instagram)),
                            child: Container(
                              width: 48,
                              height: 48,
                              margin: EdgeInsets.only(left: 12.w),
                              decoration: BoxDecoration(
                                color: const Color(0xFFE4405F)
                                    .withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(12.r),
                              ),
                              child: Center(
                                child: Image.network(
                                  'https://upload.wikimedia.org/wikipedia/commons/thumb/e/e7/Instagram_logo_2016.svg/132px-Instagram_logo_2016.svg.png',
                                  width: 24,
                                  height: 24,
                                  errorBuilder: (_, __, ___) => const Icon(
                                      Icons.camera_alt,
                                      color: Color(0xFFE4405F),
                                      size: 24),
                                ),
                              ),
                            ),
                          ),
                        if (whatsapp != null)
                          GestureDetector(
                            onTap: () =>
                                launchUrl(Uri.parse('https://wa.me/$whatsapp')),
                            child: Container(
                              width: 48,
                              height: 48,
                              margin: EdgeInsets.only(left: 12.w),
                              decoration: BoxDecoration(
                                color: const Color(0xFF25D366)
                                    .withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(12.r),
                              ),
                              child: Center(
                                child: Image.network(
                                  'https://upload.wikimedia.org/wikipedia/commons/thumb/6/6b/WhatsApp.svg/120px-WhatsApp.svg.png',
                                  width: 24,
                                  height: 24,
                                  errorBuilder: (_, __, ___) => const Icon(
                                      Icons.chat,
                                      color: Color(0xFF25D366),
                                      size: 24),
                                ),
                              ),
                            ),
                          ),
                        if (facebook != null && facebook.isNotEmpty)
                          GestureDetector(
                            onTap: () => launchUrl(Uri.parse(facebook)),
                            child: Container(
                              width: 48,
                              height: 48,
                              margin: EdgeInsets.only(left: 12.w),
                              decoration: BoxDecoration(
                                color: const Color(0xFF1877F2)
                                    .withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(12.r),
                              ),
                              child: Center(
                                child: Image.network(
                                  'https://upload.wikimedia.org/wikipedia/commons/thumb/0/05/Facebook_Logo_%282019%29.png/120px-Facebook_Logo_%282019%29.png',
                                  width: 24,
                                  height: 24,
                                  errorBuilder: (_, __, ___) => const Icon(
                                      Icons.facebook,
                                      color: Color(0xFF1877F2),
                                      size: 24),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

          SliverToBoxAdapter(child: SizedBox(height: 16.h)),

          // 5. Products Section
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 16.w),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.shopping_bag,
                          size: 20, color: AppColors.primary500),
                      SizedBox(width: 8.w),
                      Text(
                        'منتجات المتجر',
                        style: GoogleFonts.cairo(
                          fontSize: 18.sp,
                          fontWeight: FontWeight.bold,
                          color: AppColors.neutral800,
                        ),
                      ),
                    ],
                  ),
                  Container(
                    padding:
                        EdgeInsets.symmetric(horizontal: 12.w, vertical: 4.h),
                    decoration: BoxDecoration(
                      color: AppColors.primary50,
                      borderRadius: BorderRadius.circular(20.r),
                    ),
                    child: Text(
                      '${products.value.length} منتج',
                      style: GoogleFonts.cairo(
                        fontSize: 12.sp,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primary600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          SliverToBoxAdapter(child: SizedBox(height: 12.h)),

          // Products Grid
          if (products.value.isEmpty)
            SliverToBoxAdapter(
              child: Container(
                margin: EdgeInsets.all(16.w),
                padding: EdgeInsets.all(40.w),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16.r),
                ),
                child: Column(
                  children: [
                    const Icon(Icons.inventory_2_outlined,
                        size: 48, color: AppColors.neutral300),
                    SizedBox(height: 12.h),
                    Text(
                      'لا توجد منتجات حالياً',
                      style: GoogleFonts.cairo(
                        fontSize: 16.sp,
                        color: AppColors.neutral500,
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            SliverPadding(
              padding: EdgeInsets.symmetric(horizontal: 16.w),
              sliver: SliverGrid(
                gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: 200,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: 0.55,
                ),
                delegate: SliverChildBuilderDelegate(
                  (context, index) {
                    // Create a Store object for the current store
                    final currentStore = Store(
                      id: storeId,
                      name:
                          store.value?['name_ar'] ?? store.value?['name'] ?? '',
                      category: store.value?['category'] ?? 'عام',
                      governorate: store.value?['governorate'] ??
                          store.value?['location'],
                      logoUrl: store.value?['logoUrl'] ??
                          store.value?['logo_url'] ??
                          store.value?['logo'],
                      isVerified: store.value?['is_verified'] ??
                          store.value?['isVerified'] ??
                          false,
                      storeType: isOnline ? 'online' : 'physical',
                    );
                    return ProductCard(
                      product: products.value[index],
                      store: currentStore,
                      heroTagSuffix: '_store_$index',
                      onTap: () =>
                          context.push('/product/${products.value[index].id}'),
                    );
                  },
                  childCount: products.value.length,
                ),
              ),
            ),

          // Bottom Padding
          SliverToBoxAdapter(child: SizedBox(height: 100.h)),
        ],
      ),
    );
  }

  Widget _buildLogoPlaceholder(String name) {
    return Container(
      color: AppColors.primary50,
      child: Center(
        child: Text(
          name.isNotEmpty ? name[0] : 'S',
          style: GoogleFonts.cairo(
            fontSize: 32.sp,
            fontWeight: FontWeight.bold,
            color: AppColors.primary500,
          ),
        ),
      ),
    );
  }

  Widget _buildStatItem({
    required IconData icon,
    required Color iconColor,
    required String value,
    required String label,
  }) {
    return Column(
      children: [
        Icon(icon, size: 24, color: iconColor),
        SizedBox(height: 4.h),
        Text(
          value,
          style: GoogleFonts.cairo(
            fontSize: 16.sp,
            fontWeight: FontWeight.bold,
            color: AppColors.neutral800,
          ),
        ),
        Text(
          label,
          style: GoogleFonts.cairo(
            fontSize: 11.sp,
            color: AppColors.neutral500,
          ),
        ),
      ],
    );
  }

  Widget _buildDivider() {
    return Container(
      width: 1,
      height: 40,
      color: AppColors.neutral200,
    );
  }

  String _formatNumber(int num) {
    if (num >= 1000000) {
      return '${(num / 1000000).toStringAsFixed(1)}M';
    }
    if (num >= 1000) {
      return '${(num / 1000).toStringAsFixed(1)}K';
    }
    return num.toString();
  }

  bool _isStoreOpen(Map<String, dynamic> workingHours) {
    try {
      final now = DateTime.now();
      final days = ['sun', 'mon', 'tue', 'wed', 'thu', 'fri', 'sat'];
      final today = days[now.weekday % 7];

      if (workingHours[today] == null) return false;

      Map<String, dynamic>? todayHours;
      try {
        todayHours = Map<String, dynamic>.from(workingHours[today] as Map);
      } catch (e) {
        return false;
      }

      final isOpen = todayHours['isOpen'] ?? todayHours['is_open'] ?? false;
      if (isOpen != true) return false;

      final startParts =
          (todayHours['start']?.toString())?.split(':') ?? ['9', '0'];
      final endParts =
          (todayHours['end']?.toString())?.split(':') ?? ['22', '0'];

      final startTime = TimeOfDay(
        hour: int.tryParse(startParts[0]) ?? 9,
        minute: startParts.length > 1 ? int.tryParse(startParts[1]) ?? 0 : 0,
      );
      final endTime = TimeOfDay(
        hour: int.tryParse(endParts[0]) ?? 22,
        minute: endParts.length > 1 ? int.tryParse(endParts[1]) ?? 0 : 0,
      );

      final nowMinutes = now.hour * 60 + now.minute;
      final startMinutes = startTime.hour * 60 + startTime.minute;
      final endMinutes = endTime.hour * 60 + endTime.minute;

      return nowMinutes >= startMinutes && nowMinutes <= endMinutes;
    } catch (e) {
      debugPrint('Error checking store open status: $e');
      return false;
    }
  }

  Widget _buildWorkingHourRow(String day, Map<String, dynamic> workingHours) {
    final dayNames = {
      'sat': 'السبت',
      'sun': 'الأحد',
      'mon': 'الإثنين',
      'tue': 'الثلاثاء',
      'wed': 'الأربعاء',
      'thu': 'الخميس',
      'fri': 'الجمعة',
    };

    // Safe casting for day data
    Map<String, dynamic>? dayData;
    if (workingHours[day] != null) {
      try {
        dayData = Map<String, dynamic>.from(workingHours[day] as Map);
      } catch (e) {
        debugPrint('Error parsing day data: $e');
      }
    }

    final isOpen = dayData?['isOpen'] ?? dayData?['is_open'] ?? false;
    final start = dayData?['start']?.toString() ?? '09:00';
    final end = dayData?['end']?.toString() ?? '22:00';

    return Padding(
      padding: EdgeInsets.symmetric(vertical: 4.h),
      child: Row(
        children: [
          SizedBox(
            width: 60,
            child: Text(
              dayNames[day] ?? day,
              style: GoogleFonts.cairo(
                fontSize: 12.sp,
                fontWeight: FontWeight.w500,
                color: AppColors.neutral700,
              ),
            ),
          ),
          SizedBox(width: 12.w),
          Expanded(
            child: Text(
              isOpen ? '$start - $end' : 'مغلق',
              style: GoogleFonts.cairo(
                fontSize: 12.sp,
                color: isOpen ? AppColors.neutral600 : Colors.red,
              ),
            ),
          ),
          Icon(
            isOpen ? Icons.check_circle : Icons.cancel,
            size: 14,
            color: isOpen ? Colors.green : Colors.red,
          ),
        ],
      ),
    );
  }

  Widget _buildContactRow(
      IconData icon, String label, String value, VoidCallback? onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: 6.h),
        child: Row(
          children: [
            Icon(icon, size: 18, color: AppColors.primary500),
            SizedBox(width: 12.w),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: GoogleFonts.cairo(
                    fontSize: 10.sp,
                    color: AppColors.neutral500,
                  ),
                ),
                Text(
                  value,
                  style: GoogleFonts.cairo(
                    fontSize: 13.sp,
                    color: AppColors.neutral800,
                  ),
                ),
              ],
            ),
            if (onTap != null) ...[
              const Spacer(),
              const Icon(Icons.arrow_forward_ios,
                  size: 14, color: AppColors.neutral400),
            ],
          ],
        ),
      ),
    );
  }
}
