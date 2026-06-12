// lib/core/services/hive_cache_service.dart
import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'dart:convert';

/// Local caching service using Hive for offline support
/// Provides cache-first strategy with expiration
/// 🔒 Uses AES encryption for sensitive data
class HiveCacheService {
  static const String _productsBoxName = 'products_cache';
  static const String _storesBoxName = 'stores_cache';
  // F16: new boxes
  static const String _homeBoxName = 'home_cache';
  static const String _favoritesBoxName = 'favorites_cache';
  static const String _profileBoxName = 'profile_cache';
  static const String _metaBoxName = 'cache_meta';
  static const String _encryptionKeyStorageKey = 'hive_encryption_key';

  static const _secureStorage = FlutterSecureStorage(
    aOptions: AndroidOptions(),
  );

  late Box<String> _productsBox;
  late Box<String> _storesBox;
  late Box<String> _homeBox;
  late Box<String> _favoritesBox;
  late Box<String> _profileBox;
  late Box<dynamic> _metaBox;

  static final HiveCacheService _instance = HiveCacheService._internal();
  factory HiveCacheService() => _instance;
  HiveCacheService._internal();

  /// Get or generate encryption key
  Future<Uint8List> _getEncryptionKey() async {
    String? keyString =
        await _secureStorage.read(key: _encryptionKeyStorageKey);

    if (keyString == null) {
      final key = Hive.generateSecureKey();
      await _secureStorage.write(
        key: _encryptionKeyStorageKey,
        value: base64Encode(key),
      );
      debugPrint('[HIVE] 🔑 Generated new encryption key');
      return Uint8List.fromList(key);
    }

    return Uint8List.fromList(base64Decode(keyString));
  }

  /// Initialize Hive and open boxes with AES encryption
  Future<void> init() async {
    await Hive.initFlutter();

    final encryptionKey = await _getEncryptionKey();
    final encryptionCipher = HiveAesCipher(encryptionKey);

    _productsBox = await Hive.openBox<String>(
      _productsBoxName,
      encryptionCipher: encryptionCipher,
    );

    _storesBox = await Hive.openBox<String>(
      _storesBoxName,
      encryptionCipher: encryptionCipher,
    );

    // F16: open new boxes
    _homeBox = await Hive.openBox<String>(
      _homeBoxName,
      encryptionCipher: encryptionCipher,
    );

    _favoritesBox = await Hive.openBox<String>(
      _favoritesBoxName,
      encryptionCipher: encryptionCipher,
    );

    _profileBox = await Hive.openBox<String>(
      _profileBoxName,
      encryptionCipher: encryptionCipher,
    );

    _metaBox = await Hive.openBox(_metaBoxName);

    debugPrint('[HIVE] ✅ Cache initialized with AES-256 encryption (5 boxes)');
  }

  /// Get from cache with expiration check
  Future<Map<String, dynamic>?> get(String key,
      {required String boxName}) async {
    try {
      final box = _getBox(boxName);
      final cachedData = box.get(key);

      if (cachedData == null) {
        debugPrint('[HIVE MISS] $key');
        return null;
      }

      // Check expiration
      final expiryKey = '${key}_expiry';
      final expiry = _metaBox.get(expiryKey) as int?;

      if (expiry != null && DateTime.now().millisecondsSinceEpoch > expiry) {
        debugPrint('[HIVE EXPIRED] $key');
        await delete(key, boxName: boxName);
        return null;
      }

      debugPrint('[HIVE HIT] $key');
      return jsonDecode(cachedData);
    } catch (e) {
      debugPrint('[HIVE ERROR] Get failed: $e');
      return null;
    }
  }

  /// Get a raw list from cache (for list responses)
  Future<List<dynamic>?> getList(String key, {required String boxName}) async {
    try {
      final box = _getBox(boxName);
      final cachedData = box.get(key);
      if (cachedData == null) {
        debugPrint('[HIVE LIST MISS] $key');
        return null;
      }
      final expiryKey = '${key}_expiry';
      final expiry = _metaBox.get(expiryKey) as int?;
      if (expiry != null && DateTime.now().millisecondsSinceEpoch > expiry) {
        debugPrint('[HIVE LIST EXPIRED] $key');
        await deleteList(key, boxName: boxName);
        return null;
      }
      debugPrint('[HIVE LIST HIT] $key');
      return jsonDecode(cachedData) as List<dynamic>;
    } catch (e) {
      debugPrint('[HIVE LIST ERROR] Get failed: $e');
      return null;
    }
  }

  /// Set cache with TTL (in seconds)
  Future<void> set(
    String key,
    Map<String, dynamic> data, {
    required String boxName,
    int ttlSeconds = 300,
  }) async {
    try {
      final box = _getBox(boxName);
      await box.put(key, jsonEncode(data));
      final expiryKey = '${key}_expiry';
      final expiryTime =
          DateTime.now().millisecondsSinceEpoch + (ttlSeconds * 1000);
      await _metaBox.put(expiryKey, expiryTime);
      debugPrint('[HIVE SET] $key (TTL: ${ttlSeconds}s)');
    } catch (e) {
      debugPrint('[HIVE ERROR] Set failed: $e');
    }
  }

  /// Set a list in cache with TTL
  Future<void> setList(
    String key,
    List<dynamic> data, {
    required String boxName,
    int ttlSeconds = 300,
  }) async {
    try {
      final box = _getBox(boxName);
      await box.put(key, jsonEncode(data));
      final expiryKey = '${key}_expiry';
      final expiryTime =
          DateTime.now().millisecondsSinceEpoch + (ttlSeconds * 1000);
      await _metaBox.put(expiryKey, expiryTime);
      debugPrint('[HIVE SET LIST] $key (TTL: ${ttlSeconds}s)');
    } catch (e) {
      debugPrint('[HIVE ERROR] SetList failed: $e');
    }
  }

  /// Delete from cache
  Future<void> delete(String key, {required String boxName}) async {
    try {
      final box = _getBox(boxName);
      await box.delete(key);
      await _metaBox.delete('${key}_expiry');
      debugPrint('[HIVE DELETE] $key');
    } catch (e) {
      debugPrint('[HIVE ERROR] Delete failed: $e');
    }
  }

  Future<void> deleteList(String key, {required String boxName}) =>
      delete(key, boxName: boxName);

  /// Clear all cache for a box
  Future<void> clearBox(String boxName) async {
    try {
      final box = _getBox(boxName);
      await box.clear();
      debugPrint('[HIVE CLEAR] $boxName');
    } catch (e) {
      debugPrint('[HIVE ERROR] Clear failed: $e');
    }
  }

  /// Clear ALL boxes (e.g. on logout)
  Future<void> clearAll() async {
    for (final name in [
      'products',
      'stores',
      'home',
      'favorites',
      'profile',
    ]) {
      await clearBox(name);
    }
    debugPrint('[HIVE] 🗑️ All caches cleared');
  }

  /// Get cache statistics
  Map<String, dynamic> getStats() {
    return {
      'products_count': _productsBox.length,
      'stores_count': _storesBox.length,
      'home_count': _homeBox.length,
      'favorites_count': _favoritesBox.length,
      'profile_count': _profileBox.length,
    };
  }

  // ─────────────────────────── helpers ───────────────────────────

  Box<String> _getBox(String boxName) {
    switch (boxName) {
      case 'products':
        return _productsBox;
      case 'stores':
        return _storesBox;
      case 'home':
        return _homeBox;
      case 'favorites':
        return _favoritesBox;
      case 'profile':
        return _profileBox;
      default:
        throw ArgumentError('Unknown box: $boxName');
    }
  }
}

/// TTL constants (in seconds)
class CacheTTL {
  static const int home = 10 * 60; // 10 min
  static const int products = 5 * 60; // 5 min
  static const int stores = 5 * 60; // 5 min
  static const int favorites = 30 * 60; // 30 min (rarely changes)
  static const int profile = 60 * 60; // 1 hour
}

/// Cache keys helper
class CacheKeys {
  static String productsList({
    String? category,
    String? shopId,
    int limit = 20,
    int offset = 0,
  }) {
    return 'products_${category ?? 'all'}_${shopId ?? 'all'}_${limit}_$offset';
  }

  static String productSingle(String productId) => 'product_$productId';

  static String storesList({
    String? city,
    String? storeType,
    int limit = 20,
    int offset = 0,
  }) {
    return 'stores_${city ?? 'all'}_${storeType ?? 'all'}_${limit}_$offset';
  }

  static String storeSingle(String storeId) => 'store_$storeId';

  static String trending({int limit = 10}) => 'trending_stores_$limit';

  // F16: new keys
  static const String homeConfig = 'home_config';
  static const String homeSections = 'home_sections';
  static const String favoritesList = 'favorites_list';
  static const String profileMe = 'profile_me';
}
