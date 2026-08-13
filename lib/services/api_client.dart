import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../utils/constants.dart';

/// Singleton Dio client được cấu hình sẵn:
/// - Base URL
/// - Timeout
/// - JWT interceptor: tự động đính kèm token vào mỗi request
/// - Error interceptor: xử lý lỗi 401 (token hết hạn)
class ApiClient {
  static final ApiClient _instance = ApiClient._internal();
  factory ApiClient() => _instance;
  ApiClient._internal();

  /// Được gọi khi token hết hạn (401 ở một API cần đăng nhập).
  /// main.dart gán hàm đưa người dùng về màn đăng nhập.
  static void Function()? onSessionExpired;

  /// Chặn gọi onSessionExpired nhiều lần: một màn hình có thể bắn vài request
  /// song song và tất cả cùng trả 401, không cần điều hướng mấy lần.
  static bool _handlingExpiry = false;

  late final Dio _dio;

  Dio get dio => _dio;

  void init() {
    _dio = Dio(BaseOptions(
      baseUrl: AppConstants.baseUrl,
      connectTimeout: const Duration(milliseconds: AppConstants.connectTimeout),
      receiveTimeout: const Duration(milliseconds: AppConstants.receiveTimeout),
      headers: {'Content-Type': 'application/json', 'Accept': 'application/json'},
    ));

    // ======= JWT Interceptor =======
    // Tự động thêm "Authorization: Bearer <token>" vào mỗi request
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final prefs = await SharedPreferences.getInstance();
          final token = prefs.getString(AppConstants.tokenKey);
          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          return handler.next(options);
        },
        onError: (DioException e, handler) async {
          // /auth/login trả 401 khi sai mật khẩu. Đó KHÔNG phải hết phiên,
          // nên không được xoá dữ liệu đăng nhập đang có vì một lần gõ nhầm.
          final isAuthCall = e.requestOptions.path.startsWith('/auth/');

          if (e.response?.statusCode == 401 && !isAuthCall) {
            final prefs = await SharedPreferences.getInstance();
            await prefs.clear();

            // Xoá token thôi chưa đủ: app vẫn đứng nguyên màn hình cũ và báo
            // lỗi ở mọi thao tác. Phải đưa hẳn người dùng về màn đăng nhập.
            if (!_handlingExpiry) {
              _handlingExpiry = true;
              onSessionExpired?.call();
              // Mở lại sau vài giây để lần hết hạn sau vẫn xử lý được
              Future.delayed(const Duration(seconds: 3),
                  () => _handlingExpiry = false);
            }
          }
          return handler.next(e);
        },
      ),
    );

    // ======= Log Interceptor (chỉ dùng khi debug) =======
    _dio.interceptors.add(LogInterceptor(
      requestBody: true,
      responseBody: true,
      error: true,
      logPrint: (msg) => print('[API] $msg'),
    ));
  }
}

/// Lấy message lỗi từ DioException để hiển thị lên UI
String getErrorMessage(dynamic error) {
  if (error is DioException) {
    // Lỗi có response từ server
    if (error.response?.data != null) {
      final data = error.response!.data;
      if (data is Map<String, dynamic>) {
        return data['message'] as String? ?? 'Đã xảy ra lỗi';
      }
    }
    // Lỗi kết nối
    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.receiveTimeout:
        return 'Kết nối quá chậm. Vui lòng thử lại.';
      case DioExceptionType.connectionError:
        return 'Không thể kết nối đến server. Kiểm tra mạng.';
      default:
        return 'Đã xảy ra lỗi. Vui lòng thử lại.';
    }
  }
  return error.toString();
}
