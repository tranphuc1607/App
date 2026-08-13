/// Các hằng số cấu hình của ứng dụng.
/// Thay đổi BASE_URL khi chạy trên thiết bị thật vs emulator.
class AppConstants {
  AppConstants._();

  // ============== API ==============
  // Mặc định 10.0.2.2 = localhost của máy tính, nhìn từ emulator Android.
  //
  // Đổi mà không cần sửa file này (thiết bị thật, máy bạn cùng WiFi):
  //   flutter run --dart-define=API_BASE_URL=http://192.168.1.5:8081/api/v1
  //
  // iOS Simulator thì dùng http://localhost:8081/api/v1
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:8081/api/v1',
  );

  // ============== SharedPreferences keys ==============
  static const String tokenKey = 'jwt_token';
  static const String userIdKey = 'user_id';
  static const String userEmailKey = 'user_email';
  static const String userNameKey = 'user_name';
  static const String userRoleKey = 'user_role';

  /// Lịch sử từ khoá đã tìm, lưu ngay trên máy
  static const String searchHistoryKey = 'search_history';

  // ============== Timeout ==============
  static const int connectTimeout = 15000; // 15 giây
  static const int receiveTimeout = 15000;

  // ============== Màu sắc chủ đạo ==============
  // Primary color: Cam vàng ấm - gợi nhớ đồ uống, năng lượng
  static const int primaryColorValue = 0xFFFF6B35;
  // Secondary: Nâu đậm - cà phê, trà
  static const int secondaryColorValue = 0xFF2D1B69;
  // Background: trắng ấm
  static const int backgroundColorValue = 0xFFFAF9F6;
}
