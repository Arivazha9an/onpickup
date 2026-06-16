import 'package:dio/dio.dart' as dio;
import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:get/get.dart' hide Response;
import 'package:onpick/network/api_services.dart';
import 'package:onpick/shared/auth/view/login.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../utils/toast.dart';

// ─────────────────────────────────────────────
//  Status-code → user-facing message resolver
// ─────────────────────────────────────────────
class ApiStatusHandler {
  /// Returns a human-readable message for any HTTP status code.
  static String getMessage(int? statusCode, {String? serverMessage}) {
    if (serverMessage != null && serverMessage.trim().isNotEmpty) {
      return serverMessage;
    }

    switch (statusCode) {
    // ── 2xx Success ──────────────────────────────────────────────────────
      case 200: return 'Request successfully.';
      case 201: return 'Resource created successfully.';
      case 202: return 'Request accepted and is being processed.';
      case 204: return 'Action completed. No content to display.';

    // ── 3xx Redirection ──────────────────────────────────────────────────
      case 301: return 'This resource has permanently moved.';
      case 302: return 'This resource has temporarily moved.';
      case 304: return 'Content not modified — using cached version.';

    // ── 4xx Client Errors ────────────────────────────────────────────────
      case 400: return 'Bad request. Please check your input and try again.';
      case 401: return 'Your session has expired. Please log in again.';
      case 403: return 'You don\'t have permission to access this resource.';
      case 404: return 'The requested resource was not found.';
      case 405: return 'This action is not allowed here.';
      case 408: return 'The request timed out. Please try again.';
      case 409: return 'A conflict occurred. The resource may already exist.';
      case 410: return 'This resource is no longer available.';
      case 413: return 'The file or data you\'re uploading is too large.';
      case 415: return 'Unsupported file or media type.';
      case 422: return 'Validation failed. Please review the provided data.';
      case 429: return 'Too many requests. Please slow down and try again later.';

    // ── 5xx Server Errors ────────────────────────────────────────────────
      case 500: return 'Something went wrong on our end. Please try again later.';
      case 501: return 'This feature is not yet implemented.';
      case 502: return 'Server received an invalid response. Please try again.';
      case 503: return 'Service is temporarily unavailable. Please try later.';
      case 504: return 'The server took too long to respond. Please try again.';
      case 505: return 'HTTP version not supported by the server.';

    // ── Unknown / null ───────────────────────────────────────────────────
      default:
        return statusCode == null
            ? 'Unable to reach the server. Check your internet connection.'
            : 'Unexpected error (code $statusCode). Please try again.';
    }
  }

  /// Extracts the server message from common response body shapes.
  static String? _extractServerMessage(dynamic data) {
    if (data == null) return null;
    if (data is Map) {
      for (final key in ['message', 'error', 'detail', 'msg', 'description']) {
        final val = data[key];
        if (val is String && val.trim().isNotEmpty) return val;
      }
    }
    if (data is String && data.trim().isNotEmpty) return data;
    return null;
  }

  /// Shows a Fluttertoast with colour-coded background per status type.
  static void show(
      int? statusCode, {
        dynamic responseData,
        String? fallback,
      }) {
    final serverMsg = _extractServerMessage(responseData);
    final message = fallback ?? getMessage(statusCode, serverMessage: serverMsg);

    final isSuccess     = statusCode != null && statusCode >= 200 && statusCode < 300;
    final isClientError = statusCode != null && statusCode >= 400 && statusCode < 500;
    final isServerError = statusCode != null && statusCode >= 500 && statusCode < 600;

    Color backgroundColor;
    if (isSuccess) {
      backgroundColor = const Color(0xFF2E7D32); // deep green
    } else if (isClientError) {
      backgroundColor = const Color(0xFFE65100); // deep orange
    } else if (isServerError) {
      backgroundColor = const Color(0xFFC62828); // deep red
    } else {
      backgroundColor = const Color(0xFF424242); // dark grey (network / redirect)
    }

    showAppToast(message,);
    // Fluttertoast.showToast(
    //   msg: message,
    //   toastLength: Toast.LENGTH_LONG,
    //   gravity: ToastGravity.BOTTOM,
    //   backgroundColor: backgroundColor,
    //   textColor: Colors.white,
    //   fontSize: 14.0,
    // );
  }

  /// Returns the severity label for logging / analytics.
  static String severity(int? code) {
    if (code == null) return 'network_error';
    if (code >= 200 && code < 300) return 'success';
    if (code >= 400 && code < 500) return 'client_error';
    if (code >= 500) return 'server_error';
    return 'redirect';
  }
}

// ─────────────────────────────────────────────────────────────────
//  ApiConfig — Dio setup with token refresh + full error handling
// ─────────────────────────────────────────────────────────────────
class AppConfig {
  static const Duration timeout = Duration(seconds: 30);
  static late SharedPreferences pref;

  static Future<void> init() async {
    pref = await SharedPreferences.getInstance();
    debugPrint("🟢 ApiConfig initialized");
  }

  static bool _isRefreshing = false;
  static bool _isLoggingOut = false;
  static final List<dio.RequestOptions> _retryQueue = [];

  // ================= FORCE LOGOUT =================
  // static Future<void> _forceLogout() async {
  //   if (_isLoggingOut) return;
  //   _isLoggingOut = true;
  //   debugPrint("🔒 FORCE LOGOUT — clearing session");
  //   _retryQueue.clear();
  //   _isRefreshing = false;
  //   await pref.clear();
  //   Get.offAll(() => LoginScreen());
  //   _isLoggingOut = false;
  // }
  static Future<void> _forceLogout() async {
    if (_isLoggingOut) return;
    _isLoggingOut = true;
    debugPrint("🔒 FORCE LOGOUT — clearing session");
    _retryQueue.clear();
    _isRefreshing = false;

    // Preserve these — they are device identifiers, not auth tokens.
    // FCM token is only fetched once at boot; clearing it breaks second login.
    final fcmToken = pref.getString("fcm_token");
    final deviceId = pref.getString("device_id");

    await pref.clear();

    if (fcmToken != null && fcmToken.isNotEmpty) {
      await pref.setString("fcm_token", fcmToken);
    }
    if (deviceId != null && deviceId.isNotEmpty) {
      await pref.setString("device_id", deviceId);
    }

    Get.offAll(() => LoginScreen());
    _isLoggingOut = false;
  }

  // ================= REFRESH TOKEN =================
  static Future<bool> _refreshToken() async {
    try {
      final refreshToken = pref.getString("refresh_token");
      if (refreshToken == null || refreshToken.isEmpty) {
        debugPrint("❌ No refresh token stored");
        return false;
      }
      debugPrint("🔄 Refreshing token…");

      final plainDio = dio.Dio(
        dio.BaseOptions(
          connectTimeout: timeout,
          receiveTimeout: timeout,
          headers: {"Content-Type": "application/json"},
        ),
      );

      final response = await plainDio.post(
        "${ApiServices.auth}/api/v1/auth/refresh",
        data: {"refresh_token": refreshToken},
      );

      if (response.statusCode == 200 && response.data["status"] == "success") {
        final data = response.data["data"];
        final newAccessToken = data["access_token"] as String?;
        if (newAccessToken == null || newAccessToken.isEmpty) {
          debugPrint("❌ Refresh response missing access_token");
          return false;
        }
        await pref.setString("access_token", newAccessToken);

        final idToken = data["id_token"] as String?;
        if (idToken != null && idToken.isNotEmpty) {
          await pref.setString("id_token", idToken);
        }
        debugPrint("✅ Token refreshed successfully");
        return true;
      }

      debugPrint("❌ Refresh response not success: ${response.data}");
      return false;
    } catch (e) {
      debugPrint("❌ Refresh token error: $e");
      return false;
    }
  }

  // ================= DIO INSTANCE =================
  static final dio.Dio _dio = dio.Dio(
    dio.BaseOptions(
      connectTimeout: timeout,
      receiveTimeout: timeout,
      headers: {
        "Accept": "application/json",
        "Content-Type": "application/json",
      },
    ),
  )..interceptors.add(
    dio.InterceptorsWrapper(
      onRequest: (options, handler) {
        debugPrint("🚀 ${options.method} ${options.uri}");
        debugPrint("📦 DATA: ${options.data}");
        handler.next(options);
      },

      // ── Success responses ────────────────────────────────────────────
      onResponse: (response, handler) {
        final code = response.statusCode;
        debugPrint("✅ $code ${response.requestOptions.uri}");

        // Toast only for mutating calls; skip GET and 204 (no content)
        if (response.requestOptions.method != 'GET' &&
            code != null &&
            code >= 200 &&
            code < 300 &&
            code != 204) {
          ApiStatusHandler.show(code, responseData: response.data);
        }

        handler.next(response);
      },

      // ── Error / non-2xx responses ────────────────────────────────────
      onError: (dio.DioException e, handler) async {
        final statusCode  = e.response?.statusCode;
        final responseData = e.response?.data;

        debugPrint("❌ $statusCode ${e.requestOptions.uri}");
        debugPrint("📨 $responseData");
        debugPrint("⚠️  Severity: ${ApiStatusHandler.severity(statusCode)}");

        // ── Network / timeout (no HTTP response at all) ────────────────
        if (e.response == null) {
          ApiStatusHandler.show(null, fallback: _networkErrorMessage(e.type));
          handler.next(e);
          return;
        }

        // ── 401 Unauthorized — attempt silent token refresh ────────────
        if (statusCode == 401) {
          final token = pref.getString("access_token");

          if (token == null || token.isEmpty) {
            ApiStatusHandler.show(401, responseData: responseData);
            handler.next(e);
            return;
          }

          if (e.requestOptions.path.contains("refresh")) {
            ApiStatusHandler.show(401, fallback: 'Session expired. Please log in again.');
            await _forceLogout();
            handler.next(e);
            return;
          }

          if (_isRefreshing) {
            debugPrint("⏳ Queuing request while refresh in progress");
            _retryQueue.add(e.requestOptions);
            return;
          }

          _isRefreshing = true;
          final success = await _refreshToken();
          _isRefreshing = false;

          if (success) {
            final newToken = pref.getString("access_token");
            e.requestOptions.headers["Authorization"] = "Bearer $newToken";

            try {
              final retried = await _dio.fetch(e.requestOptions);
              handler.resolve(retried);
            } catch (_) {
              handler.next(e);
            }

            for (final queued in _retryQueue) {
              queued.headers["Authorization"] = "Bearer $newToken";
              try { await _dio.fetch(queued); } catch (_) {}
            }
            _retryQueue.clear();
          } else {
            _retryQueue.clear();
            ApiStatusHandler.show(401, fallback: 'Session expired. Please log in again.');
            await _forceLogout();
            handler.next(e);
          }
          return;
        }

        // ── All other HTTP errors ────────────────────────────────────
        ApiStatusHandler.show(statusCode, responseData: responseData);
        handler.next(e);
      },
    ),
  );

  /// Maps Dio network error types to human-readable messages.
  static String _networkErrorMessage(dio.DioExceptionType type) {
    switch (type) {
      case dio.DioExceptionType.connectionTimeout:
        return 'Connection timed out. Please check your internet and try again.';
      case dio.DioExceptionType.sendTimeout:
        return 'Request took too long to send. Please try again.';
      case dio.DioExceptionType.receiveTimeout:
        return 'Server is taking too long to respond. Please try again.';
      case dio.DioExceptionType.connectionError:
        return 'No internet connection. Please check your network.';
      case dio.DioExceptionType.cancel:
        return 'Request was cancelled.';
      default:
        return 'An unexpected network error occurred. Please try again.';
    }
  }

  // ================= HEADERS =================
  static Map<String, String> _headers({bool isJson = true}) {
    final token = pref.getString("access_token");
    return {
      if (isJson) "Content-Type": "application/json",
      "Accept": "application/json",
      if (token != null && token.isNotEmpty) "Authorization": "Bearer $token",
    };
  }

  // ================= API METHODS =================
  static Future<dio.Response> get(
      String baseUrl,
      String endpoint, {
        Map<String, dynamic>? query,
      }) =>
      _dio.get("$baseUrl$endpoint",
          queryParameters: query, options: dio.Options(headers: _headers()));

  static Future<dio.Response> post(
      String baseUrl,
      String endpoint, {
        Map<String, dynamic>? body,
      }) =>
      _dio.post("$baseUrl$endpoint",
          data: body, options: dio.Options(headers: _headers()));

  static Future<dio.Response> put(
      String baseUrl,
      String endpoint, {
        Map<String, dynamic>? body,
      }) =>
      _dio.put("$baseUrl$endpoint",
          data: body, options: dio.Options(headers: _headers()));

  static Future<dio.Response> patch(
      String baseUrl,
      String endpoint, {
        Map<String, dynamic>? body,
      }) =>
      _dio.patch("$baseUrl$endpoint",
          data: body, options: dio.Options(headers: _headers()));

  static Future<dio.Response> delete(String baseUrl, String endpoint) =>
      _dio.delete("$baseUrl$endpoint",
          options: dio.Options(headers: _headers()));

  // ================= RESPONSE HANDLER =================
  /// Use this for manual response checks outside the interceptor.
  static dynamic handleResponse(dio.Response response) {
    final code = response.statusCode;
    if (code != null && code >= 200 && code < 300) {
      return response.data;
    }
    ApiStatusHandler.show(code, responseData: response.data);
    throw Exception(
      ApiStatusHandler.getMessage(code,
          serverMessage: response.data?.toString()),
    );
  }
}