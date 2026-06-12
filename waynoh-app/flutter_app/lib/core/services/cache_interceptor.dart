// lib/core/services/cache_interceptor.dart
// Bounded LRU HTTP response cache for Dio.

import 'dart:collection';

import 'package:dio/dio.dart';

class CachedResponse {
  final Response response;
  final DateTime timestamp;
  final int ttlSeconds;

  CachedResponse({
    required this.response,
    required this.timestamp,
    required this.ttlSeconds,
  });

  bool get isExpired {
    final diff = DateTime.now().difference(timestamp).inSeconds;
    return diff > ttlSeconds;
  }
}

/// In-memory response cache.
///
/// - **Bounded**: evicts oldest entry once [_maxEntries] is reached so the
///   cache cannot grow unbounded with unique query strings.
/// - **LRU**: a cache hit moves the entry to the front, so the least
///   recently used entries are evicted first.
/// - **TTL per path**: only a few GET endpoints are cached.
class CacheInterceptor extends Interceptor {
  // LinkedHashMap preserves insertion order so we can do O(1) LRU eviction
  // by removing from the front and re-inserting at the end on access.
  final LinkedHashMap<String, CachedResponse> _cache =
      LinkedHashMap<String, CachedResponse>();

  /// Hard cap on cached entries. Each entry stores a Dio Response — keep it
  /// modest so we do not hold large JSON payloads indefinitely.
  static const int _maxEntries = 100;

  /// Cache TTL configuration (path substring → seconds).
  static const Map<String, int> _cacheTTLs = {
    '/products': 300, // 5 minutes
    '/stores': 600, // 10 minutes
    '/stores/trending': 900, // 15 minutes
  };

  String _generateKey(RequestOptions options) {
    final uri = options.uri.toString();
    final params = options.queryParameters.toString();
    return '$uri:$params';
  }

  int _getTTL(String path) {
    for (final entry in _cacheTTLs.entries) {
      if (path.contains(entry.key)) {
        return entry.value;
      }
    }
    return 0;
  }

  bool _shouldCache(RequestOptions options) {
    if (options.method != 'GET') return false;

    final path = options.uri.path;

    // NEVER cache user-specific follow state — these must always be fresh.
    if (path.contains('is-following') ||
        path.contains('/follow') ||
        path.contains('/following')) {
      return false;
    }

    return _getTTL(path) > 0;
  }

  void _touch(String key, CachedResponse value) {
    // Move-to-end = most recently used.
    _cache.remove(key);
    _cache[key] = value;
  }

  void _evictIfNeeded() {
    while (_cache.length > _maxEntries) {
      _cache.remove(_cache.keys.first);
    }
  }

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    if (!_shouldCache(options)) {
      return handler.next(options);
    }

    final key = _generateKey(options);
    final cached = _cache[key];

    if (cached != null) {
      if (cached.isExpired) {
        _cache.remove(key);
      } else {
        _touch(key, cached);
        return handler.resolve(cached.response);
      }
    }

    return handler.next(options);
  }

  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    final options = response.requestOptions;

    if (_shouldCache(options)) {
      final key = _generateKey(options);
      final ttl = _getTTL(options.uri.path);

      _cache[key] = CachedResponse(
        response: response,
        timestamp: DateTime.now(),
        ttlSeconds: ttl,
      );
      _evictIfNeeded();
    }

    return handler.next(response);
  }

  /// Clear all cache.
  void clearAll() {
    _cache.clear();
  }

  /// Clear cache for specific pattern.
  void clearPattern(String pattern) {
    _cache.removeWhere((key, _) => key.contains(pattern));
  }

  /// Get cache stats.
  Map<String, dynamic> getStats() {
    int valid = 0;
    int expired = 0;

    for (final entry in _cache.entries) {
      if (entry.value.isExpired) {
        expired++;
      } else {
        valid++;
      }
    }

    return {
      'total': _cache.length,
      'valid': valid,
      'expired': expired,
      'maxEntries': _maxEntries,
    };
  }
}
