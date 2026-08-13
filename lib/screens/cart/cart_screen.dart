import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/cart_provider.dart';
import '../../providers/auth_provider.dart';
import '../../utils/app_theme.dart';
import '../../utils/format_utils.dart';
import '../../routes/app_routes.dart';
import '../../widgets/common_widgets.dart';
import '../../models/cart_model.dart';

/// Màn hình giỏ hàng
/// Hiển thị danh sách items, tăng/giảm số lượng, xóa item, tổng tiền, nút đặt hàng
class CartScreen extends StatefulWidget {
  const CartScreen({super.key});

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  @override
  void initState() {
    super.initState();
    // Tải lại giỏ hàng khi vào tab
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final isAuth = context.read<AuthProvider>().isAuthenticated;
      if (isAuth) context.read<CartProvider>().loadCart();
    });
  }

  @override
  Widget build(BuildContext context) {
    final isAuthenticated = context.watch<AuthProvider>().isAuthenticated;

    // Chưa đăng nhập
    if (!isAuthenticated) {
      return Scaffold(
        appBar: AppBar(title: const Text('Giỏ hàng')),
        body: EmptyWidget(
          message: 'Vui lòng đăng nhập để xem giỏ hàng',
          icon: Icons.shopping_cart_outlined,
          actionLabel: 'Đăng nhập',
          onAction: () => Navigator.pushNamed(context, AppRoutes.login),
        ),
      );
    }

    final cartProvider = context.watch<CartProvider>();

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: Text('Giỏ hàng (${cartProvider.itemCount})'),
        automaticallyImplyLeading: false,
        actions: [
          // Nút xóa hết (chỉ hiện khi có item)
          if (cartProvider.items.isNotEmpty)
            TextButton(
              onPressed: () => _showClearDialog(context, cartProvider),
              child: const Text('Xóa hết', style: TextStyle(color: AppTheme.error)),
            ),
        ],
      ),
      body: cartProvider.isLoading
          ? const LoadingWidget(message: 'Đang tải giỏ hàng...')
          : cartProvider.items.isEmpty
              ? EmptyWidget(
                  message: 'Giỏ hàng đang trống\nHãy thêm đồ uống yêu thích!',
                  icon: Icons.shopping_cart_outlined,
                  actionLabel: 'Khám phá ngay',
                  onAction: () {
                    // Quay về Home tab
                  },
                )
              : _buildCartContent(cartProvider),

      // Bottom bar: tổng tiền + nút đặt hàng
      bottomNavigationBar: cartProvider.items.isNotEmpty
          ? _buildCheckoutBar(cartProvider)
          : null,
    );
  }

  Widget _buildCartContent(CartProvider cartProvider) {
    return RefreshIndicator(
      onRefresh: cartProvider.loadCart,
      color: AppTheme.primary,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
        itemCount: cartProvider.items.length,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (context, index) {
          return _CartItemCard(
            item: cartProvider.items[index],
            onIncrease: () {
              final item = cartProvider.items[index];
              cartProvider.updateItem(item.id, item.quantity + 1);
            },
            onDecrease: () {
              final item = cartProvider.items[index];
              if (item.quantity > 1) {
                cartProvider.updateItem(item.id, item.quantity - 1);
              } else {
                _confirmDelete(context, cartProvider, item.id);
              }
            },
            onDelete: () => _confirmDelete(
              context,
              cartProvider,
              cartProvider.items[index].id,
            ),
          );
        },
      ),
    );
  }

  /// Dialog xác nhận xóa 1 item
  void _confirmDelete(BuildContext context, CartProvider provider, int itemId) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Xóa khỏi giỏ hàng?'),
        content: const Text('Bạn có chắc muốn xóa sản phẩm này không?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Hủy'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.error),
            onPressed: () {
              Navigator.pop(ctx);
              provider.removeItem(itemId);
            },
            child: const Text('Xóa'),
          ),
        ],
      ),
    );
  }

  /// Dialog xác nhận xóa hết giỏ hàng
  void _showClearDialog(BuildContext context, CartProvider provider) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Xóa toàn bộ giỏ hàng?'),
        content: const Text('Tất cả sản phẩm sẽ bị xóa khỏi giỏ hàng.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Hủy'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.error),
            onPressed: () {
              Navigator.pop(ctx);
              // Xóa lần lượt tất cả
              for (final item in List.of(provider.items)) {
                provider.removeItem(item.id);
              }
            },
            child: const Text('Xóa hết'),
          ),
        ],
      ),
    );
  }

  /// Bottom bar tổng tiền + nút Đặt hàng
  Widget _buildCheckoutBar(CartProvider cartProvider) {
    return SafeArea(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: const BoxDecoration(
          color: AppTheme.surface,
          boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 8, offset: Offset(0, -2))],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Dòng tổng tiền
            Row(
              children: [
                const Text('Tổng cộng:', style: TextStyle(fontSize: 15)),
                const Spacer(),
                Text(
                  formatCurrency(cartProvider.totalAmount),
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.primary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            // Nút đặt hàng
            ElevatedButton(
              onPressed: () => Navigator.pushNamed(context, AppRoutes.checkout),
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(double.infinity, 52),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: const [
                  Icon(Icons.shopping_bag_outlined, size: 20),
                  SizedBox(width: 8),
                  Text('Đặt hàng'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Card hiển thị 1 item trong giỏ hàng
class _CartItemCard extends StatelessWidget {
  final CartItem item;
  final VoidCallback onIncrease;
  final VoidCallback onDecrease;
  final VoidCallback onDelete;

  const _CartItemCard({
    required this.item,
    required this.onIncrease,
    required this.onDecrease,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.divider),
      ),
      child: Row(
        children: [
          // Ảnh sản phẩm
          ClipRRect(
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(14),
              bottomLeft: Radius.circular(14),
            ),
            child: NetworkImageWidget(
              imageUrl: item.productImageUrl,
              width: 90,
              height: 90,
              fit: BoxFit.cover,
            ),
          ),
          // Thông tin
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Tên sản phẩm
                  Text(
                    item.productName,
                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 3),
                  // Size + Topping
                  Text(
                    item.toppingName != null
                        ? 'Size ${item.sizeName} • ${item.toppingName}'
                        : 'Size ${item.sizeName}',
                    style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      // Giá
                      Text(
                        formatCurrency(item.subtotal),
                        style: const TextStyle(
                          color: AppTheme.primary,
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                        ),
                      ),
                      const Spacer(),
                      // Điều chỉnh số lượng
                      _QuantityControl(
                        quantity: item.quantity,
                        onDecrease: onDecrease,
                        onIncrease: onIncrease,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          // Nút xóa
          Padding(
            padding: const EdgeInsets.only(right: 4),
            child: IconButton(
              icon: const Icon(Icons.delete_outline, color: AppTheme.error, size: 20),
              onPressed: onDelete,
              tooltip: 'Xóa',
            ),
          ),
        ],
      ),
    );
  }
}

/// Widget tăng/giảm số lượng nhỏ gọn
class _QuantityControl extends StatelessWidget {
  final int quantity;
  final VoidCallback onDecrease;
  final VoidCallback onIncrease;

  const _QuantityControl({
    required this.quantity,
    required this.onDecrease,
    required this.onIncrease,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.inputFill,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          GestureDetector(
            onTap: onDecrease,
            child: Container(
              padding: const EdgeInsets.all(6),
              child: const Icon(Icons.remove, size: 16),
            ),
          ),
          SizedBox(
            width: 28,
            child: Text(
              '$quantity',
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
          GestureDetector(
            onTap: onIncrease,
            child: Container(
              padding: const EdgeInsets.all(6),
              child: const Icon(Icons.add, size: 16),
            ),
          ),
        ],
      ),
    );
  }
}
