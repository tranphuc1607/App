import 'package:flutter/material.dart';
import '../models/order_model.dart';
import '../models/address_model.dart';
import '../services/order_service.dart';
import '../services/api_client.dart';

/// Provider quản lý đơn hàng và địa chỉ giao hàng.
class OrderProvider extends ChangeNotifier {
  final _orderService = OrderService();

  List<Order> _orders = [];
  List<Address> _addresses = [];
  Order? _currentOrder;
  bool _isLoading = false;
  String? _errorMessage;

  List<Order> get orders => _orders;
  List<Address> get addresses => _addresses;
  Order? get currentOrder => _currentOrder;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  /// Địa chỉ mặc định
  Address? get defaultAddress {
    try {
      return _addresses.firstWhere((a) => a.isDefault);
    } catch (_) {
      return _addresses.isNotEmpty ? _addresses.first : null;
    }
  }

  // =============== ADDRESS ===============

  /// Tải danh sách địa chỉ
  Future<void> loadAddresses() async {
    _isLoading = true;
    notifyListeners();
    try {
      _addresses = await _orderService.getAddresses();
    } catch (e) {
      _errorMessage = getErrorMessage(e);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Thêm địa chỉ mới
  Future<bool> addAddress(Map<String, dynamic> body) async {
    try {
      final newAddr = await _orderService.addAddress(body);
      _addresses.insert(0, newAddr);
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = getErrorMessage(e);
      notifyListeners();
      return false;
    }
  }

  /// Đặt địa chỉ mặc định
  Future<void> setDefaultAddress(int addressId) async {
    try {
      await _orderService.setDefaultAddress(addressId);
      await loadAddresses(); // Reload để cập nhật isDefault
    } catch (e) {
      _errorMessage = getErrorMessage(e);
      notifyListeners();
    }
  }

  /// Xóa địa chỉ
  Future<void> deleteAddress(int addressId) async {
    try {
      await _orderService.deleteAddress(addressId);
      _addresses.removeWhere((a) => a.id == addressId);
      notifyListeners();
    } catch (e) {
      _errorMessage = getErrorMessage(e);
      notifyListeners();
    }
  }

  // =============== ORDER ===============

  /// Tải lịch sử đơn hàng
  Future<void> loadOrders() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      _orders = await _orderService.getMyOrders();
    } catch (e) {
      _errorMessage = getErrorMessage(e);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Tải chi tiết 1 đơn hàng
  Future<void> loadOrderDetail(int orderId) async {
    _isLoading = true;
    notifyListeners();
    try {
      _currentOrder = await _orderService.getOrderById(orderId);
    } catch (e) {
      _errorMessage = getErrorMessage(e);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Đặt hàng
  Future<Order?> createOrder({
    required int addressId,
    required String paymentMethod,
    String? note,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final order = await _orderService.createOrder(
        addressId: addressId,
        paymentMethod: paymentMethod,
        note: note,
      );
      _orders.insert(0, order); // Thêm vào đầu danh sách
      _currentOrder = order;
      _isLoading = false;
      notifyListeners();
      return order;
    } catch (e) {
      _errorMessage = getErrorMessage(e);
      _isLoading = false;
      notifyListeners();
      return null;
    }
  }

  /// Hủy đơn hàng
  Future<bool> cancelOrder(int orderId) async {
    try {
      final updated = await _orderService.cancelOrder(orderId);
      // Cập nhật order trong list
      final idx = _orders.indexWhere((o) => o.id == orderId);
      if (idx >= 0) _orders[idx] = updated;
      if (_currentOrder?.id == orderId) _currentOrder = updated;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = getErrorMessage(e);
      notifyListeners();
      return false;
    }
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }
}
