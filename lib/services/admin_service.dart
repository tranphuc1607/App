import '../models/dashboard_stats.dart';
import '../models/user_model.dart';
import '../models/order_model.dart';
import '../models/category_model.dart';
import '../models/product_model.dart';
import 'api_client.dart';

/// Service gọi các API chỉ ADMIN dùng được.
/// Backend chặn bằng @PreAuthorize("hasRole('ADMIN')"), user thường sẽ nhận 403.
class AdminService {
  final _dio = ApiClient().dio;

  /// Định dạng ngày yyyy-MM-dd cho query param.
  /// Không dùng toIso8601String() vì nó kèm cả giờ và có thể lệch múi giờ,
  /// làm server hiểu sang ngày khác.
  static String _ymd(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  // ============== THỐNG KÊ ==============

  /// GET /admin/dashboard
  Future<DashboardStats> getDashboard() async {
    final res = await _dio.get('/admin/dashboard');
    return DashboardStats.fromJson(res.data['data'] as Map<String, dynamic>);
  }

  // ============== NGƯỜI DÙNG ==============

  /// GET /admin/users
  Future<List<UserModel>> getUsers() async {
    final res = await _dio.get('/admin/users');
    final list = res.data['data'] as List<dynamic>;
    return list
        .map((e) => UserModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// DELETE /admin/users/{id} — backend vô hiệu hoá (enabled=false), không xoá thật.
  Future<void> disableUser(int userId) async {
    await _dio.delete('/admin/users/$userId');
  }

  // ============== ĐƠN HÀNG ==============

  /// GET /orders/admin — tất cả đơn, lọc theo trạng thái và/hoặc một ngày.
  /// status null = mọi trạng thái, date null = mọi ngày.
  /// Lọc ngày phải do server làm, nếu lọc trong app thì chỉ lọc được các đơn
  /// đã tải về ở trang hiện tại.
  Future<List<Order>> getAllOrders({
    String? status,
    DateTime? date,
    DateTime? from,
    DateTime? to,
    int page = 0,
    int size = 50,
  }) async {
    final res = await _dio.get('/orders/admin', queryParameters: {
      if (status != null && status.isNotEmpty) 'status': status,
      // date lọc đúng một ngày; from/to lọc một khoảng.
      // Gửi date thì server bỏ qua from/to.
      if (date != null) 'date': _ymd(date),
      if (date == null && from != null) 'from': _ymd(from),
      if (date == null && to != null) 'to': _ymd(to),
      'page': page,
      'size': size,
    });
    final data = res.data['data'] as Map<String, dynamic>;
    final list = data['content'] as List<dynamic>? ?? [];
    return list.map((e) => Order.fromJson(e as Map<String, dynamic>)).toList();
  }

  /// PUT /orders/admin/{id}/status
  /// status thuộc: PENDING, CONFIRMED, PREPARING, DELIVERING, DELIVERED, CANCELLED
  Future<Order> updateOrderStatus(int orderId, String status) async {
    final res = await _dio.put('/orders/admin/$orderId/status', data: {
      'status': status,
    });
    return Order.fromJson(res.data['data'] as Map<String, dynamic>);
  }

  // ============== DANH MỤC ==============

  /// GET /categories?all=true — lấy cả danh mục đang ẩn (khách chỉ thấy active).
  Future<List<Category>> getAllCategories() async {
    final res = await _dio.get('/categories', queryParameters: {'all': true});
    final list = res.data['data'] as List<dynamic>;
    return list
        .map((e) => Category.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// POST /categories
  Future<Category> createCategory({
    required String name,
    String? description,
  }) async {
    final res = await _dio.post('/categories', data: {
      'name': name,
      'description': description,
    });
    return Category.fromJson(res.data['data'] as Map<String, dynamic>);
  }

  /// PUT /categories/{id}
  Future<Category> updateCategory({
    required int id,
    required String name,
    String? description,
    bool? active,
  }) async {
    final res = await _dio.put('/categories/$id', data: {
      'name': name,
      'description': description,
      if (active != null) 'active': active,
    });
    return Category.fromJson(res.data['data'] as Map<String, dynamic>);
  }

  /// DELETE /categories/{id} — backend từ chối nếu danh mục còn sản phẩm.
  Future<void> deleteCategory(int id) async {
    await _dio.delete('/categories/$id');
  }

  // ============== SẢN PHẨM ==============

  /// POST /products
  /// sizes: [{'sizeName': 'M', 'price': 30000}, ...]
  Future<Product> createProduct({
    required int categoryId,
    required String name,
    String? description,
    String? imageUrl,
    required List<Map<String, dynamic>> sizes,
    List<int>? toppingIds,
  }) async {
    final res = await _dio.post('/products', data: {
      'categoryId': categoryId,
      'name': name,
      'description': description,
      'imageUrl': imageUrl,
      'sizes': sizes,
      'toppingIds': toppingIds ?? [],
    });
    return Product.fromJson(res.data['data'] as Map<String, dynamic>);
  }

  /// PUT /products/{id}
  Future<Product> updateProduct({
    required int id,
    required int categoryId,
    required String name,
    String? description,
    String? imageUrl,
    bool? active,
    required List<Map<String, dynamic>> sizes,
    List<int>? toppingIds,
  }) async {
    final res = await _dio.put('/products/$id', data: {
      'categoryId': categoryId,
      'name': name,
      'description': description,
      'imageUrl': imageUrl,
      if (active != null) 'active': active,
      'sizes': sizes,
      'toppingIds': toppingIds ?? [],
    });
    return Product.fromJson(res.data['data'] as Map<String, dynamic>);
  }

  /// DELETE /products/{id} — soft delete, backend chỉ đặt active=false.
  Future<void> hideProduct(int id) async {
    await _dio.delete('/products/$id');
  }

  /// GET /products/{id} — cần gọi để lấy danh sách size khi mở form sửa
  /// (API danh sách không trả sizes).
  Future<Product> getProductDetail(int id) async {
    final res = await _dio.get('/products/$id');
    return Product.fromJson(res.data['data'] as Map<String, dynamic>);
  }

  /// GET /products — danh sách cho trang quản lý.
  Future<List<Product>> getProducts({int page = 0, int size = 100}) async {
    final res = await _dio.get('/products', queryParameters: {
      'page': page,
      'size': size,
    });
    final data = res.data['data'] as Map<String, dynamic>;
    final list = data['content'] as List<dynamic>? ?? [];
    return list.map((e) => Product.fromJson(e as Map<String, dynamic>)).toList();
  }
}
