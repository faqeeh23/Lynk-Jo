// lib/core/widgets/optimized_cached_image.dart
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_blurhash/flutter_blurhash.dart';
import '../services/custom_image_cache_manager.dart';
import '../theme/app_colors.dart';

/// Optimized cached network image widget with:
/// - BlurHash placeholder
/// - Custom cache manager (200 image limit, 7-day stale period)
/// - Automatic error handling
/// - Theme-aware placeholder and error colours (no rogue `Colors.*`)
class OptimizedCachedImage extends StatelessWidget {
  final String imageUrl;
  final String? blurHash;
  final BoxFit fit;
  final double? width;
  final double? height;
  final BorderRadius? borderRadius;
  final Widget? errorWidget;

  const OptimizedCachedImage({
    super.key,
    required this.imageUrl,
    this.blurHash,
    this.fit = BoxFit.cover,
    this.width,
    this.height,
    this.borderRadius,
    this.errorWidget,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    Widget imageWidget = CachedNetworkImage(
      imageUrl: imageUrl,
      cacheManager: CustomImageCacheManager(),
      fit: fit,
      width: width,
      height: height,
      placeholder: (context, url) {
        if (blurHash != null && blurHash!.isNotEmpty) {
          return BlurHash(hash: blurHash!, imageFit: fit);
        }
        return Container(
          color: AppColors.borderColor,
          child: Center(
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: cs.primary,
            ),
          ),
        );
      },
      errorWidget: (context, url, error) {
        return errorWidget ??
            Container(
              color: AppColors.backgroundDark,
              child: Icon(
                Icons.broken_image_outlined,
                color: AppColors.textTertiary,
                size: 40,
              ),
            );
      },
    );

    if (borderRadius != null) {
      return ClipRRect(borderRadius: borderRadius!, child: imageWidget);
    }

    return imageWidget;
  }
}
