import 'package:flutter/material.dart';
import 'package:flutter_rating_bar/flutter_rating_bar.dart';
import 'package:provider/provider.dart';
import '../../providers/order_provider.dart';
import '../../utils/app_theme.dart';
import '../../utils/format_utils.dart';
import '../../widgets/common_widgets.dart';
import '../../models/order_model.dart';
import '../../services/review_service.dart';

/// Màn hình chi tiết đơn hàng
/// Hiển thị: trạng thái đơn, các sản phẩm, thông tin giao hàng, hủy đơn (nếu PENDING), đánh giá sản phẩm
class OrderDetailScreen extends StatefulWidget {
  final int orderId;
  const OrderDetailScreen({super.key, required this.orderId});

  @override
  State<OrderDetailScreen> createState() => _OrderDetailScreenState();
}

class _OrderDetailScreenState extends State<OrderDetailScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<OrderProvider>().loadOrderDetail(widget.orderId);
    });
  }

  Future<void> _cancelOrder(Order order) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hủy đơn hàng?'),
        content: const Text('Bạn có chắc muốn hủy đơn hàng này không?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Không')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.error),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hủy đơn'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    final success = await context.read<OrderProvider>().cancelOrder(order.id);
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(success ? 'Đã hủy đơn hàng' : 'Không thể hủy đơn hàng'),
        backgroundColor: success ? AppTheme.success : AppTheme.error,
      ),
    );
  }

  /// Dialog đánh giá sản phẩm
  void _showReviewDialog(OrderItem item) {
    int rating = 5;
    final commentController = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text('Đánh giá: ${item.productName}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Chọn số sao
              RatingBar.builder(
                initialRating: 5,
                minRating: 1,
                allowHalfRating: false,
                itemSize: 32,
                itemBuilder: (_, __) =>
                    const Icon(Icons.star, color: AppTheme.accent),
                onRatingUpdate: (r) => setDialogState(() => rating = r.toInt()),
              ),
              const SizedBox(height: 12),
              // Nhận xét
              TextField(
                controller: commentController,
                maxLines: 3,
                decoration: const InputDecoration(
                  hintText: 'Nhận xét của bạn...',
                  filled: true,
                  fillColor: AppTheme.inputFill,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.all(Radius.circular(10)),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Hủy'),
            ),
            ElevatedButton(
              onPressed: () async {
                Navigator.pop(ctx);
                if (item.productId == null) return;
                try {
                  await ReviewService().addReview(
                    productId: item.productId!,
                    rating: rating,
                    comment: commentController.text.trim().isEmpty
                        ? null
                        : commentController.text.trim(),
                  );
                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Cảm ơn bạn đã đánh giá!'),
                      backgroundColor: AppTheme.success,
                    ),
                  );
                } catch (e) {
                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Đánh giá thất bại. Vui lòng thử lại.'),
                      backgroundColor: AppTheme.error,
                    ),
                  );
                }
              },
              child: const Text('Gửi đánh giá'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<OrderProvider>();

    if (provider.isLoading) {
      return const Scaffold(body: LoadingWidget(message: 'Đang tải đơn hàng...'));
    }

    final order = provider.currentOrder;
    if (order == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: Text('Không tìm thấy đơn hàng')),
      );
    }

    final statusColor = Color(order.status.colorValue);

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: Text('Đơn #${order.id}'),
        actions: [
          // Nút hủy đơn (chỉ khi PENDING)
          if (order.status.canCancel)
            TextButton(
              onPressed: () => _cancelOrder(order),
              child: const Text('Hủy đơn', style: TextStyle(color: AppTheme.error)),
            ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => context.read<OrderProvider>().loadOrderDetail(widget.orderId),
        color: AppTheme.primary,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ====== Trạng thái đơn hàng ======
              _buildStatusSection(order, statusColor),
              const SizedBox(height: 14),

              // ====== Timeline trạng thái ======
              _buildStatusTimeline(order),
              const SizedBox(height: 14),

              // ====== Sản phẩm trong đơn ======
              _buildSectionCard(
                title: 'Sản phẩm đã đặt',
                icon: Icons.shopping_bag_outlined,
                child: Column(
                  children: order.items
                      .map((item) => _buildOrderItemRow(item, order))
                      .toList(),
                ),
              ),
              const SizedBox(height: 14),

              // ====== Thông tin giao hàng ======
              _buildSectionCard(
                title: 'Thông tin giao hàng',
                icon: Icons.location_on_outlined,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildInfoRow('Người nhận:', order.recipientName),
                    _buildInfoRow('Số điện thoại:', order.recipientPhone),
                    _buildInfoRow('Địa chỉ:', order.deliveryAddress),
                    if (order.note != null && order.note!.isNotEmpty)
                      _buildInfoRow('Ghi chú:', order.note!),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // ====== Thanh toán ======
              _buildSectionCard(
                title: 'Thanh toán',
                icon: Icons.payment_outlined,
                child: Column(
                  children: [
                    _buildInfoRow('Phương thức:', order.paymentMethodLabel),
                    const Divider(height: 16),
                    Row(
                      children: [
                        const Text('Tổng cộng', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                        const Spacer(),
                        Text(
                          formatCurrency(order.totalAmount),
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 20,
                            color: AppTheme.primary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  /// Card trạng thái đơn hàng nổi bật
  Widget _buildStatusSection(Order order, Color statusColor) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: statusColor.withOpacity(0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: statusColor.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: statusColor.withOpacity(0.15),
              shape: BoxShape.circle,
            ),
            child: Icon(_getStatusIcon(order.status), color: statusColor, size: 24),
          ),
          const SizedBox(width: 14),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                order.status.label,
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 17,
                  color: statusColor,
                ),
              ),
              Text(
                formatDateTime(order.createdAt),
                style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Timeline các bước trạng thái
  Widget _buildStatusTimeline(Order order) {
    final steps = [
      (OrderStatus.pending, 'Chờ xác nhận', Icons.schedule),
      (OrderStatus.confirmed, 'Đã xác nhận', Icons.check_circle_outline),
      (OrderStatus.preparing, 'Đang pha chế', Icons.coffee_maker),
      (OrderStatus.delivering, 'Đang giao hàng', Icons.delivery_dining),
      (OrderStatus.delivered, 'Đã giao thành công', Icons.check_circle),
    ];

    final currentIdx = steps.indexWhere((s) => s.$1 == order.status);
    final isCancelled = order.status == OrderStatus.cancelled;

    return Container(
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.divider),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: isCancelled
            ? Row(
                children: [
                  const Icon(Icons.cancel, color: AppTheme.error),
                  const SizedBox(width: 10),
                  const Text(
                    'Đơn hàng đã bị hủy',
                    style: TextStyle(color: AppTheme.error, fontWeight: FontWeight.w600),
                  ),
                ],
              )
            : Column(
                children: steps.asMap().entries.map((entry) {
                  final i = entry.key;
                  final step = entry.value;
                  final isDone = i <= currentIdx;
                  final stepColor = isDone ? AppTheme.primary : AppTheme.textHint;
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Column(
                        children: [
                          Icon(step.$3, color: stepColor, size: 20),
                          if (i < steps.length - 1)
                            Container(
                              width: 2,
                              height: 20,
                              color: i < currentIdx ? AppTheme.primary : AppTheme.divider,
                            ),
                        ],
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          step.$2,
                          style: TextStyle(
                            color: isDone ? AppTheme.primary : AppTheme.textHint,
                            fontWeight: isDone ? FontWeight.w600 : FontWeight.normal,
                            fontSize: 13,
                          ),
                        ),
                      ),
                      if (i == currentIdx)
                        const Icon(Icons.arrow_back, size: 14, color: AppTheme.primary),
                    ],
                  );
                }).toList(),
              ),
      ),
    );
  }

  /// Một dòng sản phẩm trong đơn hàng
  Widget _buildOrderItemRow(OrderItem item, Order order) {
    final canReview = order.status == OrderStatus.delivered;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          NetworkImageWidget(
            imageUrl: item.productImageUrl,
            width: 52,
            height: 52,
            borderRadius: BorderRadius.circular(10),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.productName,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                Text(
                  'Size ${item.sizeName}${item.toppingName != null ? ' • ${item.toppingName}' : ''} × ${item.quantity}',
                  style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12),
                ),
                if (canReview && item.productId != null)
                  TextButton.icon(
                    onPressed: () => _showReviewDialog(item),
                    icon: const Icon(Icons.star_border, size: 14),
                    label: const Text('Đánh giá', style: TextStyle(fontSize: 12)),
                    style: TextButton.styleFrom(
                      padding: EdgeInsets.zero,
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                  ),
              ],
            ),
          ),
          Text(
            formatCurrency(item.subtotal),
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionCard({
    required String title,
    required IconData icon,
    required Widget child,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
            child: Row(
              children: [
                Icon(icon, size: 18, color: AppTheme.primary),
                const SizedBox(width: 8),
                Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
              ],
            ),
          ),
          const Divider(height: 1),
          Padding(padding: const EdgeInsets.all(14), child: child),
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(label, style: const TextStyle(color: AppTheme.textSecondary)),
          ),
          Expanded(child: Text(value, style: const TextStyle(fontWeight: FontWeight.w500))),
        ],
      ),
    );
  }

  IconData _getStatusIcon(OrderStatus status) {
    switch (status) {
      case OrderStatus.pending: return Icons.schedule;
      case OrderStatus.confirmed: return Icons.check_circle_outline;
      case OrderStatus.preparing: return Icons.coffee_maker;
      case OrderStatus.delivering: return Icons.delivery_dining;
      case OrderStatus.delivered: return Icons.check_circle;
      case OrderStatus.cancelled: return Icons.cancel;
    }
  }
}
