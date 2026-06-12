import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'api_providers.dart';

/// Fetches delivered orders that the user hasn't reviewed yet.
/// Returns a list of maps with order_id, product_id, store_id, product_name, product_image.
final pendingReviewsProvider =
    FutureProvider<List<Map<String, dynamic>>>((ref) async {
  final api = ref.read(apiClientProvider);
  try {
    final response = await api.get('/reviews/pending');
    final data = response.data;
    if (data is Map && data['pending'] is List) {
      return List<Map<String, dynamic>>.from(data['pending']);
    }
    return [];
  } catch (e) {
    // Silently fail — this is a nice-to-have prompt
    return [];
  }
});
