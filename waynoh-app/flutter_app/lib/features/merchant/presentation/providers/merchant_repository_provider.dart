// lib/features/merchant/presentation/providers/merchant_repository_provider.dart

import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../../../../core/services/api_client.dart';
import '../../data/data_sources/merchant_remote_data_source.dart';
import '../../data/repositories/merchant_repository_impl.dart';
import '../../domain/repositories/merchant_repository.dart';

final merchantRepositoryProvider = Provider<MerchantRepository>((ref) {
  final client = ref.watch(apiClientProvider);
  return MerchantRepositoryImpl(MerchantRemoteDataSourceImpl(client));
});
