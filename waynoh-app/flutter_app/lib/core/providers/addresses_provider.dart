// lib/core/providers/addresses_provider.dart
import 'dart:async';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../models/address_model.dart';
import 'api_providers.dart';

/// Provider for user's saved addresses
final savedAddressesProvider = FutureProvider<List<SavedAddress>>((ref) async {
  final api = ref.watch(addressesApiProvider);
  return await api.getMyAddresses();
});

/// Provider for default address
final defaultAddressProvider = Provider<SavedAddress?>((ref) {
  final addressesAsync = ref.watch(savedAddressesProvider);

  return addressesAsync.when(
    data: (addresses) {
      try {
        return addresses.firstWhere((addr) => addr.isDefault);
      } catch (e) {
        return null; // No default address
      }
    },
    loading: () => null,
    error: (_, __) => null,
  );
});

/// State notifier for address operations
class AddressNotifier extends AsyncNotifier<void> {
  @override
  FutureOr<void> build() {
    return null;
  }

  Future<bool> createAddress(SavedAddress address) async {
    state = const AsyncValue.loading();

    try {
      final api = ref.read(addressesApiProvider);
      final addressId = await api.createAddress(address);

      if (addressId != null) {
        state = const AsyncValue.data(null);
        // Refresh saved addresses
        ref.invalidate(savedAddressesProvider);
        return true;
      } else {
        state = AsyncValue.error(
          'Failed to create address',
          StackTrace.current,
        );
        return false;
      }
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
      return false;
    }
  }

  Future<bool> updateAddress(
      String addressId, Map<String, dynamic> updates) async {
    state = const AsyncValue.loading();

    try {
      final api = ref.read(addressesApiProvider);
      final success = await api.updateAddress(addressId, updates);

      if (success) {
        state = const AsyncValue.data(null);
        ref.invalidate(savedAddressesProvider);
        return true;
      } else {
        state = AsyncValue.error(
          'Failed to update address',
          StackTrace.current,
        );
        return false;
      }
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
      return false;
    }
  }

  Future<bool> deleteAddress(String addressId) async {
    state = const AsyncValue.loading();

    try {
      final api = ref.read(addressesApiProvider);
      final success = await api.deleteAddress(addressId);

      if (success) {
        state = const AsyncValue.data(null);
        ref.invalidate(savedAddressesProvider);
        return true;
      } else {
        state = AsyncValue.error(
          'Failed to delete address',
          StackTrace.current,
        );
        return false;
      }
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
      return false;
    }
  }

  Future<bool> setDefaultAddress(String addressId) async {
    state = const AsyncValue.loading();

    try {
      final api = ref.read(addressesApiProvider);
      final success = await api.setDefaultAddress(addressId);

      if (success) {
        state = const AsyncValue.data(null);
        ref.invalidate(savedAddressesProvider);
        return true;
      } else {
        state = AsyncValue.error(
          'Failed to set default address',
          StackTrace.current,
        );
        return false;
      }
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
      return false;
    }
  }
}

/// Provider for address operations
final addressNotifierProvider =
    AsyncNotifierProvider<AddressNotifier, void>(() {
  return AddressNotifier();
});
