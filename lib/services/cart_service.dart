import '../models/cart_model.dart';
import 'api_client.dart';

/// Service gọi API giỏ hàng
class CartService {
  final _dio = ApiClient().dio;

  /// GET /cart - Lấy giỏ hàng hiện tại
  Future<Cart> getCart() async {
    final response = await _dio.get('/cart');
    return Cart.fromJson(response.data['data'] as Map<String, dynamic>);
  }

  /// POST /cart/items - Thêm sản phẩm vào giỏ
  Future<Cart> addToCart({
    required int productId,
    required int productSizeId,
    int? toppingId,
    required int quantity,
  }) async {
    final body = {
      'productId': productId,
      'productSizeId': productSizeId,
      'quantity': quantity,
    };
    if (toppingId != null) body['toppingId'] = toppingId;

    final response = await _dio.post('/cart/items', data: body);
    return Cart.fromJson(response.data['data'] as Map<String, dynamic>);
  }

  /// PUT /cart/items/{itemId} - Cập nhật số lượng
  Future<Cart> updateCartItem(int itemId, int quantity) async {
    final response = await _dio.put(
      '/cart/items/$itemId',
      data: {'quantity': quantity},
    );
    return Cart.fromJson(response.data['data'] as Map<String, dynamic>);
  }

  /// DELETE /cart/items/{itemId} - Xóa 1 sản phẩm khỏi giỏ
  Future<Cart> removeCartItem(int itemId) async {
    final response = await _dio.delete('/cart/items/$itemId');
    return Cart.fromJson(response.data['data'] as Map<String, dynamic>);
  }
}
