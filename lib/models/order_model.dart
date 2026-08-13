/// Các trạng thái đơn hàng khớp với backend enum OrderStatus
enum OrderStatus {
  pending,
  confirmed,
  preparing,
  delivering,
  delivered,
  cancelled;

  static OrderStatus fromString(String s) {
    switch (s.toUpperCase()) {
      case 'PENDING': return OrderStatus.pending;
      case 'CONFIRMED': return OrderStatus.confirmed;
      case 'PREPARING': return OrderStatus.preparing;
      case 'DELIVERING': return OrderStatus.delivering;
      case 'DELIVERED': return OrderStatus.delivered;
      case 'CANCELLED': return OrderStatus.cancelled;
      default: return OrderStatus.pending;
    }
  }

  String get label {
    switch (this) {
      case OrderStatus.pending: return 'Chờ xác nhận';
      case OrderStatus.confirmed: return 'Đã xác nhận';
      case OrderStatus.preparing: return 'Đang pha chế';
      case OrderStatus.delivering: return 'Đang giao hàng';
      case OrderStatus.delivered: return 'Đã giao thành công';
      case OrderStatus.cancelled: return 'Đã hủy';
    }
  }

  /// Màu hiển thị badge trạng thái
  int get colorValue {
    switch (this) {
      case OrderStatus.pending: return 0xFFFB8C00;    // Cam
      case OrderStatus.confirmed: return 0xFF1976D2;  // Xanh dương
      case OrderStatus.preparing: return 0xFF7B1FA2;  // Tím
      case OrderStatus.delivering: return 0xFF00897B; // Xanh lam
      case OrderStatus.delivered: return 0xFF43A047;  // Xanh lá
      case OrderStatus.cancelled: return 0xFFE53935;  // Đỏ
    }
  }

  /// User chỉ được hủy khi đang PENDING
  bool get canCancel => this == OrderStatus.pending;
}

/// Model OrderItem - 1 dòng trong đơn hàng
class OrderItem {
  final int id;
  final int? productId;
  final String productName;
  final String? productImageUrl;
  final String sizeName;
  final String? toppingName;
  final double unitPrice;
  final int quantity;
  final double subtotal;

  const OrderItem({
    required this.id,
    this.productId,
    required this.productName,
    this.productImageUrl,
    required this.sizeName,
    this.toppingName,
    required this.unitPrice,
    required this.quantity,
    required this.subtotal,
  });

  factory OrderItem.fromJson(Map<String, dynamic> json) {
    return OrderItem(
      id: json['id'] as int,
      productId: json['productId'] as int?,
      productName: json['productName'] as String,
      productImageUrl: json['productImageUrl'] as String?,
      sizeName: json['sizeName'] as String,
      toppingName: json['toppingName'] as String?,
      unitPrice: (json['unitPrice'] as num).toDouble(),
      quantity: json['quantity'] as int,
      subtotal: (json['subtotal'] as num).toDouble(),
    );
  }
}

/// Model Order - đơn hàng
class Order {
  final int id;
  final int userId;
  final String userFullName;
  final double totalAmount;
  final OrderStatus status;
  final String statusLabel;
  final String paymentMethod;
  final String paymentMethodLabel;
  final String deliveryAddress;
  final String recipientName;
  final String recipientPhone;
  final String? note;
  final String? createdAt;
  final List<OrderItem> items;

  const Order({
    required this.id,
    required this.userId,
    required this.userFullName,
    required this.totalAmount,
    required this.status,
    required this.statusLabel,
    required this.paymentMethod,
    required this.paymentMethodLabel,
    required this.deliveryAddress,
    required this.recipientName,
    required this.recipientPhone,
    this.note,
    this.createdAt,
    required this.items,
  });

  factory Order.fromJson(Map<String, dynamic> json) {
    return Order(
      id: json['id'] as int,
      userId: json['userId'] as int,
      userFullName: json['userFullName'] as String? ?? '',
      totalAmount: (json['totalAmount'] as num).toDouble(),
      status: OrderStatus.fromString(json['status'] as String? ?? 'PENDING'),
      statusLabel: json['statusLabel'] as String? ?? '',
      paymentMethod: json['paymentMethod'] as String? ?? 'COD',
      paymentMethodLabel: json['paymentMethodLabel'] as String? ?? '',
      deliveryAddress: json['deliveryAddress'] as String? ?? '',
      recipientName: json['recipientName'] as String? ?? '',
      recipientPhone: json['recipientPhone'] as String? ?? '',
      note: json['note'] as String?,
      createdAt: json['createdAt'] as String?,
      items: (json['items'] as List<dynamic>? ?? [])
          .map((e) => OrderItem.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}
