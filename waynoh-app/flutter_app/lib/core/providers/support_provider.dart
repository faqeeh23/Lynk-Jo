import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../models/support_models.dart';
import 'api_providers.dart';

/// Provider for FAQs
final faqsProvider = FutureProvider.autoDispose<List<SupportFaq>>((ref) async {
  final api = ref.watch(supportApiProvider);
  return await api.getFaqs();
});

/// Provider for App Info
final appInfoProvider = FutureProvider.autoDispose<AppInfo>((ref) async {
  final api = ref.watch(supportApiProvider);
  return await api.getAppInfo();
});


