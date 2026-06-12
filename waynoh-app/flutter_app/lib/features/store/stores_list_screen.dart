import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart' hide Store;
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:heroicons/heroicons.dart';
import '../../core/providers/repository_providers.dart';
import '../../core/theme/app_colors.dart';
import '../../shared/cards/store_card.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class StoresListScreen extends HookConsumerWidget {
  const StoresListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // --- State ---
    final stores = useState<List<Store>>([]);
    final isLoading = useState(true);
    final hasError = useState(false);
    final searchQuery = useState("");
    final selectedCity = useState<String?>(null);
    final storeType = useState<String>('all'); // all, physical, online

    // Cities List
    const cities = [
      "عمان",
      "الزرقاء",
      "إربد",
      "العقبة",
      "السلط",
      "مادبا",
      "جرش",
      "عجلون",
      "المفرق",
      "الكرك",
      "الطفيلة",
      "معان",
      "الرمثا",
      "الرصيفة"
    ];

    // --- Fetch Function ---
    Future<void> fetchStores() async {
      hasError.value = false;
      if (!isLoading.value) isLoading.value = true;
      final result = await ref.read(storeRepositoryProvider).getStores();
      if (context.mounted) {
        result.fold(
          (f) {
            hasError.value = true;
            isLoading.value = false;
          },
          (list) {
            stores.value = list;
            isLoading.value = false;
          },
        );
      }
    }

    // --- Initial Fetch ---
    useEffect(() {
      fetchStores();
      return null;
    }, []);

    // --- Computed / Filtered Stores ---
    final filteredStores = useMemoized(() {
      return stores.value.where((store) {
        // 1. Search Query
        if (searchQuery.value.isNotEmpty) {
          final query = searchQuery.value.toLowerCase();
          final matchesName = store.name.toLowerCase().contains(query);
          final matchesCategory =
              (store.category ?? '').toLowerCase().contains(query);
          if (!matchesName && !matchesCategory) return false;
        }

        // 2. City Filter
        if (selectedCity.value != null) {
          final gov = store.governorate ?? '';
          if (!gov.contains(selectedCity.value!)) return false;
        }

        // 3. Store Type Filter
        final isOnline = store.storeType == 'online';
        if (storeType.value == 'physical' && isOnline) return false;
        if (storeType.value == 'online' && !isOnline) return false;

        return true;
      }).toList();
    }, [stores.value, searchQuery.value, selectedCity.value, storeType.value]);

    return Scaffold(
      backgroundColor: AppColors.neutral50,
      body: SafeArea(
        child: Column(
          children: [
            // --- Compact Header ---
            _buildHeader(
              context,
              searchQuery,
              selectedCity,
              cities,
              storeType,
              filteredStores.length,
            ),

            // --- List ---
            Expanded(
              child: isLoading.value
                  ? _buildShimmerList()
                  : hasError.value
                      ? _buildErrorState(fetchStores)
                      : filteredStores.isEmpty
                          ? _buildEmptyState()
                          : RefreshIndicator(
                              onRefresh: fetchStores,
                              color: AppColors.primary500,
                              child: ListView.separated(
                                padding:
                                    const EdgeInsets.fromLTRB(16, 8, 16, 24),
                                itemCount: filteredStores.length,
                                separatorBuilder: (_, __) =>
                                    SizedBox(height: 14.h),
                                itemBuilder: (context, index) {
                                  return StoreListCard(
                                    store: filteredStores[index],
                                    onTap: () => context.push(
                                        '/store/${filteredStores[index].id}'),
                                  );
                                },
                              ),
                            ),
            ),
          ],
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════
  // HEADER
  // ═══════════════════════════════════════════════════════════════════

  Widget _buildHeader(
    BuildContext context,
    ValueNotifier<String> searchQuery,
    ValueNotifier<String?> selectedCity,
    List<String> cities,
    ValueNotifier<String> storeType,
    int resultCount,
  ) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      decoration: BoxDecoration(
        color: AppColors.neutral50,
        border: Border(
          bottom: BorderSide(
            color: AppColors.neutral100.withValues(alpha: 0.6),
          ),
        ),
      ),
      child: Column(
        children: [
          // Title Row
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                "دليل المتاجر",
                style: GoogleFonts.cairo(
                    fontSize: 22.sp,
                    fontWeight: FontWeight.bold,
                    color: AppColors.neutral800),
              ),
              SizedBox(width: 8.w),
              const Icon(Icons.storefront,
                  size: 24, color: AppColors.primary500),
            ],
          ),
          SizedBox(height: 12.h),

          // Search Bar + City Button Row
          Row(
            children: [
              // Search Bar
              Expanded(
                child: Container(
                  height: 44,
                  padding: EdgeInsets.symmetric(horizontal: 14.w),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12.r),
                    border: Border.all(color: AppColors.neutral100),
                  ),
                  child: Row(
                    children: [
                      const HeroIcon(HeroIcons.magnifyingGlass,
                          color: AppColors.primary500, size: 18),
                      SizedBox(width: 10.w),
                      Expanded(
                        child: TextField(
                          onChanged: (val) => searchQuery.value = val,
                          style: GoogleFonts.cairo(fontSize: 13.sp),
                          decoration: InputDecoration(
                            hintText: "ابحث عن متجر...",
                            hintStyle: GoogleFonts.cairo(
                                color: AppColors.neutral400, fontSize: 13.sp),
                            border: InputBorder.none,
                            contentPadding: EdgeInsets.zero,
                            filled: false,
                            enabledBorder: InputBorder.none,
                            focusedBorder: InputBorder.none,
                            isDense: true,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              SizedBox(width: 8.w),

              // City Filter Button
              GestureDetector(
                onTap: () => _showCityPicker(context, selectedCity, cities),
                child: Container(
                  height: 44,
                  padding: EdgeInsets.symmetric(horizontal: 12.w),
                  decoration: BoxDecoration(
                    color: selectedCity.value != null
                        ? AppColors.primary500
                        : Colors.white,
                    borderRadius: BorderRadius.circular(12.r),
                    border: Border.all(
                      color: selectedCity.value != null
                          ? AppColors.primary500
                          : AppColors.neutral100,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.location_on,
                        size: 16,
                        color: selectedCity.value != null
                            ? Colors.white
                            : AppColors.neutral500,
                      ),
                      SizedBox(width: 4.w),
                      Text(
                        selectedCity.value ?? 'المدينة',
                        style: GoogleFonts.cairo(
                          fontSize: 12.sp,
                          fontWeight: FontWeight.w600,
                          color: selectedCity.value != null
                              ? Colors.white
                              : AppColors.neutral600,
                        ),
                      ),
                      SizedBox(width: 2.w),
                      Icon(
                        Icons.keyboard_arrow_down,
                        size: 16,
                        color: selectedCity.value != null
                            ? Colors.white
                            : AppColors.neutral400,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),

          SizedBox(height: 10.h),

          // Filter Chips + Results Count
          Row(
            children: [
              // Type Filter Chips
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _FilterChip(
                          label: "الكل",
                          isSelected: storeType.value == 'all',
                          onTap: () => storeType.value = 'all'),
                      SizedBox(width: 6.w),
                      _FilterChip(
                          label: "محلات تجارية",
                          isSelected: storeType.value == 'physical',
                          onTap: () => storeType.value = 'physical'),
                      SizedBox(width: 6.w),
                      _FilterChip(
                          label: "أونلاين",
                          isSelected: storeType.value == 'online',
                          onTap: () => storeType.value = 'online'),
                    ],
                  ),
                ),
              ),
              SizedBox(width: 8.w),
              // Results count
              Container(
                padding:
                    EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
                decoration: BoxDecoration(
                  color: AppColors.primary50,
                  borderRadius: BorderRadius.circular(12.r),
                ),
                child: Text(
                  '$resultCount متجر',
                  style: GoogleFonts.cairo(
                    fontSize: 11.sp,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primary500,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════
  // CITY PICKER (Bottom Sheet)
  // ═══════════════════════════════════════════════════════════════════

  void _showCityPicker(
    BuildContext context,
    ValueNotifier<String?> selectedCity,
    List<String> cities,
  ) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      useRootNavigator: true,
      builder: (ctx) => Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.55,
        ),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Handle
            Container(
              margin: EdgeInsets.only(top: 12.h),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.neutral200,
                borderRadius: BorderRadius.circular(2.r),
              ),
            ),
            // Title
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'اختر المدينة',
                    style: GoogleFonts.cairo(
                      fontSize: 18.sp,
                      fontWeight: FontWeight.bold,
                      color: AppColors.neutral800,
                    ),
                  ),
                  if (selectedCity.value != null)
                    GestureDetector(
                      onTap: () {
                        selectedCity.value = null;
                        Navigator.pop(ctx);
                      },
                      child: Container(
                        padding: EdgeInsets.symmetric(
                            horizontal: 12.w, vertical: 4.h),
                        decoration: BoxDecoration(
                          color: AppColors.error50,
                          borderRadius: BorderRadius.circular(8.r),
                        ),
                        child: Text(
                          'مسح',
                          style: GoogleFonts.cairo(
                            fontSize: 12.sp,
                            fontWeight: FontWeight.w600,
                            color: AppColors.errorColor,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const Divider(height: 1),
            // Cities List
            Flexible(
              child: ListView.builder(
                padding: EdgeInsets.symmetric(vertical: 4.h),
                itemCount: cities.length,
                itemBuilder: (_, index) {
                  final city = cities[index];
                  final isSelected = selectedCity.value == city;
                  return InkWell(
                    onTap: () {
                      selectedCity.value = city;
                      Navigator.pop(ctx);
                    },
                    child: Container(
                      padding: EdgeInsets.symmetric(
                          horizontal: 20.w, vertical: 14.h),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? AppColors.primary50
                            : Colors.transparent,
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 32,
                            height: 32,
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? AppColors.primary500
                                  : AppColors.neutral100,
                              borderRadius: BorderRadius.circular(8.r),
                            ),
                            child: Icon(
                              Icons.location_city,
                              size: 16,
                              color: isSelected
                                  ? Colors.white
                                  : AppColors.neutral400,
                            ),
                          ),
                          SizedBox(width: 12.w),
                          Text(
                            city,
                            style: GoogleFonts.cairo(
                              fontSize: 15.sp,
                              fontWeight: isSelected
                                  ? FontWeight.bold
                                  : FontWeight.w500,
                              color: isSelected
                                  ? AppColors.primary500
                                  : AppColors.neutral700,
                            ),
                          ),
                          const Spacer(),
                          if (isSelected)
                            const Icon(Icons.check_circle,
                                size: 20, color: AppColors.primary500),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════
  // SHIMMER LOADING
  // ═══════════════════════════════════════════════════════════════════

  Widget _buildShimmerList() {
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      itemCount: 5,
      separatorBuilder: (_, __) => SizedBox(height: 14.h),
      itemBuilder: (_, __) => _buildShimmerCard(),
    );
  }

  Widget _buildShimmerCard() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16.r),
      ),
      child: Column(
        children: [
          // Banner shimmer
          Container(
            height: 80,
            decoration: const BoxDecoration(
              color: AppColors.neutral100,
              borderRadius:
                  BorderRadius.vertical(top: Radius.circular(16)),
            ),
          ),
          // Info shimmer
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
            child: Row(
              children: [
                // Logo shimmer
                Container(
                  width: 52,
                  height: 52,
                  decoration: const BoxDecoration(
                    color: AppColors.neutral100,
                    shape: BoxShape.circle,
                  ),
                ),
                SizedBox(width: 12.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 120,
                        height: 14,
                        decoration: BoxDecoration(
                          color: AppColors.neutral100,
                          borderRadius: BorderRadius.circular(4.r),
                        ),
                      ),
                      SizedBox(height: 8.h),
                      Container(
                        width: 80,
                        height: 10,
                        decoration: BoxDecoration(
                          color: AppColors.neutral100,
                          borderRadius: BorderRadius.circular(4.r),
                        ),
                      ),
                      SizedBox(height: 8.h),
                      Container(
                        width: 160,
                        height: 10,
                        decoration: BoxDecoration(
                          color: AppColors.neutral100,
                          borderRadius: BorderRadius.circular(4.r),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════
  // ERROR STATE
  // ═══════════════════════════════════════════════════════════════════

  Widget _buildErrorState(VoidCallback onRetry) {
    return Center(
      child: Padding(
        padding: EdgeInsets.all(32.w),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: const BoxDecoration(
                color: AppColors.error50,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.wifi_off_rounded,
                  size: 36, color: AppColors.errorColor),
            ),
            SizedBox(height: 20.h),
            Text(
              "تعذر تحميل المتاجر",
              style: GoogleFonts.cairo(
                  fontSize: 18.sp,
                  fontWeight: FontWeight.bold,
                  color: AppColors.neutral700),
            ),
            SizedBox(height: 8.h),
            Text(
              "تحقق من اتصالك بالإنترنت وحاول مرة أخرى",
              textAlign: TextAlign.center,
              style:
                  GoogleFonts.cairo(fontSize: 14.sp, color: AppColors.neutral500),
            ),
            SizedBox(height: 24.h),
            GestureDetector(
              onTap: onRetry,
              child: Container(
                padding:
                    EdgeInsets.symmetric(horizontal: 28.w, vertical: 12.h),
                decoration: BoxDecoration(
                  gradient: AppColors.primaryGradient,
                  borderRadius: BorderRadius.circular(12.r),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.refresh, size: 18, color: Colors.white),
                    SizedBox(width: 8.w),
                    Text(
                      'إعادة المحاولة',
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
          ],
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════
  // EMPTY STATE
  // ═══════════════════════════════════════════════════════════════════

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: const BoxDecoration(
              color: AppColors.neutral100,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.search_off,
                size: 36, color: AppColors.neutral300),
          ),
          SizedBox(height: 20.h),
          Text(
            "لا توجد نتائج مطابقة",
            style: GoogleFonts.cairo(
                fontSize: 18.sp,
                fontWeight: FontWeight.bold,
                color: AppColors.neutral600),
          ),
          SizedBox(height: 8.h),
          Text(
            "جرّب تغيير كلمات البحث أو الفلاتر",
            style: GoogleFonts.cairo(fontSize: 14.sp, color: AppColors.neutral400),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
// FILTER CHIP
// ═══════════════════════════════════════════════════════════════════

class _FilterChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _FilterChip(
      {required this.label, required this.isSelected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 6.h),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary500 : Colors.white,
          borderRadius: BorderRadius.circular(20.r),
          border: Border.all(
              color: isSelected ? AppColors.primary500 : AppColors.neutral200),
        ),
        child: Text(
          label,
          style: GoogleFonts.cairo(
            color: isSelected ? Colors.white : AppColors.neutral500,
            fontSize: 12.sp,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
