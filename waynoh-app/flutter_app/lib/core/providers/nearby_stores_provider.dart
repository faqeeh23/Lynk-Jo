// lib/core/providers/nearby_stores_provider.dart
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../../shared/cards/store_card.dart';
import 'home_provider.dart';

const _kMaxDistanceKm = 50.0;
const _kMaxResults = 8;

/// Calculates distance in km using the Haversine formula
double _haversine(double lat1, double lon1, double lat2, double lon2) {
  const r = 6371.0; // Earth radius in km
  final dLat = _toRad(lat2 - lat1);
  final dLon = _toRad(lon2 - lon1);
  final a = sin(dLat / 2) * sin(dLat / 2) +
      cos(_toRad(lat1)) * cos(_toRad(lat2)) * sin(dLon / 2) * sin(dLon / 2);
  final c = 2 * atan2(sqrt(a), sqrt(1 - a));
  return r * c;
}

double _toRad(double deg) => deg * pi / 180;

/// Result type for nearby stores feature
class NearbyStoresResult {
  final List<Store> stores;
  final bool permissionDenied;

  const NearbyStoresResult({
    required this.stores,
    this.permissionDenied = false,
  });

  static const permissionDeniedResult =
      NearbyStoresResult(stores: [], permissionDenied: true);
}

final nearbyStoresProvider =
    FutureProvider.autoDispose<NearbyStoresResult>((ref) async {
  // Request permission
  LocationPermission permission = await Geolocator.checkPermission();
  if (permission == LocationPermission.denied) {
    permission = await Geolocator.requestPermission();
  }
  if (permission == LocationPermission.denied ||
      permission == LocationPermission.deniedForever) {
    return NearbyStoresResult.permissionDeniedResult;
  }

  Position position;
  try {
    position = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.low,
        timeLimit: Duration(seconds: 8),
      ),
    );
  } catch (e) {
    debugPrint('NearbyStoresProvider: error getting position — $e');
    return NearbyStoresResult.permissionDeniedResult;
  }

  // Get all stores from home data
  final homeData = await ref.watch(homeDataProvider.future);
  final allStores = homeData.storesMap.values.toList();

  // Filter and calculate distances
  final List<Store> nearbyStores = [];
  for (final store in allStores) {
    if (store.lat == null || store.lng == null) continue;
    final dist = _haversine(
        position.latitude, position.longitude, store.lat!, store.lng!);
    if (dist <= _kMaxDistanceKm) {
      nearbyStores.add(store.copyWith(distanceKm: dist));
    }
  }

  // Sort by distance (closest first)
  nearbyStores.sort((a, b) => (a.distanceKm ?? 0).compareTo(b.distanceKm ?? 0));

  return NearbyStoresResult(stores: nearbyStores.take(_kMaxResults).toList());
});
