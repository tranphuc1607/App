import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/product_provider.dart';
import '../../utils/app_theme.dart';
import '../../utils/format_utils.dart';
import '../../routes/app_routes.dart';
import '../../widgets/common_widgets.dart';
import '../../models/product_model.dart';

/// Màn hình tìm kiếm đồ uống theo tên
class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _searchController = TextEditingController();
  // Debounce: chỉ gọi API sau khi user dừng gõ 500ms
  bool _hasSearched = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    setState(() => _hasSearched = value.trim().isNotEmpty);
    // Chờ 350ms mới gọi API, tránh mỗi ký tự một request
    context.read<ProductProvider>().searchDebounced(value);
  }

  void _clearSearch() {
    _searchController.clear();
    setState(() => _hasSearched = false);
    context.read<ProductProvider>().clearSearch();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ProductProvider>();

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text('Tìm kiếm'),
        automaticallyImplyLeading: false,
      ),
      body: Column(
        children: [
          // ====== Thanh tìm kiếm ======
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: TextField(
              controller: _searchController,
              autofocus: false,
              onChanged: _onSearchChanged,
              decoration: InputDecoration(
                hintText: 'Tìm tên đồ uống...',
                prefixIcon: const Icon(Icons.search, color: AppTheme.textHint),
                suffixIcon: _hasSearched
                    ? IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: _clearSearch,
                      )
                    : null,
              ),
            ),
          ),

          // ====== Nội dung ======
          Expanded(
            child: _buildContent(provider),
          ),
        ],
      ),
    );
  }

  Widget _buildContent(ProductProvider provider) {
    // Chưa tìm kiếm → gợi ý
    if (!_hasSearched) {
      return _buildSuggestions();
    }

    // Đang tìm
    if (provider.isSearching) {
      return const LoadingWidget(message: 'Đang tìm kiếm...');
    }

    // Không có kết quả
    if (provider.searchResults.isEmpty) {
      return EmptyWidget(
        message: 'Không tìm thấy "' '${provider.searchKeyword}"',
        icon: Icons.search_off,
      );
    }

    // Có kết quả
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: Text(
            'Tìm thấy ${provider.searchResults.length} kết quả',
            style: const TextStyle(color: AppTheme.textSecondary, fontSize: 13),
          ),
        ),
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: provider.searchResults.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              return _SearchResultItem(product: provider.searchResults[index]);
            },
          ),
        ),
      ],
    );
  }

  /// Gợi ý tìm kiếm khi chưa nhập
  Widget _buildSuggestions() {
    final suggestions = [
      'Cà phê sữa đá',
      'Trà sữa trân châu',
      'Bạc xỉu',
      'Sinh tố bơ',
      'Nước cam',
    ];

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Tìm kiếm phổ biến',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 16,
              color: AppTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: suggestions.map((s) {
              return GestureDetector(
                onTap: () {
                  _searchController.text = s;
                  _onSearchChanged(s);
                },
                child: Chip(
                  label: Text(s),
                  avatar: const Icon(Icons.search, size: 14),
                  backgroundColor: AppTheme.inputFill,
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 24),
          // Gợi ý hình ảnh
          Center(
            child: Column(
              children: [
                Icon(
                  Icons.search,
                  size: 72,
                  color: AppTheme.primary.withOpacity(0.2),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Nhập tên đồ uống bạn muốn tìm',
                  style: TextStyle(color: AppTheme.textSecondary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Item kết quả tìm kiếm dạng list
class _SearchResultItem extends StatelessWidget {
  final Product product;
  const _SearchResultItem({required this.product});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => Navigator.pushNamed(
        context,
        AppRoutes.productDetail,
        arguments: product.id,
      ),
      child: Container(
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
                imageUrl: product.imageUrl,
                width: 90,
                height: 90,
                fit: BoxFit.cover,
              ),
            ),
            // Thông tin
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product.name,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      product.categoryName,
                      style: const TextStyle(
                        color: AppTheme.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Text(
                          'Từ ${formatCurrency(product.minPrice)}',
                          style: const TextStyle(
                            color: AppTheme.primary,
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                          ),
                        ),
                        const Spacer(),
                        if (product.averageRating != null)
                          Row(
                            children: [
                              const Icon(Icons.star,
                                  size: 13, color: AppTheme.accent),
                              const SizedBox(width: 2),
                              Text(
                                product.averageRating!.toStringAsFixed(1),
                                style: const TextStyle(
                                    fontSize: 12,
                                    color: AppTheme.textSecondary),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const Padding(
              padding: EdgeInsets.only(right: 8),
              child: Icon(Icons.arrow_forward_ios,
                  size: 14, color: AppTheme.textHint),
            ),
          ],
        ),
      ),
    );
  }
}
