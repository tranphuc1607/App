import 'package:flutter/material.dart';
import 'package:flutter_rating_bar/flutter_rating_bar.dart';
import 'package:provider/provider.dart';
import '../../providers/product_provider.dart';
import '../../providers/cart_provider.dart';
import '../../utils/app_theme.dart';
import '../../utils/format_utils.dart';
import '../../widgets/common_widgets.dart';
import '../../models/product_model.dart';
import '../../services/review_service.dart';
import '../../models/review_model.dart';

/// Màn hình chi tiết sản phẩm:
/// - Xem thông tin sản phẩm
/// - Chọn size (bắt buộc)
/// - Chọn topping (tùy chọn)
/// - Chọn số lượng
/// - Thêm vào giỏ hàng
class ProductDetailScreen extends StatefulWidget {
  final int productId;
  const ProductDetailScreen({super.key, required this.productId});

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  ProductSize? _selectedSize;
  Topping? _selectedTopping; // null = không chọn topping
  int _quantity = 1;
  List<ReviewModel> _reviews = [];
  bool _loadingReviews = false;

  final _reviewService = ReviewService();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadAll();
    });
  }

  Future<void> _loadAll() async {
    final provider = context.read<ProductProvider>();
    await provider.loadProductDetail(widget.productId);
    // Sau khi tải xong product, tự động chọn size đầu tiên
    if (mounted && provider.selectedProduct != null) {
      final sizes = provider.selectedProduct!.sizes;
      if (sizes.isNotEmpty) {
        setState(() => _selectedSize = sizes.first);
      }
    }
    // Tải đánh giá
    _loadReviews();
  }

  /// Điểm trung bình tính từ các đánh giá đã tải.
  double get _avgRating {
    if (_reviews.isEmpty) return 0;
    final sum = _reviews.fold<int>(0, (a, r) => a + r.rating);
    return sum / _reviews.length;
  }

  Future<void> _loadReviews() async {
    setState(() => _loadingReviews = true);
    try {
      final reviews = await _reviewService.getReviews(widget.productId);
      if (mounted) setState(() => _reviews = reviews);
    } catch (_) {}
    if (mounted) setState(() => _loadingReviews = false);
  }

  /// Tính tổng tiền: giá size + giá topping (nếu có) * số lượng
  double get _totalPrice {
    if (_selectedSize == null) return 0;
    final toppingPrice = _selectedTopping?.price ?? 0;
    return (_selectedSize!.price + toppingPrice) * _quantity;
  }

  Future<void> _addToCart() async {
    if (_selectedSize == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Vui lòng chọn size'), backgroundColor: AppTheme.warning),
      );
      return;
    }

    final cartProvider = context.read<CartProvider>();
    final success = await cartProvider.addToCart(
      productId: widget.productId,
      productSizeId: _selectedSize!.id,
      toppingId: _selectedTopping?.id,
      quantity: _quantity,
    );

    if (!mounted) return;

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: const [
              Icon(Icons.check_circle, color: Colors.white, size: 18),
              SizedBox(width: 8),
              Text('Đã thêm vào giỏ hàng!'),
            ],
          ),
          backgroundColor: AppTheme.success,
          duration: const Duration(seconds: 2),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(cartProvider.errorMessage ?? 'Thêm vào giỏ thất bại'),
          backgroundColor: AppTheme.error,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ProductProvider>();

    if (provider.isLoadingProducts) {
      return const Scaffold(body: LoadingWidget(message: 'Đang tải sản phẩm...'));
    }

    final product = provider.selectedProduct;
    if (product == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: Text('Không tìm thấy sản phẩm')),
      );
    }

    return Scaffold(
      backgroundColor: AppTheme.background,
      body: CustomScrollView(
        slivers: [
          // ====== Ảnh sản phẩm (SliverAppBar) ======
          SliverAppBar(
            expandedHeight: 280,
            pinned: true,
            backgroundColor: AppTheme.surface,
            flexibleSpace: FlexibleSpaceBar(
              background: NetworkImageWidget(
                imageUrl: product.imageUrl,
                width: double.infinity,
                height: 280,
                fit: BoxFit.cover,
              ),
            ),
          ),

          // ====== Nội dung ======
          SliverToBoxAdapter(
            child: Container(
              decoration: const BoxDecoration(
                color: AppTheme.background,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(24),
                  topRight: Radius.circular(24),
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Tên và danh mục
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            product.name,
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppTheme.primary.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            product.categoryName,
                            style: const TextStyle(
                              color: AppTheme.primary,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),

                    // Rating tổng.
                    // API sản phẩm không trả averageRating/reviewCount, nên trước đây
                    // chỗ này luôn ghi "0.0 (0 đánh giá)" ngay phía trên danh sách
                    // đánh giá thật. Giờ tính từ dữ liệu đánh giá đã tải về.
                    if (_reviews.isEmpty)
                      const Text(
                        'Chưa có đánh giá',
                        style: TextStyle(color: AppTheme.textSecondary, fontSize: 13),
                      )
                    else
                      Row(
                        children: [
                          RatingBarIndicator(
                            rating: _avgRating,
                            itemSize: 16,
                            itemBuilder: (_, __) =>
                                const Icon(Icons.star, color: AppTheme.accent),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            '${_avgRating.toStringAsFixed(1)} (${_reviews.length} đánh giá)',
                            style: const TextStyle(
                                color: AppTheme.textSecondary, fontSize: 13),
                          ),
                        ],
                      ),
                    const SizedBox(height: 12),

                    // Mô tả
                    if (product.description != null && product.description!.isNotEmpty) ...[
                      Text(
                        product.description!,
                        style: const TextStyle(
                          color: AppTheme.textSecondary,
                          fontSize: 14,
                          height: 1.6,
                        ),
                      ),
                      const SizedBox(height: 20),
                    ],

                    const Divider(),
                    const SizedBox(height: 16),

                    // ====== Chọn Size ======
                    _buildSectionTitle('Chọn size *'),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 10,
                      children: product.sizes.map((size) {
                        final isSelected = _selectedSize?.id == size.id;
                        return GestureDetector(
                          onTap: () => setState(() => _selectedSize = size),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 150),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 20, vertical: 10),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? AppTheme.primary
                                  : AppTheme.surface,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: isSelected
                                    ? AppTheme.primary
                                    : AppTheme.divider,
                                width: 1.5,
                              ),
                            ),
                            child: Column(
                              children: [
                                Text(
                                  size.sizeName,
                                  style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 15,
                                    color: isSelected
                                        ? Colors.white
                                        : AppTheme.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  formatCurrency(size.price),
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: isSelected
                                        ? Colors.white70
                                        : AppTheme.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }).toList(),
                    ),

                    if (product.toppings.isNotEmpty) ...[
                      const SizedBox(height: 24),
                      // ====== Chọn Topping ======
                      _buildSectionTitle('Chọn topping (tùy chọn)'),
                      const SizedBox(height: 10),
                      // Nút "Không topping"
                      _buildToppingOption(null, product),
                      ...product.toppings
                          .map((t) => _buildToppingOption(t, product)),
                    ],

                    const SizedBox(height: 24),
                    const Divider(),
                    const SizedBox(height: 16),

                    // ====== Số lượng ======
                    Row(
                      children: [
                        _buildSectionTitle('Số lượng'),
                        const Spacer(),
                        _buildQuantityControl(),
                      ],
                    ),

                    const SizedBox(height: 80), // Padding bottom cho button

                    // ====== Đánh giá ======
                    if (_loadingReviews) ...[
                      const Divider(),
                      const SizedBox(height: 16),
                      _buildSectionTitle('Đánh giá từ khách hàng'),
                      const SizedBox(height: 16),
                      const Center(
                        child: SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.2,
                            color: AppTheme.primary,
                          ),
                        ),
                      ),
                    ] else if (_reviews.isNotEmpty) ...[
                      const Divider(),
                      const SizedBox(height: 16),
                      _buildSectionTitle('Đánh giá từ khách hàng (${_reviews.length})'),
                      const SizedBox(height: 12),
                      ..._reviews.take(3).map((r) => _ReviewItem(review: r)),
                      // Cho biết còn đánh giá chưa hiển thị, thay vì cắt im lặng ở 3 cái
                      if (_reviews.length > 3)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            'và ${_reviews.length - 3} đánh giá khác',
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: AppTheme.textSecondary,
                            ),
                          ),
                        ),
                    ],
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),

      // ====== Bottom: Tổng tiền + Thêm vào giỏ ======
      bottomNavigationBar: _buildAddToCartBar(),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w700,
        color: AppTheme.textPrimary,
      ),
    );
  }

  /// Option topping (null = không chọn)
  Widget _buildToppingOption(Topping? topping, Product product) {
    final isSelected = _selectedTopping?.id == topping?.id;
    return GestureDetector(
      onTap: () => setState(() => _selectedTopping = topping),
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? AppTheme.primary.withOpacity(0.08) : AppTheme.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? AppTheme.primary : AppTheme.divider,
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
            Expanded(
              child: Text(
                topping == null ? 'Không topping' : topping.name,
                style: TextStyle(
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                  color: isSelected ? AppTheme.primary : AppTheme.textPrimary,
                ),
              ),
            ),
            if (topping != null)
              Text(
                '+${formatCurrency(topping.price)}',
                style: TextStyle(
                  color: isSelected ? AppTheme.primary : AppTheme.textSecondary,
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
          ],
        ),
      ),
    );
  }

  /// Nút tăng/giảm số lượng
  Widget _buildQuantityControl() {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.inputFill,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.remove, size: 18),
            onPressed: _quantity > 1 ? () => setState(() => _quantity--) : null,
            padding: const EdgeInsets.all(8),
            constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
          ),
          SizedBox(
            width: 32,
            child: Text(
              '$_quantity',
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.add, size: 18),
            onPressed: _quantity < 10 ? () => setState(() => _quantity++) : null,
            padding: const EdgeInsets.all(8),
            constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
          ),
        ],
      ),
    );
  }

  /// Bottom bar: hiển thị tổng tiền + nút thêm giỏ hàng
  Widget _buildAddToCartBar() {
    final cartProvider = context.watch<CartProvider>();
    return SafeArea(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: const BoxDecoration(
          color: AppTheme.surface,
          boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 8, offset: Offset(0, -2))],
        ),
        child: Row(
          children: [
            // Tổng tiền
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Tổng cộng', style: TextStyle(color: AppTheme.textSecondary, fontSize: 12)),
                Text(
                  formatCurrency(_totalPrice),
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.primary,
                  ),
                ),
              ],
            ),
            const SizedBox(width: 16),
            // Nút thêm vào giỏ
            Expanded(
              child: LoadingButton(
                label: 'Thêm vào giỏ',
                isLoading: cartProvider.isLoading,
                onPressed: _addToCart,
                icon: Icons.shopping_cart_outlined,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Widget hiển thị 1 đánh giá
class _ReviewItem extends StatelessWidget {
  final ReviewModel review;
  const _ReviewItem({required this.review});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                backgroundColor: AppTheme.primary.withOpacity(0.1),
                radius: 16,
                child: Text(
                  review.userFullName.isNotEmpty
                      ? review.userFullName[0].toUpperCase()
                      : 'U',
                  style: const TextStyle(
                    color: AppTheme.primary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      review.userFullName,
                      style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                    ),
                    RatingBarIndicator(
                      rating: review.rating.toDouble(),
                      itemSize: 12,
                      itemBuilder: (_, __) =>
                          const Icon(Icons.star, color: AppTheme.accent),
                    ),
                  ],
                ),
              ),
              Text(
                formatDateTime(review.createdAt),
                style: const TextStyle(color: AppTheme.textHint, fontSize: 11),
              ),
            ],
          ),
          if (review.comment != null && review.comment!.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              review.comment!,
              style: const TextStyle(color: AppTheme.textSecondary, fontSize: 13),
            ),
          ],
        ],
      ),
    );
  }
}
