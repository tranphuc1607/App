import 'package:flutter/material.dart';
import '../models/cart_model.dart';
import '../services/cart_service.dart';
import '../services/api_client.dart';

/// Provider quản lý giỏ hàng.
/// CartProvider được đặt ở root app để CartIcon trên AppBar cập nhật realtime.
class CartProvider extends ChangeNotifier {
  final _cartService = CartService();

  Cart? _cart;
  bool _isLoading = false;
  String? _errorMessage;

  Cart? get cart => _cart;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  /// Số lượng sản phẩm trong giỏ (hiển thị badge)
  int get itemCount => _cart?.totalItems ?? 0;

  /// Tổng tiền giỏ hàng
  double get totalAmount => _cart?.totalAmount ?? 0;

  /// Danh sách items
  List<CartItem> get items => _cart?.items ?? [];

  /// Tải giỏ hàng từ server
  Future<void> loadCart() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      _cart = await _cartService.getCart();
    } catch (e) {
      _errorMessage = getErrorMessage(e);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Thêm sản phẩm vào giỏ
  Future<bool> addToCart({
    required int productId,
    required int productSizeId,
    int? toppingId,
    required int quantity,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      _cart = await _cartService.addToCart(
        productId: productId,
        productSizeId: productSizeId,
        toppingId: toppingId,
        quantity: quantity,
      );
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = getErrorMessage(e);
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  /// Cập nhật số lượng item
  Future<void> updateItem(int itemId, int quantity) async {
    try {
      _cart = await _cartService.updateCartItem(itemId, quantity);
      notifyListeners();
    } catch (e) {
      _errorMessage = getErrorMessage(e);
      notifyListeners();
    }
  }

  /// Xóa item khỏi giỏ
  Future<void> removeItem(int itemId) async {
    try {
      _cart = await _cartService.removeCartItem(itemId);
      notifyListeners();
    } catch (e) {
      _errorMessage = getErrorMessage(e);
      notifyListeners();
    }
  }

  /// Xóa giỏ hàng local (sau khi đặt hàng thành công)
  void clearLocalCart() {
    _cart = null;
    notifyListeners();
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }
}
