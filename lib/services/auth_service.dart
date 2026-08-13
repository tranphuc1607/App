import 'package:shared_preferences/shared_preferences.dart';
import '../models/user_model.dart';
import '../utils/constants.dart';
import 'api_client.dart';

/// Service xử lý đăng ký, đăng nhập, đăng xuất.
/// Lưu token và thông tin user vào SharedPreferences.
class AuthService {
  final _dio = ApiClient().dio;

  /// Đăng ký tài khoản mới
  /// POST /auth/register
  Future<String> register({
    required String fullName,
    required String email,
    required String password,
    String? phone,
  }) async {
    final response = await _dio.post('/auth/register', data: {
      'fullName': fullName,
      'email': email,
      'password': password,
      'phone': phone,
    });
    return response.data['message'] as String? ?? 'Đăng ký thành công';
  }

  /// Đăng nhập - trả về AuthResponse (token + user)
  /// POST /auth/login
  Future<AuthResponse> login({
    required String email,
    required String password,
  }) async {
    final response = await _dio.post('/auth/login', data: {
      'email': email,
      'password': password,
    });
    final authData = AuthResponse.fromJson(
      response.data['data'] as Map<String, dynamic>,
    );

    // Lưu token và thông tin user vào SharedPreferences
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(AppConstants.tokenKey, authData.token);
    await prefs.setInt(AppConstants.userIdKey, authData.user.id);
    await prefs.setString(AppConstants.userEmailKey, authData.user.email);
    await prefs.setString(AppConstants.userNameKey, authData.user.fullName);
    await prefs.setString(AppConstants.userRoleKey, authData.user.role);

    return authData;
  }

  /// Đăng xuất - xóa token khỏi SharedPreferences
  /// POST /auth/logout (server side) + clear local storage
  Future<void> logout() async {
    try {
      await _dio.post('/auth/logout');
    } catch (_) {
      // Bỏ qua lỗi server, vẫn xóa local storage
    } finally {
      final prefs = await SharedPreferences.getInstance();
      await prefs.clear();
    }
  }

  /// Kiểm tra xem user đã đăng nhập chưa (token còn trong storage)
  Future<bool> isLoggedIn() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString(AppConstants.tokenKey);
    return token != null && token.isNotEmpty;
  }

  /// Lấy thông tin user đang đăng nhập (từ local storage)
  Future<UserModel?> getSavedUser() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString(AppConstants.tokenKey);
    if (token == null) return null;
    return UserModel(
      id: prefs.getInt(AppConstants.userIdKey) ?? 0,
      email: prefs.getString(AppConstants.userEmailKey) ?? '',
      fullName: prefs.getString(AppConstants.userNameKey) ?? '',
      role: prefs.getString(AppConstants.userRoleKey) ?? 'USER',
      enabled: true,
    );
  }

  /// Lấy thông tin user từ server (luôn mới nhất)
  /// GET /users/me
  Future<UserModel> getProfile() async {
    final response = await _dio.get('/users/me');
    return UserModel.fromJson(response.data['data'] as Map<String, dynamic>);
  }
}
