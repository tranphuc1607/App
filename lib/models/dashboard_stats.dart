/// Model số liệu thống kê cho Dashboard Admin.
/// Khớp với DashboardStats.java ở backend (GET /admin/dashboard).
class DashboardStats {
  final int totalOrders;
  final int pendingOrders;
  final int deliveringOrders;
  final int deliveredOrders;
  final int cancelledOrders;
  final double totalRevenue;
  final int totalUsers;

  /// Doanh thu theo tháng, key dạng "YYYY-MM".
  final Map<String, double> monthlyRevenue;

  const DashboardStats({
    required this.totalOrders,
    required this.pendingOrders,
    required this.deliveringOrders,
    required this.deliveredOrders,
    required this.cancelledOrders,
    required this.totalRevenue,
    required this.totalUsers,
    required this.monthlyRevenue,
  });

  /// Số đơn đang chờ xử lý ở khâu pha chế (không nằm trong 4 nhóm kia).
  int get otherOrders {
    final counted =
        pendingOrders + deliveringOrders + deliveredOrders + cancelledOrders;
    final rest = totalOrders - counted;
    return rest > 0 ? rest : 0;
  }

  factory DashboardStats.fromJson(Map<String, dynamic> json) {
    final raw = json['monthlyRevenue'] as Map<String, dynamic>? ?? {};
    return DashboardStats(
      totalOrders: (json['totalOrders'] as num?)?.toInt() ?? 0,
      pendingOrders: (json['pendingOrders'] as num?)?.toInt() ?? 0,
      deliveringOrders: (json['deliveringOrders'] as num?)?.toInt() ?? 0,
      deliveredOrders: (json['deliveredOrders'] as num?)?.toInt() ?? 0,
      cancelledOrders: (json['cancelledOrders'] as num?)?.toInt() ?? 0,
      totalRevenue: (json['totalRevenue'] as num?)?.toDouble() ?? 0,
      totalUsers: (json['totalUsers'] as num?)?.toInt() ?? 0,
      monthlyRevenue: raw.map(
        (k, v) => MapEntry(k, (v as num?)?.toDouble() ?? 0),
      ),
    );
  }
}
