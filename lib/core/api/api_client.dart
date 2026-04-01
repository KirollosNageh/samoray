import 'dart:convert';
import 'dart:developer' as developer;
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart';
import '../api/api_endpoints.dart';
import '../../services/token_storage_service.dart';
import '../services/device_headers_service.dart';

/// API Client for making HTTP requests
class ApiClient {
  ApiClient._();

  static final ApiClient instance = ApiClient._();

  bool _isRefreshingToken = false;

  Future<bool> _tryRefreshToken() async {
    if (_isRefreshingToken) return false;
    _isRefreshingToken = true;
    try {
      final refreshToken = await TokenStorageService.instance.getRefreshToken();
      if (refreshToken == null || refreshToken.isEmpty) return false;

      final headers = await _getHeaders(requireAuth: false);
      final response = await http
          .post(
            Uri.parse(ApiEndpoints.refreshToken),
            headers: headers,
            body: jsonEncode({'refreshToken': refreshToken}),
          )
          .timeout(const Duration(seconds: 45));

      if (response.statusCode < 200 || response.statusCode >= 300) {
        return false;
      }

      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) return false;
      if (decoded['success'] != true) return false;

      final data = decoded['data'];
      if (data is! Map<String, dynamic>) return false;

      final accessToken = data['accessToken']?.toString() ?? '';
      final newRefreshToken = data['refreshToken']?.toString() ?? refreshToken;
      if (accessToken.isEmpty) return false;

      await TokenStorageService.instance.saveTokens(
        accessToken: accessToken,
        refreshToken: newRefreshToken,
      );
      return true;
    } catch (_) {
      return false;
    } finally {
      _isRefreshingToken = false;
    }
  }

  /// Log API request (optionally via dart:developer for filterable logs)
  void _logRequest(String method, String url, Map<String, String>? headers,
      Map<String, dynamic>? body,
      {String? logTag}) {
    if (!kDebugMode && logTag == null) return;
    final sb = StringBuffer();
    sb.writeln('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
    sb.writeln('📤 API REQUEST');
    sb.writeln('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
    sb.writeln('Method: $method');
    sb.writeln('URL: $url');
    if (headers != null && headers.isNotEmpty) {
      sb.writeln('Headers:');
      headers.forEach((key, value) {
        if (key.toLowerCase() == 'authorization') {
          sb.writeln(
              '  $key: Bearer ${value.length > 20 ? "${value.substring(0, 20)}..." : value}');
        } else {
          sb.writeln('  $key: $value');
        }
      });
      if (!headers.containsKey('Authorization')) {
        sb.writeln('  ⚠️ WARNING: Authorization header is MISSING!');
      }
    } else {
      sb.writeln('⚠️ WARNING: No headers provided!');
    }
    if (body != null && body.isNotEmpty) {
      sb.writeln('Body:');
      try {
        sb.writeln(const JsonEncoder.withIndent('  ').convert(body));
      } catch (e) {
        sb.writeln('  $body');
      }
    }
    sb.writeln('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
    final msg = sb.toString();
    if (logTag != null) {
      developer.log(msg, name: logTag);
    } else if (kDebugMode) {
      print(msg);
    }
  }

  /// Log API response (optionally via dart:developer for filterable logs)
  void _logResponse(String method, String url, int statusCode,
      Map<String, dynamic>? response, String? error,
      {String? logTag}) {
    if (!kDebugMode && logTag == null) return;
    final sb = StringBuffer();
    sb.writeln('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
    sb.writeln('📥 API RESPONSE');
    sb.writeln('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
    sb.writeln('Method: $method');
    sb.writeln('URL: $url');
    sb.writeln('Status Code: $statusCode');
    if (error != null) {
      sb.writeln('❌ Error: $error');
    } else if (response != null) {
      sb.writeln('Response:');
      try {
        sb.writeln(const JsonEncoder.withIndent('  ').convert(response));
      } catch (e) {
        sb.writeln('  $response');
      }
    }
    sb.writeln('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
    final msg = sb.toString();
    if (logTag != null) {
      developer.log(msg, name: logTag);
    } else if (kDebugMode) {
      print(msg);
    }
  }

  /// Base headers for all requests
  Future<Map<String, String>> _getHeaders({
    Map<String, String>? additionalHeaders,
    bool requireAuth = true,
  }) async {
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };

    // Standard mobile headers (per Student API doc)
    try {
      headers['X-Device-Id'] = await DeviceHeadersService.instance.getDeviceId();
      headers['X-App-Version'] =
          await DeviceHeadersService.instance.getAppVersion();
      headers['X-Platform'] =
          DeviceHeadersService.instance.getPlatformHeaderValue();
    } catch (_) {
      // Keep headers minimal if anything fails.
    }

    // Add authentication token from cache if required (like Dio interceptor)
    if (requireAuth) {
      // Always read token from cache (like Dio onRequest interceptor)
      final token = await TokenStorageService.instance.getAccessToken();

      if (kDebugMode) {
        print('🔑 Token Check (from cache):');
        print('  requireAuth: $requireAuth');
        print('  token exists: ${token != null}');
        print('  token length: ${token?.length ?? 0}');
      }

      if (token != null && token.isNotEmpty) {
        headers['Authorization'] = 'Bearer $token';
        if (kDebugMode) {
          print('  ✅ Authorization header added from cache');
          print(
              '  token preview: ${token.length > 20 ? "${token.substring(0, 20)}..." : token}');
        }
      } else {
        if (kDebugMode) {
          print('  ⚠️ WARNING: No token found in cache');
          print(
              '  💡 Make sure you are logged in and token is cached correctly');
        }
      }
    } else {
      if (kDebugMode) {
        print('🔓 Auth not required for this request');
      }
    }

    // Add any additional headers
    if (additionalHeaders != null) {
      headers.addAll(additionalHeaders);
      // If additional headers contain Authorization, it will override the one we set
      if (additionalHeaders.containsKey('Authorization')) {
        if (kDebugMode) {
          print('  ℹ️ Authorization header provided in additionalHeaders');
        }
      }
    }

    if (kDebugMode) {
      print('📋 Final headers: ${headers.keys.toList()}');
    }

    return headers;
  }

  /// GET request
  Future<Map<String, dynamic>> get(
    String url, {
    Map<String, String>? headers,
    bool requireAuth = true,
    String? logTag,
    bool isRetryAfterTokenRefresh = false,
  }) async {
    try {
      final finalHeaders = await _getHeaders(
        additionalHeaders: headers,
        requireAuth: requireAuth,
      );

      if (logTag != null) {
        _logRequest('GET', url, finalHeaders, null, logTag: logTag);
      }

      final response = await http
          .get(
            Uri.parse(url),
            headers: finalHeaders,
          )
          .timeout(const Duration(seconds: 45));

      final responseData = _handleResponse(response);
      if (logTag != null) {
        _logResponse('GET', url, response.statusCode, responseData, null,
            logTag: logTag);
      }
      return responseData;
    } on ApiException catch (e) {
      if (requireAuth &&
          e.statusCode == 401 &&
          e.clearSessionIfRefreshFails) {
        if (isRetryAfterTokenRefresh) {
          await TokenStorageService.instance.clearTokens();
        } else {
          final refreshed = await _tryRefreshToken();
          if (refreshed) {
            return get(
              url,
              headers: headers,
              requireAuth: requireAuth,
              logTag: logTag,
              isRetryAfterTokenRefresh: true,
            );
          }
          await TokenStorageService.instance.clearTokens();
        }
      }
      rethrow;
    } catch (e) {
      if (logTag != null) {
        _logResponse('GET', url, 0, null, e.toString(), logTag: logTag);
      }
      throw ApiException('Network error: ${e.toString()}');
    }
  }

  /// POST request
  Future<Map<String, dynamic>> post(
    String url, {
    Map<String, String>? headers,
    Map<String, dynamic>? body,
    bool requireAuth = true,
    String? logTag,
    bool isRetryAfterTokenRefresh = false,
  }) async {
    try {
      final finalHeaders = await _getHeaders(
        additionalHeaders: headers,
        requireAuth: requireAuth,
      );

      _logRequest('POST', url, finalHeaders, body, logTag: logTag);

      final response = await http
          .post(
            Uri.parse(url),
            headers: finalHeaders,
            body: body != null ? jsonEncode(body) : null,
          )
          .timeout(const Duration(seconds: 45));

      final responseData = _handleResponse(response);
      _logResponse('POST', url, response.statusCode, responseData, null,
          logTag: logTag);
      return responseData;
    } on ApiException catch (e) {
      if (requireAuth &&
          e.statusCode == 401 &&
          e.clearSessionIfRefreshFails) {
        if (isRetryAfterTokenRefresh) {
          await TokenStorageService.instance.clearTokens();
        } else {
          final refreshed = await _tryRefreshToken();
          if (refreshed) {
            return post(
              url,
              headers: headers,
              body: body,
              requireAuth: requireAuth,
              logTag: logTag,
              isRetryAfterTokenRefresh: true,
            );
          }
          await TokenStorageService.instance.clearTokens();
        }
      }
      rethrow;
    } catch (e) {
      _logResponse('POST', url, 0, null, e.toString(), logTag: logTag);
      throw ApiException('Network error: ${e.toString()}');
    }
  }

  /// PUT request
  Future<Map<String, dynamic>> put(
    String url, {
    Map<String, String>? headers,
    Map<String, dynamic>? body,
    bool requireAuth = true,
    String? logTag,
    bool isRetryAfterTokenRefresh = false,
  }) async {
    try {
      final finalHeaders = await _getHeaders(
        additionalHeaders: headers,
        requireAuth: requireAuth,
      );

      _logRequest('PUT', url, finalHeaders, body, logTag: logTag);

      final response = await http
          .put(
            Uri.parse(url),
            headers: finalHeaders,
            body: body != null ? jsonEncode(body) : null,
          )
          .timeout(const Duration(seconds: 45));

      final responseData = _handleResponse(response);
      _logResponse('PUT', url, response.statusCode, responseData, null,
          logTag: logTag);
      return responseData;
    } on ApiException catch (e) {
      if (requireAuth &&
          e.statusCode == 401 &&
          e.clearSessionIfRefreshFails) {
        if (isRetryAfterTokenRefresh) {
          await TokenStorageService.instance.clearTokens();
        } else {
          final refreshed = await _tryRefreshToken();
          if (refreshed) {
            return put(
              url,
              headers: headers,
              body: body,
              requireAuth: requireAuth,
              logTag: logTag,
              isRetryAfterTokenRefresh: true,
            );
          }
          await TokenStorageService.instance.clearTokens();
        }
      }
      rethrow;
    } catch (e) {
      _logResponse('PUT', url, 0, null, e.toString(), logTag: logTag);
      throw ApiException('Network error: ${e.toString()}');
    }
  }

  /// PATCH request
  Future<Map<String, dynamic>> patch(
    String url, {
    Map<String, String>? headers,
    Map<String, dynamic>? body,
    bool requireAuth = true,
    String? logTag,
    bool isRetryAfterTokenRefresh = false,
  }) async {
    try {
      final finalHeaders = await _getHeaders(
        additionalHeaders: headers,
        requireAuth: requireAuth,
      );

      _logRequest('PATCH', url, finalHeaders, body, logTag: logTag);

      final response = await http
          .patch(
            Uri.parse(url),
            headers: finalHeaders,
            body: body != null ? jsonEncode(body) : null,
          )
          .timeout(const Duration(seconds: 45));

      final responseData = _handleResponse(response);
      _logResponse('PATCH', url, response.statusCode, responseData, null,
          logTag: logTag);
      return responseData;
    } on ApiException catch (e) {
      if (requireAuth &&
          e.statusCode == 401 &&
          e.clearSessionIfRefreshFails) {
        if (isRetryAfterTokenRefresh) {
          await TokenStorageService.instance.clearTokens();
        } else {
          final refreshed = await _tryRefreshToken();
          if (refreshed) {
            return patch(
              url,
              headers: headers,
              body: body,
              requireAuth: requireAuth,
              logTag: logTag,
              isRetryAfterTokenRefresh: true,
            );
          }
          await TokenStorageService.instance.clearTokens();
        }
      }
      rethrow;
    } catch (e) {
      _logResponse('PATCH', url, 0, null, e.toString(), logTag: logTag);
      throw ApiException('Network error: ${e.toString()}');
    }
  }

  /// DELETE request
  Future<Map<String, dynamic>> delete(
    String url, {
    Map<String, String>? headers,
    bool requireAuth = true,
    String? logTag,
    bool isRetryAfterTokenRefresh = false,
  }) async {
    try {
      final finalHeaders = await _getHeaders(
        additionalHeaders: headers,
        requireAuth: requireAuth,
      );

      _logRequest('DELETE', url, finalHeaders, null, logTag: logTag);

      final response = await http
          .delete(
            Uri.parse(url),
            headers: finalHeaders,
          )
          .timeout(const Duration(seconds: 45));

      final responseData = _handleResponse(response);
      _logResponse('DELETE', url, response.statusCode, responseData, null,
          logTag: logTag);
      return responseData;
    } on ApiException catch (e) {
      if (requireAuth &&
          e.statusCode == 401 &&
          e.clearSessionIfRefreshFails) {
        if (isRetryAfterTokenRefresh) {
          await TokenStorageService.instance.clearTokens();
        } else {
          final refreshed = await _tryRefreshToken();
          if (refreshed) {
            return delete(
              url,
              headers: headers,
              requireAuth: requireAuth,
              logTag: logTag,
              isRetryAfterTokenRefresh: true,
            );
          }
          await TokenStorageService.instance.clearTokens();
        }
      }
      rethrow;
    } catch (e) {
      _logResponse('DELETE', url, 0, null, e.toString(), logTag: logTag);
      throw ApiException('Network error: ${e.toString()}');
    }
  }

  /// Multipart POST request for file uploads
  Future<Map<String, dynamic>> postMultipart(
    String url, {
    required Map<String, String> fields,
    required Map<String, File> files,
    bool requireAuth = true,
    String? logTag,
    bool isRetryAfterTokenRefresh = false,
  }) async {
    try {
      final request = http.MultipartRequest('POST', Uri.parse(url));

      // Add headers (but NOT Content-Type - it will be set automatically by multipart)
      request.headers['Accept'] = 'application/json';

      // Add authentication token
      if (requireAuth) {
        final token = await TokenStorageService.instance.getAccessToken();
        if (token != null && token.isNotEmpty) {
          request.headers['Authorization'] = 'Bearer $token';
          if (kDebugMode) {
            print(
                '🔑 Avatar Upload - Token added: ${token.length > 20 ? "${token.substring(0, 20)}..." : token}');
          }
        } else {
          if (kDebugMode) {
            print('⚠️ Avatar Upload - No token found!');
          }
        }
      }

      // Add fields
      request.fields.addAll(fields);

      // Add files
      for (var entry in files.entries) {
        final file = entry.value;
        final fieldName = entry.key;
        final fileName = file.path.split(Platform.pathSeparator).last;

        if (kDebugMode) {
          print('📎 Adding file: $fieldName = $fileName (${file.path})');
        }

        request.files.add(
          await http.MultipartFile.fromPath(
            fieldName,
            file.path,
            filename: fileName,
          ),
        );
      }

      _logRequest(
          'POST (Multipart)',
          url,
          request.headers,
          {
            'fields': fields,
            'files': files.keys.toList(),
          },
          logTag: logTag);

      final streamedResponse = await request.send().timeout(
            const Duration(seconds: 60),
          );

      final response = await http.Response.fromStream(streamedResponse);

      if (kDebugMode) {
        print('📥 Avatar Upload Response Status: ${response.statusCode}');
        print('📥 Avatar Upload Response Body: ${response.body}');
      }

      final responseData = _handleResponse(response);
      _logResponse(
          'POST (Multipart)', url, response.statusCode, responseData, null,
          logTag: logTag);
      return responseData;
    } on ApiException catch (e) {
      if (requireAuth &&
          e.statusCode == 401 &&
          e.clearSessionIfRefreshFails) {
        if (isRetryAfterTokenRefresh) {
          await TokenStorageService.instance.clearTokens();
        } else {
          final refreshed = await _tryRefreshToken();
          if (refreshed) {
            return postMultipart(
              url,
              fields: fields,
              files: files,
              requireAuth: requireAuth,
              logTag: logTag,
              isRetryAfterTokenRefresh: true,
            );
          }
          await TokenStorageService.instance.clearTokens();
        }
      }
      _logResponse('POST (Multipart)', url, 0, null, e.toString(),
          logTag: logTag);
      rethrow;
    } catch (e) {
      _logResponse('POST (Multipart)', url, 0, null, e.toString(),
          logTag: logTag);
      if (kDebugMode) {
        print('❌ Avatar Upload Error: $e');
      }
      throw ApiException('Network error: ${e.toString()}');
    }
  }

  /// Handle HTTP response.
  /// On 401, does not clear tokens here — [get]/[post]/etc. try refresh first, then clear if needed.
  Map<String, dynamic> _handleResponse(http.Response response) {
    if (response.statusCode >= 200 && response.statusCode < 300) {
      try {
        return jsonDecode(response.body) as Map<String, dynamic>;
      } catch (e) {
        if (kDebugMode) {
          print('⚠️ Failed to parse JSON response: ${response.body}');
        }
        throw ApiException('Invalid JSON response: ${e.toString()}');
      }
    } else {
      String errorMessage = 'Request failed with status ${response.statusCode}';
      Map<String, dynamic>? errorData;
      Map<String, dynamic>? errors;
      String? errorCode;

      try {
        errorData = jsonDecode(response.body) as Map<String, dynamic>;
        errorMessage = errorData['message'] as String? ?? errorMessage;
        errorCode = errorData['error_code']?.toString();
        final rawErrors = errorData['errors'];
        if (rawErrors is Map<String, dynamic>) {
          errors = rawErrors;
          // Prefer showing the first field error if present
          final firstValue = rawErrors.values.isNotEmpty ? rawErrors.values.first : null;
          final firstMsg = firstValue?.toString().trim();
          if (firstMsg != null && firstMsg.isNotEmpty) {
            errorMessage = firstMsg;
          }
        }
      } catch (e) {
        // Not JSON, use raw body
      }

      if (kDebugMode) {
        print('❌ Error Response Body: ${response.body}');
      }

      // 401: caller may refresh token — only flag session-clear when it's a real auth failure
      var clearSessionIfRefreshFails = true;
      if (response.statusCode == 401) {
        if (kDebugMode) {
          print('🔒 401 Unauthorized - Token may be expired or invalid');
        }

        bool isAuthError = true;
        if (errorData != null) {
          final message = errorData['message']?.toString().toLowerCase() ?? '';
          if (message.contains('invalid') ||
              message.contains('validation') ||
              message.contains('parameter') ||
              message.contains('date') ||
              message.contains('format')) {
            isAuthError = false;
            if (kDebugMode) {
              print(
                  '  ℹ️ This appears to be a validation error, not auth error');
            }
          }
        }
        clearSessionIfRefreshFails = isAuthError;
      }

      throw ApiException(
        errorMessage,
        statusCode: response.statusCode,
        errorCode: errorCode,
        errors: errors,
        clearSessionIfRefreshFails: clearSessionIfRefreshFails,
      );
    }
  }
}

/// API Exception class
class ApiException implements Exception {
  final String message;
  final int? statusCode;
  final String? errorCode;
  final Map<String, dynamic>? errors;

  /// For 401: if false, skip refresh/clear in [ApiClient] (e.g. validation-style errors).
  final bool clearSessionIfRefreshFails;

  ApiException(
    this.message, {
    this.statusCode,
    this.errorCode,
    this.errors,
    this.clearSessionIfRefreshFails = true,
  });

  @override
  String toString() => message;
}
