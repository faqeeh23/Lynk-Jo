// lib/features/admin/presentation/providers/admin_repository_provider.dart
// DI wiring for the admin domain/data layers.

import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../../../../core/providers/api_providers.dart';
import '../../domain/repositories/admin_repository.dart';
import '../../data/data_sources/admin_remote_data_source.dart';
import '../../data/repositories/admin_repository_impl.dart';
import '../../services/admin_stores_api.dart';
import '../../services/featured_stores_api.dart';
import '../../services/store_stats_api.dart';

final adminRemoteDataSourceProvider = Provider<AdminRemoteDataSource>((ref) {
  final client = ref.read(apiClientProvider);
  return AdminRemoteDataSourceImpl(
    apiClient: client,
    adminStoresApi: AdminStoresApi(client),
    featuredStoresApi: FeaturedStoresApi(client),
    storeStatsApi: StoreStatsApi(client),
  );
});

final adminRepositoryProvider = Provider<AdminRepository>((ref) {
  return AdminRepositoryImpl(ref.read(adminRemoteDataSourceProvider));
});
