// lib/core/services/search_history_service.dart
// Local search history saved to Hive — max 10 entries, LIFO order

import 'package:hive_flutter/hive_flutter.dart';
import 'package:flutter/foundation.dart';

class SearchHistoryService {
  static const _boxName = 'search_history';
  static const _maxEntries = 10;

  /// Open the Hive box (call once at startup or lazily)
  static Future<Box<String>> _openBox() async {
    if (Hive.isBoxOpen(_boxName)) {
      return Hive.box<String>(_boxName);
    }
    return await Hive.openBox<String>(_boxName);
  }

  /// Add a search term (deduplicates and caps at 10)
  static Future<void> add(String query) async {
    final q = query.trim();
    if (q.isEmpty) return;
    try {
      final box = await _openBox();
      // Remove duplicate if exists
      final existing = box.values.toList();
      final dupeIndex = existing.indexWhere(
        (e) => e.toLowerCase() == q.toLowerCase(),
      );
      if (dupeIndex >= 0) {
        await box.deleteAt(dupeIndex);
      }
      // Add at position 0 (newest first) — Hive boxes don't support insert at index,
      // so we rebuild the list
      final updated = [q, ...box.values].take(_maxEntries).toList();
      await box.clear();
      await box.addAll(updated);
    } catch (e) {
      debugPrint('[SearchHistory] Error adding: $e');
    }
  }

  /// Get the list of recent searches (newest first)
  static Future<List<String>> getHistory() async {
    try {
      final box = await _openBox();
      return box.values.toList();
    } catch (e) {
      debugPrint('[SearchHistory] Error getting history: $e');
      return [];
    }
  }

  /// Delete a specific entry
  static Future<void> remove(String query) async {
    try {
      final box = await _openBox();
      final idx = box.values.toList().indexWhere(
            (e) => e.toLowerCase() == query.toLowerCase(),
          );
      if (idx >= 0) await box.deleteAt(idx);
    } catch (e) {
      debugPrint('[SearchHistory] Error removing: $e');
    }
  }

  /// Clear all search history
  static Future<void> clearAll() async {
    try {
      final box = await _openBox();
      await box.clear();
    } catch (e) {
      debugPrint('[SearchHistory] Error clearing: $e');
    }
  }
}
