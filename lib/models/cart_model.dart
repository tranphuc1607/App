/// Model CartItem - 1 dòng trong giỏ hàng
class CartItem {
  final int id;
  final int productId;
  final String productName;
  final String? productImageUrl;
  final int productSizeId;
  final String sizeName;
  final int? toppingId;
  final String? toppingName;
  final double unitPrice;
  int quantity;
  final double subtotal;

  CartItem({
    required this.id,
    required this.productId,
    required this.productName,
    this.productImageUrl,
    required this.productSizeId,
    required this.sizeName,
    this.toppingId,
    this.toppingName,
    required this.unitPrice,
    required this.quantity,
    required this.subtotal,
  });

  factory CartItem.fromJson(Map<String, dynamic> json) {
    return CartItem(
      id: json['id'] as int,
      productId: json['productId'] as int,
      productName: json['productName'] as String,
      productImageUrl: json['productImageUrl'] as String?,
      productSizeId: json['productSizeId'] as int,
      sizeName: json['sizeName'] as String,
      toppingId: json['toppingId'] as int?,
      toppingName: json['toppingName'] as String?,
      unitPrice: (json['unitPrice'] as num).toDouble(),
      quantity: json['quantity'] as int,
      subtotal: (json['subtotal'] as num).toDouble(),
    );
  }
}

/// Model Cart - giỏ hàng đầy đủ
class Cart {
  final int id;
  final List<CartItem> items;
  final double totalAmount;
  final int totalItems;

  const Cart({
    required this.id,
    required this.items,
    required this.totalAmount,
    required this.totalItems,
  });

  factory Cart.fromJson(Map<String, dynamic> json) {
    return Cart(
      id: json['id'] as int,
      items: (json['items'] as List<dynamic>? ?? [])
          .map((e) => CartItem.fromJson(e as Map<String, dynamic>))
          .toList(),
      totalAmount: (json['totalAmount'] as num?)?.toDouble() ?? 0,
      totalItems: json['totalItems'] as int? ?? 0,
    );
  }
}
