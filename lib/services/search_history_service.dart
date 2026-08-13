import 'package:shared_preferences/shared_preferences.dart';
import '../utils/constants.dart';

/// Lưu lịch sử từ khoá tìm kiếm ngay trên máy (SharedPreferences).
/// Không gửi lên server - đây là dữ liệu riêng của từng thiết bị.
class SearchHistoryService {
  /// Giữ tối đa ngần này từ khoá, cũ nhất bị đẩy ra.
  static const int maxItems = 8;

  Future<List<String>> load() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList(AppConstants.searchHistoryKey) ?? [];
  }

  /// Thêm từ khoá vào đầu danh sách.
  /// Từ khoá trùng (không phân biệt hoa thường) được dời lên đầu thay vì nhân đôi.
  Future<List<String>> add(String keyword) async {
    final kw = keyword.trim();
    if (kw.isEmpty) return load();

    final prefs = await SharedPreferences.getInstance();
    final current = prefs.getStringList(AppConstants.searchHistoryKey) ?? [];

    current.removeWhere((e) => e.toLowerCase() == kw.toLowerCase());
    current.insert(0, kw);

    final trimmed = current.take(maxItems).toList();
    await prefs.setStringList(AppConstants.searchHistoryKey, trimmed);
    return trimmed;
  }

  Future<List<String>> remove(String keyword) async {
    final prefs = await SharedPreferences.getInstance();
    final current = prefs.getStringList(AppConstants.searchHistoryKey) ?? [];
    current.removeWhere((e) => e.toLowerCase() == keyword.toLowerCase());
    await prefs.setStringList(AppConstants.searchHistoryKey, current);
    return current;
  }

  Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(AppConstants.searchHistoryKey);
  }
}
