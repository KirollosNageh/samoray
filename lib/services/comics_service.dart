import '../core/api/api_client.dart';
import '../core/api/api_endpoints.dart';

/// Comics API (store_comics_student_endpoints.md).
class ComicsService {
  ComicsService._();

  static final ComicsService instance = ComicsService._();

  Future<Map<String, dynamic>> getComics({
    int page = 1,
    int limit = 10,
    String? search,
    String? seriesTitle,
    String? format,
  }) async {
    final url = ApiEndpoints.comics(
      page: page,
      limit: limit,
      search: search,
      seriesTitle: seriesTitle,
      format: format,
    );
    final res = await ApiClient.instance.get(
      url,
      requireAuth: false,
      logTag: 'ComicsService.list',
    );
    if (res['success'] != true) {
      throw ApiException(res['message']?.toString() ?? 'فشل تحميل القصص المصورة');
    }
    final data = res['data'];
    if (data is Map<String, dynamic>) return data;
    return {};
  }

  Future<Map<String, dynamic>> getComic(String id) async {
    final res = await ApiClient.instance.get(
      ApiEndpoints.comic(id),
      requireAuth: false,
      logTag: 'ComicsService.detail',
    );
    if (res['success'] != true) {
      throw ApiException(res['message']?.toString() ?? 'العدد غير موجود');
    }
    final data = res['data'];
    if (data is Map<String, dynamic>) return data;
    return {};
  }

  /// معاينة فقط (بديل عند غياب `previewPages` في تفاصيل العدد).
  Future<Map<String, dynamic>> getComicPreview(String id) async {
    final res = await ApiClient.instance.get(
      ApiEndpoints.comicPreview(id),
      requireAuth: false,
      logTag: 'ComicsService.preview',
    );
    if (res['success'] != true) {
      throw ApiException(res['message']?.toString() ?? 'لا توجد معاينة');
    }
    final data = res['data'];
    if (data is Map<String, dynamic>) return data;
    return {};
  }

  Future<Map<String, dynamic>> purchaseComic({
    required String comicId,
    int quantity = 1,
    String paymentMethod = 'card',
    String? idempotencyKey,
  }) async {
    final res = await ApiClient.instance.post(
      ApiEndpoints.comicPurchase(comicId),
      body: {
        'quantity': quantity,
        'paymentMethod': paymentMethod,
      },
      requireAuth: true,
      headers: idempotencyKey != null && idempotencyKey.isNotEmpty
          ? {'Idempotency-Key': idempotencyKey}
          : null,
      logTag: 'ComicsService.purchase',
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
    final url = ApiEndpoints.myComicPurchases(page: page, limit: limit);
    final res = await ApiClient.instance.get(
      url,
      requireAuth: true,
      logTag: 'ComicsService.myPurchases',
    );
    if (res['success'] != true) {
      throw ApiException(res['message']?.toString() ?? 'فشل تحميل المشتريات');
    }
    final data = res['data'];
    if (data is Map<String, dynamic>) return data;
    return {};
  }

  Future<Map<String, dynamic>> readComic(String id) async {
    final res = await ApiClient.instance.get(
      ApiEndpoints.comicRead(id),
      requireAuth: true,
      logTag: 'ComicsService.read',
    );
    if (res['success'] != true) {
      throw ApiException(res['message']?.toString() ?? 'غير مصرح بعرض المحتوى');
    }
    final data = res['data'];
    if (data is Map<String, dynamic>) return data;
    return {};
  }
}
