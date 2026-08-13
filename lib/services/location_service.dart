import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:geolocator/geolocator.dart';

/// Địa chỉ đoán được từ vị trí, dùng để điền sẵn form.
/// [precise] cho biết có phải lấy từ GPS không - IP chỉ ra được tỉnh/thành.
class GuessedAddress {
  final String? street;
  final String? ward;
  final String? district;
  final String? city;
  final bool precise;

  const GuessedAddress({
    this.street,
    this.ward,
    this.district,
    this.city,
    required this.precise,
  });

  bool get isEmpty =>
      (street ?? '').isEmpty &&
      (ward ?? '').isEmpty &&
      (district ?? '').isEmpty &&
      (city ?? '').isEmpty;
}

/// Đoán địa chỉ giao hàng để người dùng khỏi gõ tay từ đầu.
///
/// Hai mức, ưu tiên cái chính xác hơn:
/// 1. GPS thiết bị -> đổi toạ độ thành địa chỉ (ra được số nhà, đường, phường).
/// 2. Nếu người dùng từ chối quyền vị trí thì tra theo IP, nhưng IP chỉ cho
///    biết tỉnh/thành và trên mạng di động thường trỏ về gateway nhà mạng,
///    có thể lệch hẳn sang tỉnh khác. Vì vậy chỉ điền thành phố.
class LocationService {
  /// Dio riêng, không dùng ApiClient vì đây là dịch vụ ngoài,
  /// không được đính kèm JWT của app.
  final _dio = Dio(BaseOptions(
    connectTimeout: const Duration(seconds: 12),
    receiveTimeout: const Duration(seconds: 12),
  ));

  /// Lấy địa chỉ chính xác từ GPS. Trả null nếu không có quyền hoặc lỗi.
  Future<GuessedAddress?> fromDeviceLocation() async {
    // Trên web, trình duyệt tự hiện hộp xin quyền khi gọi getCurrentPosition.
    // Các bước kiểm tra dịch vụ/quyền của geolocator hành xử khác trên web và
    // có thể trả về "chưa bật" dù trình duyệt vẫn cấp vị trí bình thường,
    // nên bỏ qua chúng ở đây thay vì chặn sớm.
    if (!kIsWeb) {
      if (!await Geolocator.isLocationServiceEnabled()) return null;

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        return null;
      }
    }

    // Tự đặt hạn giờ thay vì chỉ dựa vào timeLimit của LocationSettings:
    // trên web, nếu người dùng phớt lờ hộp xin quyền (không bấm Cho phép lẫn
    // Chặn) thì trình duyệt không bao giờ trả lời, timeLimit không có tác dụng
    // và nút sẽ quay mãi. Có hạn giờ thì luôn lùi được về tra theo IP.
    final pos = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.medium,
        timeLimit: Duration(seconds: 12),
      ),
    ).timeout(const Duration(seconds: 12));

    return _reverseGeocode(pos.latitude, pos.longitude);
  }

  /// Đổi toạ độ thành địa chỉ tiếng Việt bằng Nominatim (OpenStreetMap).
  Future<GuessedAddress?> _reverseGeocode(double lat, double lon) async {
    final res = await _dio.get(
      'https://nominatim.openstreetmap.org/reverse',
      queryParameters: {
        'lat': lat,
        'lon': lon,
        'format': 'json',
        'accept-language': 'vi',
        'zoom': 18,
      },
      // Nominatim yêu cầu khai báo User-Agent, thiếu là bị từ chối.
      options: Options(headers: {'User-Agent': 'drink-order-app/1.0'}),
    );

    final data = res.data is String ? jsonDecode(res.data as String) : res.data;
    final addr = (data as Map)['address'] as Map<String, dynamic>?;
    if (addr == null) return null;

    // Ghép số nhà với tên đường, ví dụ "63 Lý Tự Trọng"
    final house = addr['house_number']?.toString();
    final road = addr['road']?.toString();
    final street = [house, road].where((e) => e != null && e.isNotEmpty).join(' ');

    return GuessedAddress(
      street: street.isEmpty ? null : street,
      ward: _first(addr, ['suburb', 'quarter', 'neighbourhood', 'village']),
      district: _first(addr, ['city_district', 'district', 'county', 'town']),
      city: _first(addr, ['city', 'state', 'province', 'municipality']),
      precise: true,
    );
  }

  /// Tra theo IP. Chỉ suy ra được tỉnh/thành nên độ chính xác thấp.
  Future<GuessedAddress?> fromIpAddress() async {
    try {
      final res = await _dio.get('https://ipwho.is/');
      final data = res.data is String ? jsonDecode(res.data as String) : res.data;
      final map = data as Map;
      if (map['success'] != true) return null;

      final city = (map['city'] ?? map['region'])?.toString();
      if (city == null || city.isEmpty) return null;
      return GuessedAddress(city: city, precise: false);
    } catch (_) {
      return null;
    }
  }

  static String? _first(Map<String, dynamic> m, List<String> keys) {
    for (final k in keys) {
      final v = m[k]?.toString();
      if (v != null && v.isNotEmpty) return v;
    }
    return null;
  }
}
