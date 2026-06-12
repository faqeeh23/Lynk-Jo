// lib/shared/widgets/banner_carousel.dart
// Banner Carousel Widget with Auto-play

import 'package:flutter/material.dart';
import 'package:carousel_slider/carousel_slider.dart';
import 'package:smooth_page_indicator/smooth_page_indicator.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:shimmer/shimmer.dart';

import '../../core/models/banner_model.dart';
import '../../core/providers/banners_provider.dart';
import '../../core/services/custom_image_cache_manager.dart';
import '../../core/theme/app_colors.dart';

class BannerCarousel extends HookConsumerWidget {
  const BannerCarousel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bannersAsync = ref.watch(bannersProvider);
    final currentIndex = useState(0);

    return bannersAsync.when(
      data: (banners) {
        if (banners.isEmpty) {
          return const SizedBox.shrink();
        }

        // Filter only active banners
        final activeBanners = banners.where((b) => b.isActive).toList();

        if (activeBanners.isEmpty) {
          return const SizedBox.shrink();
        }

        return Column(
          children: [
            CarouselSlider.builder(
              itemCount: activeBanners.length,
              itemBuilder: (context, index, realIndex) {
                final banner = activeBanners[index];
                return _BannerCard(banner: banner);
              },
              options: CarouselOptions(
                height: 180,
                viewportFraction: 0.92,
                autoPlay: true,
                autoPlayInterval: const Duration(seconds: 3),
                autoPlayAnimationDuration: const Duration(milliseconds: 800),
                autoPlayCurve: Curves.fastOutSlowIn,
                enlargeCenterPage: true,
                enlargeFactor: 0.15,
                onPageChanged: (index, reason) {
                  currentIndex.value = index;
                },
              ),
            ),
            const SizedBox(height: 12),
            // Page Indicator
            AnimatedSmoothIndicator(
              activeIndex: currentIndex.value,
              count: activeBanners.length,
              effect: const ExpandingDotsEffect(
                dotHeight: 8,
                dotWidth: 8,
                activeDotColor: AppColors.primaryColor,
                dotColor: AppColors.neutral300,
                expansionFactor: 3,
              ),
            ),
          ],
        );
      },
      loading: () => _BannerCarouselSkeleton(),
      error: (error, stack) => const SizedBox.shrink(),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════
// BANNER CARD
// ═══════════════════════════════════════════════════════════════════════

class _BannerCard extends StatelessWidget {
  final AppBanner banner;

  const _BannerCard({required this.banner});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(horizontal: 4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: CachedNetworkImage(
          imageUrl: banner.imageUrl,
          cacheManager: CustomImageCacheManager(),
          fit: BoxFit.cover,
          placeholder: (context, url) => Container(
            color: AppColors.neutral100,
            child: const Center(
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: AppColors.primaryColor,
              ),
            ),
          ),
          errorWidget: (context, url, error) => Container(
            color: AppColors.neutral100,
            child: const Center(
              child: Icon(
                Icons.broken_image_outlined,
                color: Colors.grey,
                size: 40,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════
// BANNER CAROUSEL SKELETON (LOADING STATE)
// ═══════════════════════════════════════════════════════════════════════

class _BannerCarouselSkeleton extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Shimmer.fromColors(
          baseColor: AppColors.neutral100,
          highlightColor: AppColors.neutral50,
          child: Container(
            height: 180,
            margin: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
            ),
          ),
        ),
        const SizedBox(height: 12),
        // Skeleton indicators
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(
            3,
            (index) => Container(
              margin: const EdgeInsets.symmetric(horizontal: 4),
              width: 8,
              height: 8,
              decoration: const BoxDecoration(
                color: AppColors.neutral200,
                shape: BoxShape.circle,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
