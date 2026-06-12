// lib/features/admin/services/categories_api.dart
// API service for admin categories management

import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../../../core/models/category_model.dart';
import '../../../core/services/api_client.dart';

class CategoriesApi {
  final ApiClient _api;

  CategoriesApi(this._api);

  /// Get all categories (including inactive for admin)
  Future<List<Category>> getAllCategories({bool includeInactive = true}) async {
    try {
      final response = await _api.get(
        '/admin/categories',
        queryParameters: {'include_inactive': includeInactive},
      );

      final categories = (response.data['categories'] ?? response.data) as List;
      return categories.map((c) => Category.fromJson(c)).toList();
    } catch (e) {
      throw Exception('فشل في جلب الفئات: $e');
    }
  }

  /// Create a new category
  Future<Category> createCategory(CategoryInput input) async {
    try {
      final response = await _api.post(
        '/admin/categories',
        data: input.toJson(),
      );

      return Category.fromJson(response.data);
    } catch (e) {
      throw Exception('فشل في إنشاء الفئة: $e');
    }
  }

  /// Update a category
  Future<Category> updateCategory(String id, CategoryInput input) async {
    try {
      final response = await _api.put(
        '/admin/categories/$id',
        data: input.toJson(),
      );

      return Category.fromJson(response.data);
    } catch (e) {
      throw Exception('فشل في تحديث الفئة: $e');
    }
  }

  /// Delete a category
  Future<void> deleteCategory(String id) async {
    try {
      await _api.delete('/admin/categories/$id');
    } catch (e) {
      throw Exception('فشل في حذف الفئة: $e');
    }
  }

  /// Upload category icon (web-compatible: uses bytes instead of File)
  Future<String> uploadIcon(
      String categoryId, Uint8List iconBytes, String fileName) async {
    try {
      final formData = FormData.fromMap({
        'file': MultipartFile.fromBytes(
          iconBytes,
          filename: fileName,
        ),
      });

      final response = await _api.dio.post(
        '/admin/categories/$categoryId/icon',
        data: formData,
      );

      return response.data['icon_url'] as String;
    } catch (e) {
      throw Exception('فشل في رفع الأيقونة: $e');
    }
  }

  /// Recount products for a category
  Future<int> recountProducts(String categoryId) async {
    try {
      final response = await _api.post('/admin/categories/$categoryId/recount');
      return response.data['product_count'] as int;
    } catch (e) {
      throw Exception('فشل في إعادة حساب المنتجات: $e');
    }
  }
}

/// Provider for CategoriesApi
final categoriesApiProvider = Provider<CategoriesApi>((ref) {
  final api = ref.read(apiClientProvider);
  return CategoriesApi(api);
});
