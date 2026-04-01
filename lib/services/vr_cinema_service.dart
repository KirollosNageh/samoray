import '../core/api/api_client.dart';
import 'student_services_service.dart';

/// VR Cinema API (vr_cinema_student_endpoints.md).
/// List/details reuse the same paths as generic services (`/api/vr-cinema`).
class VrCinemaService {
  VrCinemaService._();

  static final VrCinemaService instance = VrCinemaService._();

  static const String serviceType = 'vr-cinema';

  Future<Map<String, dynamic>> list({
    int page = 1,
    int limit = 20,
    String? search,
  }) async {
    return StudentServicesService.instance.getCatalog(
      serviceType: serviceType,
      page: page,
      limit: limit,
      search: search,
    );
  }

  Future<Map<String, dynamic>> getDetails(String id) async {
    return StudentServicesService.instance.getDetails(
      serviceType: serviceType,
      id: id,
    );
  }

  /// Same contract as [StudentServicesService.createBooking] — many backends
  /// reject an empty body; VR list/details still use `/api/vr-cinema/...`.
  Future<Map<String, dynamic>> createBooking(
    String experienceId, {
    String? idempotencyKey,
    int quantity = 1,
    String paymentMethod = 'card',
    String? notes,
  }) async {
    final res = await StudentServicesService.instance.createBooking(
      serviceType: serviceType,
      id: experienceId,
      quantity: quantity,
      paymentMethod: paymentMethod,
      notes: notes,
      idempotencyKey: idempotencyKey,
    );
    if (res['success'] != true) {
      throw ApiException(res['message']?.toString() ?? 'فشل إنشاء الحجز');
    }
    final data = res['data'];
    if (data is Map<String, dynamic>) return data;
    return {};
  }
}
