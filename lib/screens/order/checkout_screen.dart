import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/cart_provider.dart';
import '../../providers/order_provider.dart';
import '../../utils/app_theme.dart';
import '../../utils/format_utils.dart';
import '../../routes/app_routes.dart';
import '../../widgets/common_widgets.dart';
import '../../models/address_model.dart';

/// Màn hình checkout - Đặt hàng
/// Hiển thị: chọn địa chỉ giao hàng, chọn phương thức thanh toán, ghi chú, tóm tắt đơn hàng
class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  Address? _selectedAddress;
  String _paymentMethod = 'COD'; // COD hoặc MOMO
  final _noteController = TextEditingController();
  bool _isPlacingOrder = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final orderProvider = context.read<OrderProvider>();
      await orderProvider.loadAddresses();
      // Tự chọn địa chỉ mặc định
      if (mounted && orderProvider.defaultAddress != null) {
        setState(() => _selectedAddress = orderProvider.defaultAddress);
      }
    });
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _placeOrder() async {
    if (_selectedAddress == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Vui lòng chọn địa chỉ giao hàng'),
          backgroundColor: AppTheme.warning,
        ),
      );
      return;
    }

    setState(() => _isPlacingOrder = true);

    final orderProvider = context.read<OrderProvider>();
    final cartProvider = context.read<CartProvider>();

    final order = await orderProvider.createOrder(
      addressId: _selectedAddress!.id,
      paymentMethod: _paymentMethod,
      note: _noteController.text.trim().isEmpty ? null : _noteController.text.trim(),
    );

    setState(() => _isPlacingOrder = false);

    if (!mounted) return;

    if (order != null) {
      // Xóa giỏ hàng local sau khi đặt thành công
      cartProvider.clearLocalCart();

      // Hiển thị thông báo thành công
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Row(
            children: [
              Icon(Icons.check_circle, color: Colors.white, size: 18),
              SizedBox(width: 8),
              Text('Đặt hàng thành công!'),
            ],
          ),
          backgroundColor: AppTheme.success,
        ),
      );

      // Chuyển đến chi tiết đơn hàng
      Navigator.pushNamedAndRemoveUntil(
        context,
        AppRoutes.orderDetail,
        (route) => route.settings.name == AppRoutes.main,
        arguments: order.id,
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(orderProvider.errorMessage ?? 'Đặt hàng thất bại'),
          backgroundColor: AppTheme.error,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final cartProvider = context.watch<CartProvider>();
    final orderProvider = context.watch<OrderProvider>();

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(title: const Text('Xác nhận đơn hàng')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ====== Địa chỉ giao hàng ======
            _buildSectionCard(
              title: 'Địa chỉ giao hàng',
              icon: Icons.location_on_outlined,
              child: orderProvider.isLoading
                  ? const Center(child: CircularProgressIndicator(strokeWidth: 2))
                  : _buildAddressSection(orderProvider),
            ),
            const SizedBox(height: 14),

            // ====== Tóm tắt sản phẩm ======
            _buildSectionCard(
              title: 'Sản phẩm',
              icon: Icons.shopping_bag_outlined,
              child: Column(
                children: [
                  ...cartProvider.items.map((item) => Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Row(
                          children: [
                            NetworkImageWidget(
                              imageUrl: item.productImageUrl,
                              width: 44,
                              height: 44,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.productName,
                                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                                  ),
                                  Text(
                                    'Size ${item.sizeName}${item.toppingName != null ? ' • ${item.toppingName}' : ''}',
                                    style: const TextStyle(color: AppTheme.textSecondary, fontSize: 11),
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              'x${item.quantity}',
                              style: const TextStyle(color: AppTheme.textSecondary),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              formatCurrency(item.subtotal),
                              style: const TextStyle(fontWeight: FontWeight.w600),
                            ),
                          ],
                        ),
                      )),
                  const Divider(height: 16),
                  Row(
                    children: [
                      const Text('Tổng cộng', style: TextStyle(fontWeight: FontWeight.w600)),
                      const Spacer(),
                      Text(
                        formatCurrency(cartProvider.totalAmount),
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 17,
                          color: AppTheme.primary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // ====== Phương thức thanh toán ======
            _buildSectionCard(
              title: 'Phương thức thanh toán',
              icon: Icons.payment_outlined,
              child: Column(
                children: [
                  _buildPaymentOption('COD', 'Tiền mặt khi nhận hàng', Icons.money),
                  const SizedBox(height: 8),
                  _buildPaymentOption('MOMO', 'Ví MoMo', Icons.account_balance_wallet_outlined),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // ====== Ghi chú ======
            _buildSectionCard(
              title: 'Ghi chú',
              icon: Icons.note_outlined,
              child: TextField(
                controller: _noteController,
                maxLines: 3,
                decoration: const InputDecoration(
                  hintText: 'Ví dụ: Ít đá, ít đường, giao trước cổng...',
                  filled: true,
                  fillColor: AppTheme.inputFill,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.all(Radius.circular(10)),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 24),

            // ====== Nút đặt hàng ======
            LoadingButton(
              label: 'Đặt hàng - ${formatCurrency(cartProvider.totalAmount)}',
              isLoading: _isPlacingOrder,
              onPressed: _placeOrder,
              icon: Icons.check_circle_outline,
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  /// Card tổng quát để bọc từng section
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
          // Tiêu đề section
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
            child: Row(
              children: [
                Icon(icon, size: 18, color: AppTheme.primary),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.all(14),
            child: child,
          ),
        ],
      ),
    );
  }

  /// Section địa chỉ: danh sách địa chỉ + nút thêm mới
  Widget _buildAddressSection(OrderProvider orderProvider) {
    if (orderProvider.addresses.isEmpty) {
      return Column(
        children: [
          const Text('Chưa có địa chỉ nào', style: TextStyle(color: AppTheme.textSecondary)),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: () async {
              await Navigator.pushNamed(context, AppRoutes.addAddress);
              orderProvider.loadAddresses();
            },
            icon: const Icon(Icons.add),
            label: const Text('Thêm địa chỉ'),
          ),
        ],
      );
    }

    return Column(
      children: [
        // Danh sách địa chỉ
        ...orderProvider.addresses.map((addr) {
          final isSelected = _selectedAddress?.id == addr.id;
          return GestureDetector(
            onTap: () => setState(() => _selectedAddress = addr),
            child: Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: isSelected
                    ? AppTheme.primary.withOpacity(0.08)
                    : AppTheme.inputFill,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isSelected ? AppTheme.primary : Colors.transparent,
                  width: 1.5,
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    isSelected ? Icons.radio_button_checked : Icons.radio_button_unchecked,
                    color: isSelected ? AppTheme.primary : AppTheme.textHint,
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              addr.recipientName,
                              style: const TextStyle(fontWeight: FontWeight.w600),
                            ),
                            if (addr.isDefault) ...[
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: AppTheme.primary.withOpacity(0.15),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: const Text(
                                  'Mặc định',
                                  style: TextStyle(
                                    color: AppTheme.primary,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          addr.recipientPhone,
                          style: const TextStyle(color: AppTheme.textSecondary, fontSize: 13),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          addr.fullAddress,
                          style: const TextStyle(color: AppTheme.textSecondary, fontSize: 13),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
        // Nút thêm địa chỉ mới
        TextButton.icon(
          onPressed: () async {
            await Navigator.pushNamed(context, AppRoutes.addAddress);
            orderProvider.loadAddresses();
          },
          icon: const Icon(Icons.add_location_alt_outlined),
          label: const Text('Thêm địa chỉ mới'),
        ),
      ],
    );
  }

  /// Option phương thức thanh toán
  Widget _buildPaymentOption(String value, String label, IconData icon) {
    final isSelected = _paymentMethod == value;
    return GestureDetector(
      onTap: () => setState(() => _paymentMethod = value),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? AppTheme.primary.withOpacity(0.08) : AppTheme.inputFill,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? AppTheme.primary : Colors.transparent,
            width: 1.5,
          ),
        ),
        child: Row(
          children: [
            Icon(
              isSelected ? Icons.radio_button_checked : Icons.radio_button_unchecked,
              color: isSelected ? AppTheme.primary : AppTheme.textHint,
              size: 20,
            ),
            const SizedBox(width: 10),
            Icon(icon, size: 22, color: isSelected ? AppTheme.primary : AppTheme.textSecondary),
            const SizedBox(width: 10),
            Text(
              label,
              style: TextStyle(
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                color: isSelected ? AppTheme.primary : AppTheme.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
