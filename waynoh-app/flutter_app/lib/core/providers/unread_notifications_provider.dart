// lib/core/providers/unread_notifications_provider.dart
// Real-time unread notification count from Firestore

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'auth_provider.dart';

/// Streams the count of unread personal notifications for the current user.
final unreadNotificationsCountProvider = StreamProvider<int>((ref) {
  final authState = ref.watch(authProvider);

  if (!authState.isAuthenticated) {
    return Stream.value(0);
  }

  final userId = authState.user?['uid'] ?? authState.user?['id'] ?? '';
  if (userId.isEmpty) return Stream.value(0);

  return FirebaseFirestore.instance
      .collection('notifications')
      .where('userId', isEqualTo: userId)
      .where('isRead', isEqualTo: false)
      .snapshots()
      .map((snap) => snap.docs.length);
});
