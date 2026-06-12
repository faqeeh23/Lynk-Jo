// lib/features/admin/providers/store_stats_provider.dart
// Depends only on [AdminRepository].

import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../models/store_stats.dart';
import '../presentation/providers/admin_repository_provider.dart';

final storeStatsProvider =
    FutureProvider.autoDispose<List<StoreStats>>((ref) async {
  final result = await ref.read(adminRepositoryProvider).getStoreStats();
  return result.fold((f) => throw Exception(f.message), (v) => v);
});
