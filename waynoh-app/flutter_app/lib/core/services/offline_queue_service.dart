// lib/core/services/offline_queue_service.dart
import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'dart:convert';

/// Offline queue for failed API requests
/// Stores requests locally and syncs when online
class OfflineQueueService {
  static const String _boxName = 'offline_queue';

  late Box<String> _box;
  bool _isSyncing = false;

  static final OfflineQueueService _instance = OfflineQueueService._internal();
  factory OfflineQueueService() => _instance;
  OfflineQueueService._internal();

  /// Initialize the offline queue
  Future<void> init() async {
    _box = await Hive.openBox<String>(_boxName);
    debugPrint('[OFFLINE QUEUE] ✅ Initialized (${_box.length} pending)');
  }

  /// Add request to queue
  Future<void> enqueue(QueuedRequest request) async {
    final json = jsonEncode(request.toJson());
    await _box.add(json);

    debugPrint(
        '[OFFLINE QUEUE] ➕ Added: ${request.endpoint} (total: ${_box.length})');
  }

  /// Get all pending requests
  List<QueuedRequest> getPending() {
    final requests = <QueuedRequest>[];

    for (var i = 0; i < _box.length; i++) {
      final json = _box.getAt(i);
      if (json != null) {
        try {
          final data = jsonDecode(json) as Map<String, dynamic>;
          requests.add(QueuedRequest.fromJson(data));
        } catch (e) {
          debugPrint('[OFFLINE QUEUE] ❌ Failed to parse request: $e');
        }
      }
    }

    return requests;
  }

  /// Remove request from queue
  Future<void> dequeue(int index) async {
    await _box.deleteAt(index);
    debugPrint(
        '[OFFLINE QUEUE] ➖ Removed index $index (remaining: ${_box.length})');
  }

  /// Clear all pending requests
  Future<void> clear() async {
    await _box.clear();
    debugPrint('[OFFLINE QUEUE] 🗑️ Cleared all pending requests');
  }

  /// Sync all pending requests
  Future<SyncResult> syncAll({
    required Future<bool> Function(QueuedRequest) onSync,
  }) async {
    if (_isSyncing) {
      debugPrint('[OFFLINE QUEUE] ⏳ Sync already in progress, skipping...');
      return SyncResult(success: 0, failed: 0, total: 0);
    }
    _isSyncing = true;

    try {
      final pending = getPending();
    int success = 0;
    int failed = 0;

    debugPrint('[OFFLINE QUEUE] 🔄 Syncing ${pending.length} requests...');

    // Sync in reverse order to maintain indices
    for (var i = pending.length - 1; i >= 0; i--) {
      try {
        final result = await onSync(pending[i]);

        if (result) {
          await dequeue(i);
          success++;
        } else {
          failed++;
        }
      } catch (e) {
        debugPrint('[OFFLINE QUEUE] ❌ Sync failed for index $i: $e');
        failed++;
      }
    }

    debugPrint(
        '[OFFLINE QUEUE] ✅ Sync complete: $success success, $failed failed');

      return SyncResult(
        success: success,
        failed: failed,
        total: pending.length,
      );
    } finally {
      _isSyncing = false;
    }
  }
}

/// Queued request model
class QueuedRequest {
  final String endpoint;
  final String method;
  final Map<String, dynamic>? body;
  final Map<String, String>? headers;
  final DateTime timestamp;

  QueuedRequest({
    required this.endpoint,
    required this.method,
    this.body,
    this.headers,
    DateTime? timestamp,
  }) : timestamp = timestamp ?? DateTime.now();

  Map<String, dynamic> toJson() => {
        'endpoint': endpoint,
        'method': method,
        'body': body,
        'headers': headers,
        'timestamp': timestamp.toIso8601String(),
      };

  factory QueuedRequest.fromJson(Map<String, dynamic> json) {
    return QueuedRequest(
      endpoint: json['endpoint'] as String,
      method: json['method'] as String,
      body: json['body'] as Map<String, dynamic>?,
      headers: (json['headers'] as Map<String, dynamic>?)?.map(
        (key, value) => MapEntry(key, value.toString()),
      ),
      timestamp: DateTime.parse(json['timestamp'] as String),
    );
  }
}

/// Sync result
class SyncResult {
  final int success;
  final int failed;
  final int total;

  SyncResult({
    required this.success,
    required this.failed,
    required this.total,
  });

  bool get hasFailures => failed > 0;
  bool get allSuccess => success == total;
}
