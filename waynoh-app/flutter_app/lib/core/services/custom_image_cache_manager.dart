// lib/core/services/custom_image_cache_manager.dart
// Custom cache manager to prevent OOM issues on low-end devices
// ═══════════════════════════════════════════════════════════════════════

import 'package:flutter/foundation.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';

/// Custom image cache manager with limits to prevent memory issues
///
/// Configuration:
/// - Max 200 cached images
/// - 7 days staleness period
/// - Automatic cleanup when limit is reached
class CustomImageCacheManager extends CacheManager with ImageCacheManager {
  static const key = 'customImageCache';

  static final CustomImageCacheManager _instance = CustomImageCacheManager._();

  factory CustomImageCacheManager() => _instance;

  CustomImageCacheManager._()
      : super(
          Config(
            key,
            // Maximum number of cached objects (images)
            maxNrOfCacheObjects: 200,

            // Cache duration - 7 days
            stalePeriod: const Duration(days: 7),

            // File system configuration
            fileService: HttpFileService(),
          ),
        );

  /// Clear all cached images
  Future<void> clearCache() async {
    await emptyCache();
    debugPrint('[IMAGE CACHE] 🗑️  Cache cleared');
  }
}

/// Global instance for easy access
final imageCache = CustomImageCacheManager();
