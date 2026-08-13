import '../models/order_model.dart';
import '../models/address_model.dart';
import 'api_client.dart';

/// Service gọi API đơn hàng và địa chỉ
class OrderService {
  final _dio = ApiClient().dio;

  // ============== ADDRESS ==============

  /// GET /addresses - Lấy danh sách địa chỉ của user
  Future<List<Address>> getAddresses() async {
    final response = await _dio.get('/addresses');
    final List<dynamic> data = response.data['data'] as List<dynamic>;
    return data.map((e) => Address.fromJson(e as Map<String, dynamic>)).toList();
  }

  /// POST /addresses - Thêm địa chỉ mới
  Future<Address> addAddress(Map<String, dynamic> body) async {
    final response = await _dio.post('/addresses', data: body);
    return Address.fromJson(response.data['data'] as Map<String, dynamic>);
  }

  /// PUT /addresses/{id}/default - Đặt làm mặc định
  Future<Address> setDefaultAddress(int addressId) async {
    final response = await _dio.put('/addresses/$addressId/default');
    return Address.fromJson(response.data['data'] as Map<String, dynamic>);
  }

  /// DELETE /addresses/{id} - Xóa địa chỉ
  Future<void> deleteAddress(int addressId) async {
    await _dio.delete('/addresses/$addressId');
  }

  // ============== ORDER ==============

  /// POST /orders - Đặt hàng
  Future<Order> createOrder({
    required int addressId,
    required String paymentMethod, // 'COD' hoặc 'MOMO'
    String? note,
  }) async {
    final response = await _dio.post('/orders', data: {
      'addressId': addressId,
      'paymentMethod': paymentMethod,
      'note': note,
    });
    return Order.fromJson(response.data['data'] as Map<String, dynamic>);
  }

  /// GET /orders/my - Lịch sử đơn hàng
  Future<List<Order>> getMyOrders() async {
    final response = await _dio.get('/orders/my');
    final List<dynamic> data = response.data['data'] as List<dynamic>;
    return data.map((e) => Order.fromJson(e as Map<String, dynamic>)).toList();
  }

  /// GET /orders/my/{id} - Chi tiết 1 đơn hàng
  Future<Order> getOrderById(int orderId) async {
    final response = await _dio.get('/orders/my/$orderId');
    return Order.fromJson(response.data['data'] as Map<String, dynamic>);
  }

  /// PUT /orders/{id}/cancel - Hủy đơn hàng
  Future<Order> cancelOrder(int orderId) async {
    final response = await _dio.put('/orders/$orderId/cancel');
    return Order.fromJson(response.data['data'] as Map<String, dynamic>);
  }
}
