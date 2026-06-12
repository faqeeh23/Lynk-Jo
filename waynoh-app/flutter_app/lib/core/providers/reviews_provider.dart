import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../models/review_model.dart';
import '../services/reviews_api.dart';
import 'api_providers.dart';

/// Reviews API instance
final reviewsApiProvider = Provider<ReviewsApi>((ref) {
  final client = ref.watch(apiClientProvider);
  return ReviewsApi(client);
});

/// Product reviews provider (family by productId)
final productReviewsProvider =
    FutureProvider.family<List<Review>, String>((ref, productId) async {
  final api = ref.watch(reviewsApiProvider);
  return api.getProductReviews(productId);
});

/// Store reviews provider (family by storeId)
final storeReviewsProvider =
    FutureProvider.family<List<Review>, String>((ref, storeId) async {
  final api = ref.watch(reviewsApiProvider);
  return api.getStoreReviews(storeId);
});

/// Store review stats provider (family by storeId)
final storeReviewStatsProvider =
    FutureProvider.family<ReviewStats?, String>((ref, storeId) async {
  final api = ref.watch(reviewsApiProvider);
  return api.getStoreReviewStats(storeId);
});
