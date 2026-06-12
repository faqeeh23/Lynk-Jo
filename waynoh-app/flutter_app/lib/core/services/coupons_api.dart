import 'package:flutter/foundation.dart';
import '../models/coupon_model.dart';
import 'api_client.dart';

class CouponsApi {
  final ApiClient _client;

  CouponsApi(this._client);

  /// Create a coupon (merchant)
  Future<Map<String, dynamic>> createCoupon({
    required String code,
    required String type,
    required double value,
    double minOrder = 0,
    int maxUses = 0,
    String? expiresAt,
    String? startsAt, // F12
    String? endsAt, // F12
  }) async {
    try {
      final response = await _client.post('/coupons', data: {
        'code': code,
        'type': type,
        'value': value,
        'min_order': minOrder,
        'max_uses': maxUses,
        if (expiresAt != null) 'expires_at': expiresAt,
        if (startsAt != null) 'starts_at': startsAt,
        if (endsAt != null) 'ends_at': endsAt,
      });
      return response.data as Map<String, dynamic>;
    } catch (e) {
      debugPrint('CREATE COUPON ERROR: $e');
      return {'success': false, 'detail': 'فشل في إنشاء الكوبون'};
    }
  }

  /// Get coupons for a store
  Future<List<Coupon>> getStoreCoupons(String storeId) async {
    try {
      final response = await _client.get('/coupons/store/$storeId');
      final data = response.data as Map<String, dynamic>;
      final list = (data['coupons'] as List?) ?? [];
      return list
          .map((c) => Coupon.fromJson(c as Map<String, dynamic>))
          .toList();
    } catch (e) {
      debugPrint('GET STORE COUPONS ERROR: $e');
      return [];
    }
  }

  /// Validate a coupon code
  Future<CouponValidationResult> validateCoupon({
    required String code,
    required String storeId,
    required double orderTotal,
  }) async {
    try {
      final response = await _client.post('/coupons/validate', data: {
        'code': code,
        'store_id': storeId,
        'order_total': orderTotal,
      });
      return CouponValidationResult.fromJson(
          response.data as Map<String, dynamic>);
    } catch (e) {
      debugPrint('VALIDATE COUPON ERROR: $e');
      return CouponValidationResult(
        valid: false,
        message: 'فشل في التحقق من الكوبون',
      );
    }
  }

  /// Mark a coupon as used
  Future<bool> useCoupon(String couponId) async {
    try {
      final response = await _client.post('/coupons/$couponId/use');
      return (response.data as Map<String, dynamic>)['success'] == true;
    } catch (e) {
      debugPrint('USE COUPON ERROR: $e');
      return false;
    }
  }

  /// Delete a coupon
  Future<bool> deleteCoupon(String couponId) async {
    try {
      final response = await _client.delete('/coupons/$couponId');
      return (response.data as Map<String, dynamic>)['success'] == true;
    } catch (e) {
      debugPrint('DELETE COUPON ERROR: $e');
      return false;
    }
  }

  /// Toggle coupon active status
  Future<bool> toggleCoupon(String couponId) async {
    try {
      final response = await _client.patch('/coupons/$couponId/toggle');
      return (response.data as Map<String, dynamic>)['success'] == true;
    } catch (e) {
      debugPrint('TOGGLE COUPON ERROR: $e');
      return false;
    }
  }
}
