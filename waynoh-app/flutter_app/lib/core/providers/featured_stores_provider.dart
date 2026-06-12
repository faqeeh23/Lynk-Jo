// lib/core/providers/featured_stores_provider.dart
// Provider for Featured Stores with GPS-based sorting

import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'api_providers.dart';
import '../../shared/cards/store_card.dart';

/// Provider for fetching featured stores (sorted by distance if GPS enabled)
final featuredStoresProvider =
    FutureProvider.autoDispose<List<Store>>((ref) async {
  final api = ref.read(apiClientProvider);
  try {
    // Try to get user location (non-blocking)
    Position? position;
    try {
      // Check if location services are enabled
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (serviceEnabled) {
        LocationPermission permission = await Geolocator.checkPermission();
        if (permission == LocationPermission.denied) {
          permission = await Geolocator.requestPermission();
        }

        if (permission == LocationPermission.whileInUse ||
            permission == LocationPermission.always) {
          // Get current position with timeout
          position = await Geolocator.getCurrentPosition(
            locationSettings: const LocationSettings(
              accuracy: LocationAccuracy.medium,
              timeLimit: Duration(seconds: 3),
            ),
          ).timeout(
            const Duration(seconds: 3),
            onTimeout: () => throw Exception('Timeout'),
          );
        }
      }
    } catch (e) {
      // Location failed - continue without it
      position = null;
    }

    // Build query parameters
    final queryParams = <String, dynamic>{'limit': 10};
    if (position != null) {
      queryParams['lat'] = position.latitude;
      queryParams['lng'] = position.longitude;
    }

    final response =
        await api.get('/stores/featured', queryParameters: queryParams);

    final data = response.data['stores'] as List? ?? [];

    return data.map((s) => Store.fromJson(s as Map<String, dynamic>)).toList();
  } catch (e) {
    // Return empty list on error (fail gracefully)
    return [];
  }
});
