import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'token_storage.dart';

class ApiException implements Exception {
  ApiException(this.message, {this.statusCode, this.code});
  final String message;
  final int? statusCode;
  final String? code;

  @override
  String toString() => message;
}

/// Thin wrapper around dio mirroring the web app's services/api.ts `request()`
/// helper: base URL, bearer-token injection, and "only clear session on
/// token-rejection errors" 401 handling (not on tenant/permission 401s).
class ApiClient {
  ApiClient._internal() {
    _dio = Dio(BaseOptions(
      baseUrl: baseUrl,
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 20),
      headers: {'Accept': 'application/json'},
    ));
    _dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) async {
        if (options.extra['auth'] != false) {
          final token = await TokenStorage.instance.read();
          if (token == null) {
            handler.reject(DioException(requestOptions: options, error: ApiException('Not signed in', statusCode: 401, code: 'UNAUTHORIZED')));
            return;
          }
          options.headers['Authorization'] = 'Bearer $token';
        }
        handler.next(options);
      },
      onError: (error, handler) async {
        if (error.response?.statusCode == 401) {
          final msg = (error.response?.data is Map ? error.response?.data['error'] : null)?.toString().toLowerCase() ?? '';
          final tokenRejected = msg.contains('malformed') || msg.contains('expired') || msg.contains('invalid token') || msg.contains('missing or');
          if (tokenRejected) {
            await TokenStorage.instance.clear();
            onForceLogout?.call();
          }
        }
        handler.next(error);
      },
    ));
  }

  static final ApiClient instance = ApiClient._internal();
  static const baseUrl = 'https://api.avinertech.com/api/v1';

  late final Dio _dio;
  Dio get dio => _dio;

  /// Set by the app shell once providers exist, so the interceptor can kick
  /// the user back to /login on a rejected token.
  void Function()? onForceLogout;

  ApiException _toApiException(DioException e) {
    if (e.error is ApiException) return e.error as ApiException;
    final data = e.response?.data;
    String msg;
    if (data is Map && (data['error'] != null || data['message'] != null)) {
      msg = (data['error'] ?? data['message']).toString();
      if (data['details'] != null) msg = '$msg: ${data['details']}';
    } else {
      msg = e.message ?? 'Network error';
    }
    return ApiException(msg, statusCode: e.response?.statusCode, code: data is Map ? data['code'] : null);
  }

  Future<T> get<T>(String path, {Map<String, dynamic>? query, bool auth = true, T Function(dynamic)? map}) async {
    try {
      final r = await _dio.get(path, queryParameters: _clean(query), options: Options(extra: {'auth': auth}));
      return map != null ? map(r.data) : r.data as T;
    } on DioException catch (e) {
      throw _toApiException(e);
    }
  }

  Future<T> post<T>(String path, {dynamic body, bool auth = true, T Function(dynamic)? map}) async {
    try {
      final r = await _dio.post(path, data: body, options: Options(extra: {'auth': auth}));
      return map != null ? map(r.data) : r.data as T;
    } on DioException catch (e) {
      throw _toApiException(e);
    }
  }

  Future<T> put<T>(String path, {dynamic body, bool auth = true, T Function(dynamic)? map}) async {
    try {
      final r = await _dio.put(path, data: body, options: Options(extra: {'auth': auth}));
      return map != null ? map(r.data) : r.data as T;
    } on DioException catch (e) {
      throw _toApiException(e);
    }
  }

  Future<void> delete(String path) async {
    try {
      await _dio.delete(path, options: Options(extra: {'auth': true}));
    } on DioException catch (e) {
      throw _toApiException(e);
    }
  }

  Future<T> uploadPhoto<T>(String path, {required Uint8List bytes, required String filename, T Function(dynamic)? map}) async {
    try {
      final form = FormData.fromMap({'photo': MultipartFile.fromBytes(bytes, filename: filename)});
      final r = await _dio.post(path, data: form, options: Options(extra: {'auth': true}));
      return map != null ? map(r.data) : r.data as T;
    } on DioException catch (e) {
      throw _toApiException(e);
    }
  }

  Map<String, dynamic>? _clean(Map<String, dynamic>? q) {
    if (q == null) return null;
    final out = <String, dynamic>{};
    q.forEach((k, v) {
      if (v != null && v != '') out[k] = v;
    });
    return out;
  }
}

List<T> unwrapList<T>(dynamic payload, T Function(Map<String, dynamic>) fromJson) {
  if (payload is List) return payload.map((e) => fromJson(e)).toList();
  if (payload is Map && payload['data'] is List) {
    return (payload['data'] as List).map((e) => fromJson(e)).toList();
  }
  return [];
}
