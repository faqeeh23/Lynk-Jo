// lib/core/providers/connectivity_provider.dart
// F16: Offline Mode — monitors network connectivity and triggers sync on reconnect
import 'dart:io';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../services/offline_queue_service.dart';
import 'api_providers.dart';

/// Stream of connectivity results from connectivity_plus
final connectivityStreamProvider =
    StreamProvider<List<ConnectivityResult>>((ref) {
  return Connectivity().onConnectivityChanged;
});

/// Real internet check — pings api.lynkjo.com
/// Returns true if we can reach the server, false if unreachable
Future<bool> _hasRealInternet() async {
  try {
    // ignore: deprecated_member_use
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 3);
    final req =
        await client.headUrl(Uri.parse('https://api.lynkjo.com/health'));
    final resp = await req.close();
    client.close();
    return resp.statusCode < 500;
  } catch (_) {
    return false;
  }
}

/// Notifier that combines interface check + real HTTP ping
/// so the OfflineBanner only shows when internet is truly unreachable
class RealConnectivityNotifier extends AsyncNotifier<bool> {
  @override
  Future<bool> build() async {
    // Watch interface changes — re-run check on each change
    ref.watch(connectivityStreamProvider);
    return _hasRealInternet();
  }
}

final isOnlineProvider =
    AsyncNotifierProvider<RealConnectivityNotifier, bool>(
  RealConnectivityNotifier.new,
);

/// Notifier that syncs the offline queue whenever connectivity is restored
class ConnectivitySyncNotifier extends AsyncNotifier<void> {
  bool _wasOffline = false;

  @override
  Future<void> build() async {
    // Watch connectivity changes
    final conn = ref.watch(connectivityStreamProvider);

    conn.whenData((results) async {
      final isOnline = results.any((r) => r != ConnectivityResult.none);

      if (!isOnline) {
        _wasOffline = true;
        debugPrint('[CONNECTIVITY] 📴 Device is offline');
      } else if (_wasOffline && isOnline) {
        // Just came back online — flush the queue
        _wasOffline = false;
        debugPrint('[CONNECTIVITY] 📶 Back online — syncing offline queue...');
        await _syncQueue();
      }
    });
  }

  Future<void> _syncQueue() async {
    final queue = OfflineQueueService();
    final api = ref.read(apiClientProvider);

    await queue.syncAll(
      onSync: (request) async {
        try {
          if (request.method == 'POST') {
            await api.post(request.endpoint, data: request.body);
          } else if (request.method == 'DELETE') {
            await api.delete(request.endpoint);
          }
          return true;
        } catch (e) {
          debugPrint('[CONNECTIVITY SYNC] ❌ Failed: ${request.endpoint} — $e');
          return false;
        }
      },
    );
  }
}

final connectivitySyncProvider =
    AsyncNotifierProvider<ConnectivitySyncNotifier, void>(
        ConnectivitySyncNotifier.new);
