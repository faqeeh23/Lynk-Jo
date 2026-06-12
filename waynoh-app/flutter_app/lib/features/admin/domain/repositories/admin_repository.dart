// lib/features/admin/domain/repositories/admin_repository.dart
// Abstract contract for all admin-specific operations.
// Screens and providers depend ONLY on this interface.

import 'dart:typed_data';
import 'package:fpdart/fpdart.dart';
import '../../../../core/error/failures.dart';
import '../../models/store_stats.dart';
import '../../../../core/models/admin_store_model.dart';

abstract interface class AdminRepository {
  // ── Stats / KPI ───────────────────────────────────────────────────────
  Future<Either<Failure, List<StoreStats>>> getStoreStats();
  Future<Either<Failure, Map<String, dynamic>>> getKpi();
  Future<Either<Failure, Map<String, dynamic>>> getRevenueStats({int days = 14});
  Future<Either<Failure, List<dynamic>>> getTopProducts({int limit = 5});
  Future<Either<Failure, List<dynamic>>> getOrderStatusDistribution();

  // ── Stores management ─────────────────────────────────────────────────
  Future<Either<Failure, List<Map<String, dynamic>>>> getAdminStores();
  Future<Either<Failure, Map<String, dynamic>>> createAdminStore({
    required String name,
    required String email,
    required String password,
    required String package,
  });
  Future<Either<Failure, Map<String, dynamic>>> updatePackage({
    required String storeId,
    required String package,
  });

  // ── Featured stores ───────────────────────────────────────────────────
  Future<Either<Failure, List<AdminStore>>> getFeaturedStores();
  Future<Either<Failure, List<AdminStore>>> getAllAdminStores();
  Future<Either<Failure, void>> featureStore(String storeId, int days);
  Future<Either<Failure, void>> unfeatureStore(String storeId);

  // ── Notifications ─────────────────────────────────────────────────────
  Future<Either<Failure, List<Map<String, dynamic>>>> getNotificationHistory();
  Future<Either<Failure, Map<String, dynamic>>> sendNotification(
      Map<String, dynamic> payload);

  // ── Subscriptions ─────────────────────────────────────────────────────
  Future<Either<Failure, List<dynamic>>> getSubscriptions();
  Future<Either<Failure, Map<String, dynamic>>> updateSubscription(
      String storeId, Map<String, dynamic> data);

  // ── Store creation with media ─────────────────────────────────────────
  Future<Either<Failure, Map<String, dynamic>>> createStoreWithMedia({
    required Map<String, dynamic> fields,
    Uint8List? logoBytes,
    String? logoName,
    Uint8List? bannerBytes,
    String? bannerName,
  });

  // ── Search (used by notification action picker) ───────────────────────
  Future<Either<Failure, List<Map<String, dynamic>>>> searchProducts(
      String query);
  Future<Either<Failure, List<Map<String, dynamic>>>> searchStores(
      String query);

  // ── Coupon / Compensation ─────────────────────────────────────────────
  Future<Either<Failure, List<Map<String, dynamic>>>> getCouponCompensations();
  Future<Either<Failure, void>> updateCouponCompensation(
      String id, Map<String, dynamic> data);

  // ── Store subscriptions (admin view) ──────────────────────────────────
  Future<Either<Failure, List<Map<String, dynamic>>>> getSubscriptionStores();
  Future<Either<Failure, void>> updateStoreSubscription(
      String storeId, Map<String, dynamic> data);

  // ── Audit log ─────────────────────────────────────────────────────────
  Future<Either<Failure, List<Map<String, dynamic>>>> getAuditLog(
      {int limit = 200});

  // ── Store approvals ───────────────────────────────────────────────────
  Future<Either<Failure, List<Map<String, dynamic>>>> getPendingStores();
  Future<Either<Failure, void>> approveStore(String storeId);
  Future<Either<Failure, void>> rejectStore(String storeId);

  // ── Dashboard stats (KPI page) ────────────────────────────────────────
  Future<Either<Failure, Map<String, dynamic>>> getStoreKpi(String storeId);

  // ── CSV/Excel export ──────────────────────────────────────────────────
  Future<Either<Failure, String>> exportData(String type);
}
