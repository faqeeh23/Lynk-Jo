import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:heroicons/heroicons.dart' as hi;
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'dart:async';
import 'package:fpdart/fpdart.dart';
import '../../core/error/failures.dart';
import '../../core/theme/app_colors.dart';
import '../../core/providers/repository_providers.dart';
import '../../core/providers/search_provider.dart';
import '../../shared/cards/product_card.dart';
import '../../shared/cards/store_card.dart' as sc;
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/sticky_filters_bar.dart';

class SmartSearchScreen extends ConsumerStatefulWidget {
  final String? initialQuery;
  final String? categoryId;

  const SmartSearchScreen({super.key, this.initialQuery, this.categoryId});

  @override
  ConsumerState<SmartSearchScreen> createState() => _SmartSearchScreenState();
}

class _SmartSearchScreenState extends ConsumerState<SmartSearchScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final SearchController _searchController = SearchController();
  Timer? _debounce;
  final List<String> _recentSearches = ['تيشيرت صيفي', 'زارا', 'نايك'];
  List<String> _selectedFilters = [];
  List<Map<String, String>> _remoteSuggestions = [];
  bool _isLoadingSuggestions = false;
  int _suggestionRequestSeq = 0;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(_onTabChanged);
    _searchController.addListener(_onSearchControllerChanged);

    if (widget.initialQuery != null) {
      _searchController.text = widget.initialQuery!;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _performSearch(widget.initialQuery!);
      });
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.removeListener(_onSearchControllerChanged);
    _searchController.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  void _onTabChanged() {
    if (_tabController.indexIsChanging) return;
    setState(() {
      _selectedFilters.clear();
    });
    final q = _searchController.text.trim();
    if (q.length >= 2) {
      _debounce?.cancel();
      unawaited(_fetchSuggestions(q));
    }
    _performSearch(_searchController.text);
  }

  void _onSearchChanged(String query) {
    if (_debounce?.isActive ?? false) _debounce!.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () {
      _fetchSuggestions(query);
    });
  }

  void _performSearch(String query) {
    final clean = query.trim();
    if (clean.isEmpty) return;
    _searchController.text = clean;
    _searchController.closeView(clean);
    final type = _tabController.index == 0 ? 'products' : 'stores';
    ref.read(searchProvider.notifier).search(
          clean,
          type: type,
          filters: _filtersToQueryParams(),
        );
  }

  void _onSearchControllerChanged() {
    if (mounted) setState(() {});
  }

  Map<String, dynamic> _filtersToQueryParams() {
    if (_selectedFilters.isEmpty) return const {};
    if (_tabController.index == 0) {
      // Products
      final qp = <String, dynamic>{};
      if (_selectedFilters.contains('في عمّان')) {
        qp['city'] = 'عمان';
      }
      if (_selectedFilters.contains('الأكثر مبيعاً')) {
        qp['sort'] = 'bestsellers';
      }
      return qp;
    } else {
      // Stores
      final hasPhysical = _selectedFilters.contains('متجر فعلي');
      final hasOnline = _selectedFilters.contains('أونلاين');
      if (hasPhysical && !hasOnline) return const {'store_type': 'physical'};
      if (hasOnline && !hasPhysical) return const {'store_type': 'online'};
      return const {};
    }
  }

  Future<void> _fetchSuggestions(String query) async {
    final clean = query.trim();
    if (clean.length < 2) {
      if (mounted) {
        setState(() {
          _remoteSuggestions = [];
          _isLoadingSuggestions = false;
        });
      }
      return;
    }
    final requestId = ++_suggestionRequestSeq;
    if (mounted) {
      setState(() {
        _isLoadingSuggestions = true;
      });
    }
    late Either<Failure, List<Map<String, String>>> result;
    try {
      final isStores = _tabController.index == 1;
      if (isStores) {
        result = await ref
            .read(storeRepositoryProvider)
            .getStoreSuggestions(clean, limit: 5)
            .timeout(
              const Duration(seconds: 10),
              onTimeout: () =>
                  const Right(<Map<String, String>>[]),
            );
      } else {
        result = await ref
            .read(productRepositoryProvider)
            .getSuggestions(clean, limit: 5)
            .timeout(
              const Duration(seconds: 10),
              onTimeout: () =>
                  const Right(<Map<String, String>>[]),
            );
      }
    } catch (_) {
      result = const Right(<Map<String, String>>[]);
    }
    if (!mounted || requestId != _suggestionRequestSeq) return;
    final parsed = result.fold((_) => <Map<String, String>>[], (r) => r);
    setState(() {
      _remoteSuggestions = parsed;
      _isLoadingSuggestions = false;
    });
  }

  void _removeRecentSearch(String search) {
    setState(() {
      _recentSearches.remove(search);
    });
  }

  @override
  Widget build(BuildContext context) {
    final searchState = ref.watch(searchProvider);
    final trendingAsync = ref.watch(trendingSearchesProvider);
    final isQueryEmpty = _searchController.text.trim().isEmpty;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          leading: IconButton(
            icon: hi.HeroIcon(hi.HeroIcons.arrowRight,
                color: AppColors.neutral800),
            onPressed: () => context.pop(),
          ),
          titleSpacing: 0,
          title: Padding(
            padding: EdgeInsets.only(left: 16.w),
            child: SearchAnchor.bar(
              searchController: _searchController,
              barHintText: 'ابحث عن منتجات، متاجر...',
              barElevation: WidgetStateProperty.all(0),
              barBackgroundColor: WidgetStateProperty.all(AppColors.neutral50),
              barSide: WidgetStateProperty.all(
                const BorderSide(color: AppColors.neutral200),
              ),
              barShape: WidgetStateProperty.all(
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.r)),
              ),
              barTextStyle: WidgetStateProperty.all(
                GoogleFonts.cairo(fontSize: 14.sp, color: AppColors.neutral800),
              ),
              viewHintText: 'ابحث عن منتجات، متاجر...',
              viewBackgroundColor: Colors.white,
              onChanged: _onSearchChanged,
              onSubmitted: _performSearch,
              suggestionsBuilder: (context, controller) {
                final query = controller.text.trim();
                final historyMatches = _recentSearches
                    .where((s) => query.isEmpty || s.contains(query))
                    .take(3)
                    .toList();
                final merged = <Map<String, String>>[
                  ...historyMatches
                      .map((s) => {"text": s, "highlighted": s, "source": "history"}),
                  ..._remoteSuggestions
                      .where((s) => !historyMatches.contains(s["text"] ?? "")),
                ];
                if (query.length < 2 && historyMatches.isEmpty) {
                  return const <Widget>[];
                }
                if (_isLoadingSuggestions) {
                  return <Widget>[
                    ListTile(
                      leading: const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                      title: Text(
                        'جارِ تحميل الاقتراحات...',
                        style: GoogleFonts.cairo(fontSize: 13.sp),
                      ),
                    ),
                  ];
                }
                return merged.take(8).map((item) {
                  final text = item["text"] ?? "";
                  final highlighted = item["highlighted"] ?? text;
                  final isHistory = item["source"] == "history";
                  return ListTile(
                    leading: hi.HeroIcon(
                      isHistory ? hi.HeroIcons.clock : hi.HeroIcons.magnifyingGlass,
                      size: 18,
                      color: isHistory ? AppColors.neutral500 : AppColors.primaryColor,
                    ),
                    title: _buildHighlightedText(highlighted),
                    onTap: () => _performSearch(text),
                  );
                }).toList();
              },
            ),
          ),
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(48),
            child: Container(
              decoration: const BoxDecoration(
                border: Border(
                  bottom: BorderSide(color: AppColors.neutral200, width: 1),
                ),
              ),
              child: TabBar(
                controller: _tabController,
                labelColor: AppColors.primaryColor,
                unselectedLabelColor: AppColors.neutral500,
                labelStyle: GoogleFonts.cairo(
                  fontSize: 14.sp,
                  fontWeight: FontWeight.bold,
                ),
                unselectedLabelStyle: GoogleFonts.cairo(
                  fontSize: 14.sp,
                  fontWeight: FontWeight.w600,
                ),
                indicatorColor: AppColors.primaryColor,
                indicatorWeight: 3,
                tabs: const [
                  Tab(text: 'بحث عن منتجات'),
                  Tab(text: 'بحث عن متاجر'),
                ],
              ),
            ),
          ),
        ),
        body: Column(
          children: [
            if (!isQueryEmpty)
              StickyFiltersBar(
                availableFilters: _tabController.index == 0
                    ? ['في عمّان', 'الأكثر مبيعاً']
                    : ['متجر فعلي', 'أونلاين'],
                selectedFilters: _selectedFilters,
                onFiltersChanged: (filters) {
                  setState(() {
                    _selectedFilters = filters;
                  });
                  final q = _searchController.text.trim();
                  if (q.isNotEmpty) {
                    _performSearch(q);
                  }
                },
              ),
            Expanded(
              child: isQueryEmpty
                  ? _buildSearchSuggestions(trendingAsync)
                  : _buildSearchResults(searchState),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchSuggestions(AsyncValue<List<String>> trendingAsync) {
    return SingleChildScrollView(
      padding: EdgeInsets.all(16.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Recent Searches
          if (_recentSearches.isNotEmpty) ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'عمليات البحث الأخيرة',
                  style: GoogleFonts.cairo(
                    fontSize: 16.sp,
                    fontWeight: FontWeight.bold,
                    color: AppColors.neutral800,
                  ),
                ),
                TextButton(
                  onPressed: () {
                    setState(() {
                      _recentSearches.clear();
                    });
                  },
                  child: Text(
                    'مسح',
                    style: GoogleFonts.cairo(
                      fontSize: 12.sp,
                      fontWeight: FontWeight.w600,
                      color: AppColors.neutral500,
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: 8.h),
            Wrap(
              spacing: 8.w,
              runSpacing: 8.h,
              children: _recentSearches.map((search) {
                return InputChip(
                  label: Text(search),
                  labelStyle: GoogleFonts.cairo(
                    fontSize: 13.sp,
                    color: AppColors.neutral700,
                  ),
                  backgroundColor: AppColors.neutral50,
                  deleteIcon: hi.HeroIcon(hi.HeroIcons.xMark, size: 16),
                  onDeleted: () => _removeRecentSearch(search),
                  onPressed: () {
                    _searchController.text = search;
                    _performSearch(search);
                  },
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20.r),
                    side: const BorderSide(color: AppColors.neutral200),
                  ),
                );
              }).toList(),
            ),
            SizedBox(height: 24.h),
          ],

          // Trending Searches (Feature 2)
          Text(
            'الأكثر بحثاً في الأردن 🔥',
            style: GoogleFonts.cairo(
              fontSize: 16.sp,
              fontWeight: FontWeight.bold,
              color: AppColors.neutral800,
            ),
          ),
          SizedBox(height: 12.h),
          trendingAsync.when(
            data: (trending) {
              return Wrap(
                spacing: 8.w,
                runSpacing: 8.h,
                children: trending.map((term) {
                  return ActionChip(
                    label: Text(term),
                    labelStyle: GoogleFonts.cairo(
                      fontSize: 13.sp,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primaryColor,
                    ),
                    backgroundColor: AppColors.accentColor.withValues(alpha: 0.15),
                    side: BorderSide.none,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20.r),
                    ),
                    onPressed: () {
                      _searchController.text = term;
                      _performSearch(term);
                    },
                  );
                }).toList(),
              );
            },
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (_, __) => const SizedBox(),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchResults(SearchState state) {
    if (state.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (state.error != null) {
      return EmptyStateWidget(
        icon: hi.HeroIcons.exclamationTriangle,
        title: 'عذراً',
        subtitle: state.error!,
      );
    }

    if (_tabController.index == 0) {
      // Products
      if (state.products.isEmpty) {
        return const EmptyStateWidget(
          icon: hi.HeroIcons.magnifyingGlass,
          title: 'لا توجد نتائج',
          subtitle: 'لم نتمكن من العثور على منتجات مطابقة لبحثك.',
        );
      }
      return GridView.builder(
        padding: EdgeInsets.all(16.w),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          childAspectRatio: 0.58,
          crossAxisSpacing: 12.w,
          mainAxisSpacing: 16.h,
        ),
        itemCount: state.products.length,
        itemBuilder: (context, index) {
          final product = state.products[index];
          return ProductCard(
            product: product,
            heroTagSuffix: 'search_${product.id}_$index',
            onTap: () => context.push('/product/${product.id}'),
          );
        },
      );
    } else {
      // Stores
      if (state.stores.isEmpty) {
        return const EmptyStateWidget(
          icon: hi.HeroIcons.buildingStorefront,
          title: 'لا توجد نتائج',
          subtitle: 'لم نتمكن من العثور على متاجر مطابقة لبحثك.',
        );
      }
      return ListView.separated(
        padding: EdgeInsets.all(16.w),
        itemCount: state.stores.length,
        separatorBuilder: (_, __) => SizedBox(height: 12.h),
        itemBuilder: (context, index) {
          final store = state.stores[index];
          return sc.StoreCard(
            store: store,
            onTap: () => context.push('/store/${store.id}'),
          );
        },
      );
    }
  }

  Widget _buildHighlightedText(String highlighted) {
    final spans = <TextSpan>[];
    final regex = RegExp(r'<em>(.*?)</em>');
    int last = 0;
    for (final m in regex.allMatches(highlighted)) {
      if (m.start > last) {
        spans.add(TextSpan(text: highlighted.substring(last, m.start)));
      }
      spans.add(TextSpan(
        text: m.group(1) ?? '',
        style: const TextStyle(
          fontWeight: FontWeight.bold,
          color: AppColors.warningColor,
        ),
      ));
      last = m.end;
    }
    if (last < highlighted.length) {
      spans.add(TextSpan(text: highlighted.substring(last)));
    }
    return RichText(
      text: TextSpan(
        style: GoogleFonts.cairo(fontSize: 14.sp, color: AppColors.neutral800),
        children: spans.isEmpty ? [TextSpan(text: highlighted)] : spans,
      ),
    );
  }
}
