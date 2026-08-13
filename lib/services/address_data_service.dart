import 'dart:convert';

import 'package:dio/dio.dart';

/// Một đơn vị hành chính: tỉnh, quận/huyện hoặc phường/xã.
class AdminUnit {
  final int code;
  final String name;

  const AdminUnit({required this.code, required this.name});

  /// Toàn bộ tên, bỏ dấu, hạ chữ thường.
  String get fullKey => removeDiacritics(name);

  /// Tên lõi: đã cắt tiền tố hành chính ("Tỉnh", "Thành phố", "Quận"...).
  ///
  /// Bắt buộc phải cắt, nếu không thì gõ "h" sẽ khớp toàn bộ 63 tỉnh —
  /// vì chữ "tỉnh" và "thành phố" đều chứa chữ h.
  String get searchKey {
    var s = fullKey;
    for (final p in const [
      'thanh pho ',
      'tinh ',
      'quan ',
      'huyen ',
      'thi xa ',
      'thi tran ',
      'phuong ',
      'xa ',
    ]) {
      if (s.startsWith(p)) return s.substring(p.length).trim();
    }
    return s;
  }
}

/// Bỏ dấu tiếng Việt để "ha noi" tìm được "Hà Nội".
/// Dart không có sẵn hàm chuẩn hoá này nên phải tự ánh xạ.
String removeDiacritics(String input) {
  const from = 'àáạảãâầấậẩẫăằắặẳẵ'
      'èéẹẻẽêềếệểễ'
      'ìíịỉĩ'
      'òóọỏõôồốộổỗơờớợởỡ'
      'ùúụủũưừứựửữ'
      'ỳýỵỷỹ'
      'đ';
  const to = 'aaaaaaaaaaaaaaaaa'
      'eeeeeeeeeee'
      'iiiii'
      'ooooooooooooooooo'
      'uuuuuuuuuuu'
      'yyyyy'
      'd';

  final buffer = StringBuffer();
  for (final ch in input.toLowerCase().runes) {
    final c = String.fromCharCode(ch);
    final i = from.indexOf(c);
    buffer.write(i >= 0 ? to[i] : c);
  }
  return buffer.toString();
}

/// Lấy danh sách tỉnh / quận huyện / phường xã của Việt Nam.
///
/// Dùng provinces.open-api.vn (miễn phí, không cần khoá).
/// Bản v1 giữ đủ 3 cấp Tỉnh - Quận/Huyện - Phường/Xã, khớp với 3 ô trong form.
///
/// Kết quả được nhớ trong bộ nhớ: mở lại bộ chọn trong cùng phiên không gọi
/// mạng lần nữa, thao tác chọn địa chỉ vì thế mượt hơn nhiều.
class AddressDataService {
  static const _base = 'https://provinces.open-api.vn/api';

  final _dio = Dio(BaseOptions(
    connectTimeout: const Duration(seconds: 15),
    receiveTimeout: const Duration(seconds: 20),
    // API trả 302 sang địa chỉ chuẩn, không bám theo là nhận về trang HTML
    followRedirects: true,
    maxRedirects: 3,
  ));

  static List<AdminUnit>? _provinces;
  static final Map<int, List<AdminUnit>> _districts = {};
  static final Map<int, List<AdminUnit>> _wards = {};

  List<dynamic> _asList(dynamic data) {
    final parsed = data is String ? jsonDecode(data) : data;
    return parsed as List<dynamic>;
  }

  Map<String, dynamic> _asMap(dynamic data) {
    final parsed = data is String ? jsonDecode(data) : data;
    return parsed as Map<String, dynamic>;
  }

  List<AdminUnit> _map(List<dynamic> raw) => raw
      .map((e) => AdminUnit(
            code: (e['code'] as num).toInt(),
            name: e['name'] as String,
          ))
      .toList();

  /// 63 tỉnh/thành.
  Future<List<AdminUnit>> getProvinces() async {
    if (_provinces != null) return _provinces!;
    final res = await _dio.get('$_base/?depth=1');
    _provinces = _map(_asList(res.data));
    return _provinces!;
  }

  /// Quận/huyện của một tỉnh.
  Future<List<AdminUnit>> getDistricts(int provinceCode) async {
    final cached = _districts[provinceCode];
    if (cached != null) return cached;
    final res = await _dio.get('$_base/p/$provinceCode?depth=2');
    final list = _map(_asMap(res.data)['districts'] as List<dynamic>);
    _districts[provinceCode] = list;
    return list;
  }

  /// Phường/xã của một quận/huyện.
  Future<List<AdminUnit>> getWards(int districtCode) async {
    final cached = _wards[districtCode];
    if (cached != null) return cached;
    final res = await _dio.get('$_base/d/$districtCode?depth=2');
    final list = _map(_asMap(res.data)['wards'] as List<dynamic>);
    _wards[districtCode] = list;
    return list;
  }
}
