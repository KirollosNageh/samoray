import 'package:flutter/foundation.dart';

import '../core/api/api_client.dart';
import '../core/api/api_endpoints.dart';

class WarriorCategoriesService {
  WarriorCategoriesService._();

  static final WarriorCategoriesService instance = WarriorCategoriesService._();

  /// Fetch categories from:
  /// - GET /api/categories
  ///
  /// Backend returns:
  /// { success:true, data:[ {id,name,name_ar,subcategories:[]}, ... ] }
  ///
  /// We treat warriorCategoryId as the selected category/subcategory id.
  Future<List<Map<String, dynamic>>> getWarriorCategories() async {
    final res = await ApiClient.instance.get(ApiEndpoints.categories, requireAuth: false);
    if (res['success'] != true) {
      throw Exception(res['message']?.toString() ?? 'فشل تحميل التصنيفات');
    }

    final data = res['data'];
    if (data is! List) return const [];

    final categories =
        data.map((e) => (e as Map).cast<String, dynamic>()).toList();

    // Prefer the "محارب" category if present
    Map<String, dynamic>? warrior;
    for (final c in categories) {
      final name = (c['name'] ?? '').toString();
      final nameAr = (c['name_ar'] ?? c['nameAr'] ?? '').toString();
      if (name == 'محارب' || nameAr == 'محارب') {
        warrior = c;
        break;
      }
    }

    if (warrior != null) {
      final subs = warrior['subcategories'];
      if (subs is List && subs.isNotEmpty) {
        return subs.map((e) => (e as Map).cast<String, dynamic>()).toList();
      }
      // If no subcategories, allow selecting the warrior category itself
      return [warrior];
    }

    // Fallback: let user pick any category
    if (kDebugMode) {
      print('⚠️ Warrior category not found; returning all categories');
    }
    return categories;
  }
}

