import 'package:flutter/material.dart';
import '../models/dashboard_stats.dart';
import '../models/user_model.dart';
import '../models/order_model.dart';
import '../models/category_model.dart';
import '../models/product_model.dart';
import '../services/admin_service.dart';
import '../services/api_client.dart';

/// Provider cho khu vực quản trị. Chỉ dùng khi user đăng nhập có role ADMIN.
class AdminProvider extends ChangeNotifier {
  final _service = AdminService();

  DashboardStats? _stats;
  List<Order> _orders = [];
  List<UserModel> _users = [];
  List<Category> _categories = [];
  List<Product> _products = [];

  bool _isLoading = false;
  String? _errorMessage;

  /// Trạng thái đang lọc ở trang quản lý đơn (null = tất cả).
  String? _orderFilter;

  /// Ngày đang xem ở trang quản lý đơn. Mặc định là hôm nay.
  /// Chỉ dùng khi KHÔNG ở chế độ khoảng thời gian.
  DateTime _orderDate = _todayOnly();

  /// Khoảng thời gian tự chọn. Khác null nghĩa là đang lọc theo khoảng,
  /// lúc đó _orderDate bị bỏ qua.
  DateTime? _rangeFrom;
  DateTime? _rangeTo;

  static DateTime _todayOnly() {
    final n = DateTime.now();
    return DateTime(n.year, n.month, n.day);
  }

  static DateTime _dayOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  DashboardStats? get stats => _stats;
  List<Order> get orders => _orders;
  List<UserModel> get users => _users;
  List<Category> get categories => _categories;
  List<Product> get products => _products;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  String? get orderFilter => _orderFilter;
  DateTime get orderDate => _orderDate;
  DateTime? get rangeFrom => _rangeFrom;
  DateTime? get rangeTo => _rangeTo;

  /// Đang lọc theo khoảng thời gian thay vì một ngày.
  bool get isRangeMode => _rangeFrom != null || _rangeTo != null;

  /// Đang xem hôm nay? Dùng để khoá nút tiến tới ngày sau.
  /// Ở chế độ khoảng thì không áp dụng.
  bool get isViewingToday =>
      !isRangeMode && _isSameDay(_orderDate, _todayOnly());

  static bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  /// Danh mục đang hoạt động - dùng cho dropdown khi thêm/sửa sản phẩm.
  List<Category> get activeCategories =>
      _categories.where((c) => c.active).toList();

  void _begin() {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
  }

  void _end() {
    _isLoading = false;
    notifyListeners();
  }

  // =============== DASHBOARD ===============

  Future<void> loadDashboard() async {
    _begin();
    try {
      _stats = await _service.getDashboard();
    } catch (e) {
      _errorMessage = getErrorMessage(e);
    } finally {
      _end();
    }
  }

  // =============== ĐƠN HÀNG ===============

  /// Tải đơn theo trạng thái và thời gian đang chọn.
  /// Truyền date để đổi sang xem một ngày; không truyền thì giữ nguyên
  /// bộ lọc thời gian hiện tại (một ngày hoặc một khoảng).
  Future<void> loadOrders({String? status, DateTime? date}) async {
    _orderFilter = status;
    if (date != null) {
      _orderDate = _dayOnly(date);
      // Chọn một ngày cụ thể thì thoát chế độ khoảng
      _rangeFrom = null;
      _rangeTo = null;
    }
    _begin();
    try {
      _orders = await _service.getAllOrders(
        status: status,
        date: isRangeMode ? null : _orderDate,
        from: _rangeFrom,
        to: _rangeTo,
      );
    } catch (e) {
      _errorMessage = getErrorMessage(e);
    } finally {
      _end();
    }
  }

  /// Lọc theo một khoảng ngày tự chọn (bao gồm cả hai đầu).
  Future<void> setDateRange(DateTime from, DateTime to) async {
    _rangeFrom = _dayOnly(from);
    _rangeTo = _dayOnly(to);
    await loadOrders(status: _orderFilter);
  }

  /// Bỏ lọc khoảng, quay về xem hôm nay.
  Future<void> clearRange() => loadOrders(status: _orderFilter, date: _todayOnly());

  /// Lùi một ngày.
  Future<void> previousDay() =>
      loadOrders(status: _orderFilter, date: _orderDate.subtract(const Duration(days: 1)));

  /// Tiến một ngày, nhưng không vượt quá hôm nay.
  Future<void> nextDay() async {
    if (isViewingToday) return;
    final next = _orderDate.add(const Duration(days: 1));
    final today = _todayOnly();
    await loadOrders(
      status: _orderFilter,
      date: next.isAfter(today) ? today : next,
    );
  }

  Future<void> goToToday() => loadOrders(status: _orderFilter, date: _todayOnly());

  /// Đổi trạng thái đơn. Trả về true nếu thành công.
  /// Backend từ chối nếu đơn đã CANCELLED.
  Future<bool> changeOrderStatus(int orderId, String status) async {
    _errorMessage = null;
    try {
      final updated = await _service.updateOrderStatus(orderId, status);
      final i = _orders.indexWhere((o) => o.id == orderId);
      if (i != -1) _orders[i] = updated;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = getErrorMessage(e);
      notifyListeners();
      return false;
    }
  }

  // =============== NGƯỜI DÙNG ===============

  Future<void> loadUsers() async {
    _begin();
    try {
      _users = await _service.getUsers();
    } catch (e) {
      _errorMessage = getErrorMessage(e);
    } finally {
      _end();
    }
  }

  Future<bool> disableUser(int userId) async {
    _errorMessage = null;
    try {
      await _service.disableUser(userId);
      await loadUsers();
      return true;
    } catch (e) {
      _errorMessage = getErrorMessage(e);
      notifyListeners();
      return false;
    }
  }

  // =============== DANH MỤC & SẢN PHẨM ===============

  Future<void> loadCatalog() async {
    _begin();
    try {
      _categories = await _service.getAllCategories();
      _products = await _service.getProducts();
    } catch (e) {
      _errorMessage = getErrorMessage(e);
    } finally {
      _end();
    }
  }

  Future<bool> saveCategory({
    int? id,
    required String name,
    String? description,
    bool? active,
  }) async {
    _errorMessage = null;
    try {
      if (id == null) {
        await _service.createCategory(name: name, description: description);
      } else {
        await _service.updateCategory(
          id: id,
          name: name,
          description: description,
          active: active,
        );
      }
      await loadCatalog();
      return true;
    } catch (e) {
      _errorMessage = getErrorMessage(e);
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteCategory(int id) async {
    _errorMessage = null;
    try {
      await _service.deleteCategory(id);
      await loadCatalog();
      return true;
    } catch (e) {
      _errorMessage = getErrorMessage(e);
      notifyListeners();
      return false;
    }
  }

  Future<bool> saveProduct({
    int? id,
    required int categoryId,
    required String name,
    String? description,
    String? imageUrl,
    required List<Map<String, dynamic>> sizes,
    bool? active,
  }) async {
    _errorMessage = null;
    try {
      if (id == null) {
        await _service.createProduct(
          categoryId: categoryId,
          name: name,
          description: description,
          imageUrl: imageUrl,
          sizes: sizes,
        );
      } else {
        await _service.updateProduct(
          id: id,
          categoryId: categoryId,
          name: name,
          description: description,
          imageUrl: imageUrl,
          active: active,
          sizes: sizes,
        );
      }
      await loadCatalog();
      return true;
    } catch (e) {
      _errorMessage = getErrorMessage(e);
      notifyListeners();
      return false;
    }
  }

  Future<bool> hideProduct(int id) async {
    _errorMessage = null;
    try {
      await _service.hideProduct(id);
      await loadCatalog();
      return true;
    } catch (e) {
      _errorMessage = getErrorMessage(e);
      notifyListeners();
      return false;
    }
  }

  /// Lấy chi tiết sản phẩm (kèm sizes) để mở form sửa.
  Future<Product?> fetchProductDetail(int id) async {
    _errorMessage = null;
    try {
      return await _service.getProductDetail(id);
    } catch (e) {
      _errorMessage = getErrorMessage(e);
      notifyListeners();
      return null;
    }
  }
}
