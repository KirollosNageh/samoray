import 'package:flutter/foundation.dart';

import '../core/api/api_client.dart';
import '../core/api/api_endpoints.dart';

class StudentServicesService {
  StudentServicesService._();

  static final StudentServicesService instance = StudentServicesService._();

  String _catalogUrl(String serviceType) {
    switch (serviceType) {
      case 'tournaments':
        return ApiEndpoints.tournaments;
      case 'academies':
        return ApiEndpoints.academies;
      case 'camps':
        return ApiEndpoints.camps;
      case 'consultations':
        return ApiEndpoints.consultations;
      case 'remote-courses':
        return ApiEndpoints.remoteCourses;
      default:
        return '${ApiEndpoints.baseUrl}/$serviceType';
    }
  }

  String _detailsUrl(String serviceType, String id) {
    switch (serviceType) {
      case 'tournaments':
        return ApiEndpoints.tournament(id);
      case 'academies':
        return ApiEndpoints.academy(id);
      case 'camps':
        return ApiEndpoints.camp(id);
      case 'consultations':
        return ApiEndpoints.consultation(id);
      case 'remote-courses':
        return ApiEndpoints.remoteCourse(id);
      default:
        return '${ApiEndpoints.baseUrl}/$serviceType/$id';
    }
  }

  Future<Map<String, dynamic>> getCatalog({
    required String serviceType,
    int page = 1,
    int limit = 10,
    String? search,
    String? subtype,
  }) async {
    final uri = Uri.parse(_catalogUrl(serviceType)).replace(
      queryParameters: <String, String>{
        'page': '$page',
        'limit': '$limit',
        if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
        if (subtype != null && subtype.trim().isNotEmpty) 'subtype': subtype.trim(),
      },
    );

    if (kDebugMode) {
      print('📚 Catalog request: ${uri.toString()}');
    }

    // Catalog endpoints are public in the doc
    return ApiClient.instance.get(uri.toString(), requireAuth: false);
  }

  Future<Map<String, dynamic>> getDetails({
    required String serviceType,
    required String id,
  }) async {
    final url = _detailsUrl(serviceType, id);
    // Details require auth in the doc
    return ApiClient.instance.get(url, requireAuth: true);
  }

  Future<Map<String, dynamic>> createBooking({
    required String serviceType,
    required String id,
    int quantity = 1,
    String? paymentMethod, // card|wallet|bank
    String? notes,
    String? idempotencyKey,
  }) async {
    return ApiClient.instance.post(
      ApiEndpoints.createServiceBooking(serviceType, id),
      requireAuth: true,
      body: {
        'quantity': quantity,
        if (paymentMethod != null && paymentMethod.isNotEmpty)
          'paymentMethod': paymentMethod,
        if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
        if (idempotencyKey != null && idempotencyKey.isNotEmpty)
          'idempotencyKey': idempotencyKey,
      },
      headers: idempotencyKey != null && idempotencyKey.isNotEmpty
          ? {'Idempotency-Key': idempotencyKey}
          : null,
    );
  }

  Future<Map<String, dynamic>> verifyBookingPayment({
    required String serviceType,
    required String bookingId,
  }) async {
    return ApiClient.instance.get(
      ApiEndpoints.verifyServiceBookingPayment(serviceType, bookingId),
      requireAuth: true,
    );
  }

  /// GET `/api/academies/branches` — عناوين وفروع الأكاديميات.
  Future<Map<String, dynamic>> getAcademyBranches({
    int page = 1,
    int limit = 50,
    String? search,
  }) async {
    final uri = Uri.parse(ApiEndpoints.academyBranches).replace(
      queryParameters: <String, String>{
        'page': '$page',
        'limit': '$limit',
        if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
      },
    );
    return ApiClient.instance.get(uri.toString(), requireAuth: false);
  }

  Future<Map<String, dynamic>> myBookings({
    required String serviceType,
    int page = 1,
    int limit = 10,
    String? status,
    String? paymentStatus,
  }) async {
    final uri = Uri.parse(ApiEndpoints.myServiceBookings(serviceType)).replace(
      queryParameters: <String, String>{
        'page': '$page',
        'limit': '$limit',
        if (status != null && status.isNotEmpty) 'status': status,
        if (paymentStatus != null && paymentStatus.isNotEmpty)
          'paymentStatus': paymentStatus,
      },
    );
    return ApiClient.instance.get(uri.toString(), requireAuth: true);
  }
}

