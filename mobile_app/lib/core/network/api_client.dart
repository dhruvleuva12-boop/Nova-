import 'package:dio/dio.dart';
import '../errors/app_exception.dart';

/// Thin wrapper over Dio for the existing backend. Adds the Supabase access
/// token to every request and turns failures into readable AppExceptions.
class ApiClient {
  ApiClient({required String Function() baseUrl, required String? Function() token})
      : _baseUrl = baseUrl,
        dio = Dio(BaseOptions(
          connectTimeout: const Duration(seconds: 10),
          sendTimeout: const Duration(seconds: 20),
          receiveTimeout: const Duration(seconds: 60),
        )) {
    dio.interceptors.add(InterceptorsWrapper(onRequest: (o, h) {
      o.baseUrl = _baseUrl();
      final t = token();
      if (t != null) o.headers['Authorization'] = 'Bearer $t';
      h.next(o);
    }));
  }

  final Dio dio;
  final String Function() _baseUrl;
  String get baseUrl => _baseUrl();

  Future<Map<String, dynamic>> get(String path) => _run(() => dio.get<dynamic>(path));
  Future<Map<String, dynamic>> post(String path, [Object? body]) =>
      _run(() => dio.post<dynamic>(path, data: body ?? <String, dynamic>{}));

  Future<Map<String, dynamic>> _run(Future<Response<dynamic>> Function() call) async {
    try {
      final r = await call();
      final d = r.data;
      return d is Map<String, dynamic> ? d : <String, dynamic>{'data': d};
    } on DioException catch (e) {
      throw _map(e);
    }
  }

  AppException _map(DioException e) {
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.connectionError:
      case DioExceptionType.sendTimeout:
        return AppException('Cannot reach the server at ${_baseUrl()}. Is the backend running and the base URL correct?');
      case DioExceptionType.receiveTimeout:
        return AppException('The server took too long to answer. Please try again.');
      case DioExceptionType.badResponse:
        final code = e.response?.statusCode;
        final data = e.response?.data;
        String? detail;
        if (data is Map) detail = (data['message'] ?? data['error'])?.toString();
        if (code == 401) return AppException('Your session expired. Please sign in again.', 401);
        if (code == 429) return AppException('Too many requests. Please wait a moment.', 429);
        return AppException(detail ?? 'Server error ($code).', code);
      default:
        return AppException('Network error. Please try again.');
    }
  }
}
