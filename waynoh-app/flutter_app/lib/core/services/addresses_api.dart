import 'package:dio/dio.dart';
import '../models/address_model.dart';
import '../exceptions/api_exception.dart';
import 'api_client.dart';

class AddressesApi {
  final ApiClient _client;

  AddressesApi(this._client);

  /// Get all saved addresses for the current user
  Future<List<SavedAddress>> getMyAddresses() async {
    try {
      final response = await _client.get('/addresses/my');

      if (response.data['success'] == true) {
        final List addressesData = response.data['addresses'] ?? [];
        return addressesData
            .map((json) => SavedAddress.fromJson(json))
            .toList();
      }

      return [];
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    } catch (e) {
      throw ApiException(message: 'Unknown error fetching addresses: $e');
    }
  }

  /// Create a new saved address
  Future<String?> createAddress(SavedAddress address) async {
    try {
      final response = await _client.post(
        '/addresses',
        data: address.toJson(),
      );

      if (response.data['success'] == true) {
        return response.data['address_id'];
      }

      return null;
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    } catch (e) {
      return null;
    }
  }

  /// Update an existing address
  Future<bool> updateAddress(
      String addressId, Map<String, dynamic> updates) async {
    try {
      final response = await _client.put(
        '/addresses/$addressId',
        data: updates,
      );

      return response.data['success'] == true;
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    } catch (e) {
      return false;
    }
  }

  /// Delete a saved address
  Future<bool> deleteAddress(String addressId) async {
    try {
      final response = await _client.delete('/addresses/$addressId');
      return response.data['success'] == true;
    } catch (e) {
      return false;
    }
  }

  /// Set an address as default
  Future<bool> setDefaultAddress(String addressId) async {
    try {
      final response = await _client.put('/addresses/$addressId/default');
      return response.data['success'] == true;
    } catch (e) {
      return false;
    }
  }
}
