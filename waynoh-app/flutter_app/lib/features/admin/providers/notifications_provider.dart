// lib/features/admin/providers/notifications_provider.dart
// Handles sending push notifications and loading history.
// Depends only on [AdminRepository].

import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../presentation/providers/admin_repository_provider.dart';

// ── Notification history ──────────────────────────────────────────────────────

final notificationHistoryProvider =
    FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
  final result =
      await ref.read(adminRepositoryProvider).getNotificationHistory();
  return result.fold((f) => throw Exception(f.message), (v) => v);
});

// ── Searchable action results (products / stores) ────────────────────────────

class ActionSearchState {
  final List<Map<String, dynamic>> results;
  final bool isSearching;

  const ActionSearchState({this.results = const [], this.isSearching = false});

  ActionSearchState copyWith({
    List<Map<String, dynamic>>? results,
    bool? isSearching,
  }) =>
      ActionSearchState(
        results: results ?? this.results,
        isSearching: isSearching ?? this.isSearching,
      );
}

// ── Send Notification Notifier ────────────────────────────────────────────────

class SendNotificationState {
  final bool isSending;
  final String? successMessage;
  final String? error;

  const SendNotificationState({
    this.isSending = false,
    this.successMessage,
    this.error,
  });
}

class SendNotificationNotifier extends Notifier<SendNotificationState> {
  @override
  SendNotificationState build() => const SendNotificationState();

  Future<bool> send(Map<String, dynamic> payload) async {
    state = const SendNotificationState(isSending: true);
    final result =
        await ref.read(adminRepositoryProvider).sendNotification(payload);
    return result.fold(
      (f) {
        state = SendNotificationState(error: f.message);
        return false;
      },
      (data) {
        state = SendNotificationState(
            successMessage: data['message'] as String? ?? 'تم الإرسال بنجاح');
        ref.invalidate(notificationHistoryProvider);
        return true;
      },
    );
  }
}

final sendNotificationProvider =
    NotifierProvider<SendNotificationNotifier, SendNotificationState>(
        SendNotificationNotifier.new);
