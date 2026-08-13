/// Model User - thông tin người dùng đang đăng nhập
class UserModel {
  final int id;
  final String email;
  final String fullName;
  final String? phone;
  final String role;
  final bool enabled;

  const UserModel({
    required this.id,
    required this.email,
    required this.fullName,
    this.phone,
    required this.role,
    required this.enabled,
  });

  bool get isAdmin => role == 'ADMIN';

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id'] as int,
      email: json['email'] as String,
      fullName: json['fullName'] as String,
      phone: json['phone'] as String?,
      role: json['role'] as String? ?? 'USER',
      enabled: json['enabled'] as bool? ?? true,
    );
  }
}

/// Response đăng nhập từ /auth/login
class AuthResponse {
  final String token;
  final UserModel user;

  const AuthResponse({required this.token, required this.user});

  factory AuthResponse.fromJson(Map<String, dynamic> json) {
    return AuthResponse(
      // Backend trả field tên 'accessToken' (xem AuthResponse.java), không phải 'token'.
      // Đọc sai tên thì giá trị là null, và 'null as String' ném TypeError khiến
      // đăng nhập luôn thất bại dù server đã trả 200.
      token: json['accessToken'] as String,
      user: UserModel.fromJson(json['user'] as Map<String, dynamic>),
    );
  }
}
