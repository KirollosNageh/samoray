import '../core/api/api_client.dart';
import '../core/api/api_endpoints.dart';

/// Store API (store_student_endpoints.md): categories, products, purchase, my purchases.
class StoreService {
  StoreService._();

  static final StoreService instance = StoreService._();

  Future<List<Map<String, dynamic>>> getCategories() async {
    final res = await ApiClient.instance.get(
      ApiEndpoints.productCategories,
      requireAuth: false,
      logTag: 'StoreService.categories',
    );
    if (res['success'] != true) {
      throw ApiException(res['message']?.toString() ?? 'فشل تحميل الفئات');
    }
    final raw = res['data'];
    if (raw is! List) return [];
    return raw.map((e) => (e as Map).cast<String, dynamic>()).toList();
  }

  Future<Map<String, dynamic>> getProducts({
    int page = 1,
    int limit = 10,
    String? search,
    String? categoryId,
  }) async {
    final url = ApiEndpoints.products(
      page: page,
      limit: limit,
      search: search,
      categoryId: categoryId,
    );
    final res = await ApiClient.instance.get(
      url,
      requireAuth: false,
      logTag: 'StoreService.products',
    );
    if (res['success'] != true) {
      throw ApiException(res['message']?.toString() ?? 'فشل تحميل المنتجات');
    }
    final data = res['data'];
    if (data is Map<String, dynamic>) return data;
    return {};
  }

  Future<Map<String, dynamic>> getProduct(String id) async {
    final res = await ApiClient.instance.get(
      ApiEndpoints.product(id),
      requireAuth: false,
      logTag: 'StoreService.product',
    );
    if (res['success'] != true) {
      throw ApiException(res['message']?.toString() ?? 'المنتج غير موجود');
    }
    final data = res['data'];
    if (data is Map<String, dynamic>) return data;
    return {};
  }

  Future<Map<String, dynamic>> purchaseProduct({
    required String productId,
    int quantity = 1,
    String paymentMethod = 'card',
    String? idempotencyKey,
  }) async {
    final res = await ApiClient.instance.post(
      ApiEndpoints.productPurchase(productId),
      body: {
        'quantity': quantity,
        'paymentMethod': paymentMethod,
      },
      requireAuth: true,
      headers: idempotencyKey != null && idempotencyKey.isNotEmpty
          ? {'Idempotency-Key': idempotencyKey}
          : null,
      logTag: 'StoreService.purchase',
    );
    if (res['success'] != true) {
      throw ApiException(res['message']?.toString() ?? 'فشل إنشاء عملية الدفع');
    }
    final data = res['data'];
    if (data is Map<String, dynamic>) return data;
    return {};
  }

  Future<Map<String, dynamic>> getMyPurchases({
    int page = 1,
    int limit = 10,
  }) async {
    final url = ApiEndpoints.myProductPurchases(page: page, limit: limit);
    final res = await ApiClient.instance.get(
      url,
      requireAuth: true,
      logTag: 'StoreService.myPurchases',
    );
    if (res['success'] != true) {
      throw ApiException(res['message']?.toString() ?? 'فشل تحميل المشتريات');
    }
    final data = res['data'];
    if (data is Map<String, dynamic>) return data;
    return {};
  }
}
