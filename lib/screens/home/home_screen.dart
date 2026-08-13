import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/product_provider.dart';
import '../../utils/app_theme.dart';
import '../../utils/format_utils.dart';
import '../../routes/app_routes.dart';
import '../../widgets/common_widgets.dart';
import '../../services/search_history_service.dart';
import '../../models/product_model.dart';
import '../../models/category_model.dart';

/// Màn hình trang chủ
/// Hiển thị: Danh mục ngang, danh sách sản phẩm (lọc theo danh mục)
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _scrollController = ScrollController();
  final _searchController = TextEditingController();
  final _searchFocus = FocusNode();
  final _historyService = SearchHistoryService();

  /// Đang ở chế độ xem kết quả tìm kiếm hay danh sách thường.
  bool _isSearchMode = false;

  /// Ô tìm kiếm đang được chọn - dùng để quyết định có hiện bảng gợi ý không.
  bool _searchFocused = false;

  List<String> _history = [];

  /// Hiện gợi ý khi người dùng bấm vào ô tìm kiếm mà chưa gõ gì.
  bool get _showSuggestions => _searchFocused && !_isSearchMode;

  @override
  void initState() {
    super.initState();
    // Tải dữ liệu khi màn hình khởi động
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final provider = context.read<ProductProvider>();
      provider.loadCategories();
      provider.loadProducts();
    });
    _scrollController.addListener(_onScroll);
    _searchFocus.addListener(_onFocusChanged);
    _loadHistory();
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    _searchFocus.removeListener(_onFocusChanged);
    _searchFocus.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadHistory() async {
    final h = await _historyService.load();
    if (mounted) setState(() => _history = h);
  }

  void _onFocusChanged() {
    setState(() => _searchFocused = _searchFocus.hasFocus);
  }

  void _onSearchChanged(String value) {
    setState(() => _isSearchMode = value.trim().isNotEmpty);
    // Provider đã tự hoãn 350ms nên gõ nhanh không tạo hàng loạt request
    context.read<ProductProvider>().searchDebounced(value);
  }

  /// Chạy tìm kiếm ngay và ghi vào lịch sử.
  /// Dùng khi bấm Enter hoặc chọn một gợi ý.
  Future<void> _submitSearch(String keyword) async {
    final kw = keyword.trim();
    if (kw.isEmpty) return;
    _searchController.text = kw;
    _searchController.selection =
        TextSelection.collapsed(offset: kw.length);
    setState(() => _isSearchMode = true);
    _searchFocus.unfocus();
    await context.read<ProductProvider>().search(kw);
    final h = await _historyService.add(kw);
    if (mounted) setState(() => _history = h);
  }

  /// Xoá chữ đang gõ nhưng vẫn ở trong ô tìm kiếm (bảng gợi ý hiện lại).
  void _clearText() {
    _searchController.clear();
    setState(() => _isSearchMode = false);
    context.read<ProductProvider>().clearSearch();
  }

  /// Thoát hẳn khỏi tìm kiếm, quay về trang chủ bình thường.
  /// Gọi từ nút mũi tên quay lại và từ nút back của máy.
  void _exitSearch() {
    _searchController.clear();
    context.read<ProductProvider>().clearSearch();
    _searchFocus.unfocus();
    setState(() {
      _isSearchMode = false;
      _searchFocused = false;
    });
  }

  Future<void> _removeHistory(String kw) async {
    final h = await _historyService.remove(kw);
    if (mounted) setState(() => _history = h);
  }

  Future<void> _clearHistory() async {
    await _historyService.clear();
    if (mounted) setState(() => _history = []);
  }

  /// Nạp thêm khi còn cách đáy 400px, để danh sách chạy liền mạch
  /// thay vì đứng lại ở 20 món đầu.
  /// Không nạp thêm khi đang xem kết quả tìm kiếm - kết quả tìm là một
  /// danh sách riêng, không dùng chung con trỏ phân trang.
  void _onScroll() {
    if (_isSearchMode || !_scrollController.hasClients) return;
    final pos = _scrollController.position;
    if (pos.pixels >= pos.maxScrollExtent - 400) {
      context.read<ProductProvider>().loadMoreProducts();
    }
  }

  /// Số cột theo bề rộng màn hình. Trước đây cố định 2 cột nên trên máy
  /// tính bảng hoặc web, mỗi thẻ bị kéo giãn thành ô rất cao và trống trải.
  int _columnsFor(double width) {
    if (width >= 1100) return 5;
    if (width >= 820) return 4;
    if (width >= 560) return 3;
    return 2;
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    final provider = context.watch<ProductProvider>();
    final inSearch = _searchFocused || _isSearchMode;

    // Đang tìm kiếm thì nút back của máy thoát về trang chủ,
    // thay vì thoát luôn ứng dụng.
    return PopScope(
      canPop: !inSearch,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _exitSearch();
      },
      child: Scaffold(
      backgroundColor: AppTheme.background,
      body: SafeArea(
        child: RefreshIndicator(
          // Kéo xuống để tải lại
          onRefresh: () async {
            await provider.loadCategories();
            await provider.loadProducts(categoryId: provider.selectedCategoryId);
          },
          color: AppTheme.primary,
          child: CustomScrollView(
            controller: _scrollController,
            slivers: [
              // ====== Header ======
              SliverToBoxAdapter(
                child: _buildHeader(user?.fullName ?? 'Khách'),
              ),

              // ====== Thanh tìm kiếm (gộp từ tab Tìm kiếm cũ) ======
              SliverToBoxAdapter(child: _buildSearchBar()),

              // ====== Bảng gợi ý (khi bấm vào ô tìm kiếm mà chưa gõ) ======
              if (_showSuggestions)
                SliverToBoxAdapter(child: _buildSuggestions(provider)),

              // Banner và danh mục chỉ hiện khi KHÔNG tìm kiếm và không mở gợi ý,
              // để kết quả tìm nằm ngay dưới ô nhập, không phải cuộn qua.
              if (!_isSearchMode && !_showSuggestions) ...[
                SliverToBoxAdapter(child: _buildBanner()),
                SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Padding(
                        padding: EdgeInsets.fromLTRB(16, 20, 16, 12),
                        child: Text(
                          'Danh mục',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                      ),
                      _buildCategoryList(provider),
                    ],
                  ),
                ),
              ],

              // Khi bảng gợi ý đang mở thì không hiện tiêu đề và lưới sản phẩm,
              // để màn hình chỉ còn đúng phần gợi ý cho đỡ rối.
              if (!_showSuggestions)
              // ====== Tiêu đề danh sách ======
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          _isSearchMode
                              ? 'Kết quả cho "${provider.searchKeyword.trim()}"'
                              : provider.selectedCategoryId == null
                                  ? 'Tất cả đồ uống'
                                  : 'Đồ uống đã lọc',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        // Khi tìm kiếm thì đếm kết quả; còn lại lấy tổng trên
                        // server chứ không phải số đã tải về.
                        _isSearchMode
                            ? '${provider.searchResults.length} món'
                            : '${provider.totalProducts} món',
                        style: const TextStyle(color: AppTheme.textSecondary),
                      ),
                    ],
                  ),
                ),
              ),

              // ====== Kết quả tìm kiếm ======
              if (_showSuggestions)
                const SliverToBoxAdapter(child: SizedBox.shrink())
              else if (_isSearchMode) ...[
                if (provider.isSearching)
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                    sliver: SliverGrid(
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount:
                            _columnsFor(MediaQuery.of(context).size.width),
                        mainAxisSpacing: 12,
                        crossAxisSpacing: 12,
                        childAspectRatio: 0.72,
                      ),
                      delegate: SliverChildBuilderDelegate(
                        (_, __) => const _ProductSkeleton(),
                        childCount: 4,
                      ),
                    ),
                  )
                else if (provider.searchResults.isEmpty)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: EmptyWidget(
                      icon: Icons.search_off,
                      message:
                          'Không tìm thấy món nào khớp "${provider.searchKeyword.trim()}"',
                      actionLabel: 'Về trang chủ',
                      onAction: _exitSearch,
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                    sliver: SliverGrid(
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount:
                            _columnsFor(MediaQuery.of(context).size.width),
                        mainAxisSpacing: 12,
                        crossAxisSpacing: 12,
                        childAspectRatio: 0.72,
                      ),
                      delegate: SliverChildBuilderDelegate(
                        (context, index) =>
                            _ProductCard(product: provider.searchResults[index]),
                        childCount: provider.searchResults.length,
                      ),
                    ),
                  ),
              ]

              // ====== Danh sách sản phẩm ======
              else if (provider.isLoadingProducts)
                // Skeleton giữ đúng khung lưới nên nội dung thật hiện ra
                // không bị nhảy layout như khi dùng spinner giữa màn hình.
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                  sliver: SliverGrid(
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: _columnsFor(MediaQuery.of(context).size.width),
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                      childAspectRatio: 0.72,
                    ),
                    delegate: SliverChildBuilderDelegate(
                      (_, __) => const _ProductSkeleton(),
                      childCount: 6,
                    ),
                  ),
                )
              else if (provider.products.isEmpty)
                SliverFillRemaining(
                  child: EmptyWidget(
                    message: provider.selectedCategoryId == null
                        ? 'Chưa có món nào'
                        : 'Danh mục này chưa có món nào',
                    icon: Icons.local_cafe_outlined,
                    actionLabel: provider.selectedCategoryId == null
                        ? null
                        : 'Xem tất cả',
                    onAction: provider.selectedCategoryId == null
                        ? null
                        : () => provider.loadProducts(),
                  ),
                )
              else ...[
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                  sliver: SliverGrid(
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: _columnsFor(MediaQuery.of(context).size.width),
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                      childAspectRatio: 0.72,
                    ),
                    delegate: SliverChildBuilderDelegate(
                      (context, index) =>
                          _ProductCard(product: provider.products[index]),
                      childCount: provider.products.length,
                    ),
                  ),
                ),
                // Chỉ báo đang nạp thêm / đã xem hết
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 24, top: 4),
                    child: Center(
                      child: provider.isLoadingMore
                          ? const SizedBox(
                              height: 22,
                              width: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.4,
                                color: AppTheme.primary,
                              ),
                            )
                          : provider.hasMoreProducts
                              ? TextButton(
                                  onPressed: provider.loadMoreProducts,
                                  child: const Text('Xem thêm'),
                                )
                              : Text(
                                  'Đã xem hết ${provider.totalProducts} món',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppTheme.textHint,
                                  ),
                                ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      ),
    );
  }

  // ====== Header chào mừng ======
  Widget _buildHeader(String name) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Xin chào, ${name.split(' ').last} 👋',
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                const Text(
                  'Hôm nay bạn muốn uống gì?',
                  style: TextStyle(color: AppTheme.textSecondary, fontSize: 14),
                ),
              ],
            ),
          ),
          // Logo icon
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: AppTheme.primary.withOpacity(0.1),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(Icons.local_cafe, color: AppTheme.primary, size: 26),
          ),
        ],
      ),
    );
  }

  /// Ô tìm kiếm ngay đầu trang chủ, thay cho tab Tìm kiếm riêng trước đây.
  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
      child: TextField(
        controller: _searchController,
        focusNode: _searchFocus,
        onChanged: _onSearchChanged,
        textInputAction: TextInputAction.search,
        // Bấm Enter thì tìm ngay, không chờ hết 350ms, và ghi vào lịch sử
        onSubmitted: _submitSearch,
        decoration: InputDecoration(
          hintText: 'Tìm tên đồ uống...',
          // Khi đang tìm, icon kính lúp đổi thành mũi tên quay lại - đây là
          // lối thoát rõ ràng, vì lúc mở gợi ý với ô trống thì không có nút ✕.
          prefixIcon: (_searchFocused || _isSearchMode)
              ? IconButton(
                  tooltip: 'Quay lại',
                  icon: const Icon(Icons.arrow_back, size: 20),
                  onPressed: _exitSearch,
                )
              : const Icon(Icons.search, color: AppTheme.textHint),
          // ✕ chỉ xoá chữ, vẫn ở trong ô để gõ tiếp
          suffixIcon: _isSearchMode
              ? IconButton(
                  tooltip: 'Xoá chữ',
                  icon: const Icon(Icons.close, size: 20),
                  onPressed: _clearText,
                )
              : null,
        ),
      ),
    );
  }

  /// Bảng gợi ý hiện khi bấm vào ô tìm kiếm mà chưa gõ gì.
  /// Gồm lịch sử đã tìm trên máy và một vài món có thật lấy từ menu
  /// (không hardcode, tránh gợi ý ra món không tồn tại rồi tìm được 0 kết quả).
  Widget _buildSuggestions(ProductProvider provider) {
    // Trải đều theo danh mục để gợi ý không dồn hết vào một loại đồ uống
    final seen = <String>{};
    final picks = <Product>[];
    for (final p in provider.products) {
      if (seen.add(p.categoryName)) picks.add(p);
      if (picks.length == 6) break;
    }
    for (final p in provider.products) {
      if (picks.length == 6) break;
      if (!picks.contains(p)) picks.add(p);
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ---- Lịch sử tìm kiếm ----
          if (_history.isNotEmpty) ...[
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Tìm gần đây',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                  ),
                ),
                TextButton(
                  onPressed: _clearHistory,
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: const Text('Xoá tất cả', style: TextStyle(fontSize: 12.5)),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _history
                  .map((kw) => InputChip(
                        label: Text(kw, style: const TextStyle(fontSize: 13)),
                        avatar: const Icon(Icons.history, size: 15),
                        backgroundColor: AppTheme.inputFill,
                        side: BorderSide.none,
                        onPressed: () => _submitSearch(kw),
                        onDeleted: () => _removeHistory(kw),
                        deleteIcon: const Icon(Icons.close, size: 15),
                      ))
                  .toList(),
            ),
            const SizedBox(height: 22),
          ],

          // ---- Gợi ý món có thật ----
          if (picks.isNotEmpty) ...[
            const Text(
              'Có thể bạn muốn tìm',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
            ),
            const SizedBox(height: 6),
            ...picks.map((p) => InkWell(
                  onTap: () => _submitSearch(p.name),
                  borderRadius: BorderRadius.circular(10),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 11),
                    child: Row(
                      children: [
                        const Icon(Icons.search,
                            size: 17, color: AppTheme.textHint),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            p.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 14),
                          ),
                        ),
                        Text(
                          p.categoryName,
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: AppTheme.textHint,
                          ),
                        ),
                        const SizedBox(width: 6),
                        const Icon(Icons.north_west,
                            size: 15, color: AppTheme.textHint),
                      ],
                    ),
                  ),
                )),
          ],

          // Chưa có gì để gợi ý (menu chưa tải xong)
          if (_history.isEmpty && picks.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 28),
              child: Center(
                child: Text(
                  'Nhập tên món bạn muốn tìm',
                  style: TextStyle(color: AppTheme.textSecondary),
                ),
              ),
            ),
        ],
      ),
    );
  }

  // ====== Banner ======
  Widget _buildBanner() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      height: 130,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFFF6B35), Color(0xFFFF9A7A)],
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text(
                    'Ưu đãi hôm nay',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Giảm 20%\nĐơn đầu tiên',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      height: 1.3,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Text(
                      'Đặt ngay',
                      style: TextStyle(
                        color: AppTheme.primary,
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.coffee, size: 70, color: Colors.white30),
          ],
        ),
      ),
    );
  }

  // ====== Danh sách danh mục ngang ======
  Widget _buildCategoryList(ProductProvider provider) {
    if (provider.isLoadingCategories) {
      return const SizedBox(
        height: 80,
        child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
      );
    }

    // Thêm "Tất cả" vào đầu
    final allCategories = [
      Category(id: -1, name: 'Tất cả', imageUrl: null, active: true),
      ...provider.categories,
    ];

    return SizedBox(
      height: 80,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: allCategories.length,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (context, index) {
          final cat = allCategories[index];
          final isSelected = cat.id == -1
              ? provider.selectedCategoryId == null
              : provider.selectedCategoryId == cat.id;

          return GestureDetector(
            onTap: () {
              provider.loadProducts(
                categoryId: cat.id == -1 ? null : cat.id,
              );
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: isSelected ? AppTheme.primary : AppTheme.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isSelected ? AppTheme.primary : AppTheme.divider,
                  width: 1.5,
                ),
                boxShadow: isSelected
                    ? [
                        BoxShadow(
                          color: AppTheme.primary.withOpacity(0.3),
                          blurRadius: 8,
                          offset: const Offset(0, 3),
                        )
                      ]
                    : [],
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    _getCategoryIcon(cat.name),
                    size: 22,
                    color: isSelected ? Colors.white : AppTheme.textSecondary,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    cat.name,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: isSelected ? Colors.white : AppTheme.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  /// Chọn icon cho danh mục dựa theo tên
  IconData _getCategoryIcon(String name) {
    final lower = name.toLowerCase();
    if (lower.contains('cà phê') || lower.contains('cafe') || lower.contains('coffee')) {
      return Icons.coffee;
    } else if (lower.contains('trà') || lower.contains('tea')) {
      return Icons.emoji_food_beverage;
    } else if (lower.contains('sinh tố') || lower.contains('smoothie')) {
      return Icons.blender;
    } else if (lower.contains('nước ép') || lower.contains('juice')) {
      return Icons.local_drink;
    } else if (lower.contains('sữa') || lower.contains('milk')) {
      return Icons.water_drop;
    } else if (lower.contains('tất cả')) {
      return Icons.grid_view;
    }
    return Icons.local_bar;
  }
}

/// Card sản phẩm dùng trong Grid
class _ProductCard extends StatelessWidget {
  final Product product;
  const _ProductCard({required this.product});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        Navigator.pushNamed(
          context,
          AppRoutes.productDetail,
          arguments: product.id,
        );
      },
      child: Container(
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppTheme.divider),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Ảnh sản phẩm.
            // Dùng Expanded thay vì height cố định 130: thẻ cao hơn 130+phần chữ
            // thì phần dư trước đây thành một vùng trắng lớn dưới giá.
            Expanded(
              child: ClipRRect(
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(16),
                  topRight: Radius.circular(16),
                ),
                child: NetworkImageWidget(
                  imageUrl: product.imageUrl,
                  width: double.infinity,
                  height: double.infinity,
                  fit: BoxFit.cover,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Tên sản phẩm
                  Text(
                    product.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 4),
                  // Rating
                  if (product.averageRating != null)
                    Row(
                      children: [
                        const Icon(Icons.star, size: 12, color: AppTheme.accent),
                        const SizedBox(width: 2),
                        Text(
                          product.averageRating!.toStringAsFixed(1),
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  const SizedBox(height: 6),
                  // Giá
                  Text(
                    formatCurrency(product.minPrice),
                    style: const TextStyle(
                      color: AppTheme.primary,
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Khung xám mô phỏng thẻ sản phẩm trong lúc chờ dữ liệu.
/// Có hiệu ứng nhấp nháy nhẹ để người dùng biết app đang tải, không bị treo.
class _ProductSkeleton extends StatefulWidget {
  const _ProductSkeleton();

  @override
  State<_ProductSkeleton> createState() => _ProductSkeletonState();
}

class _ProductSkeletonState extends State<_ProductSkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (context, _) {
        final o = 0.35 + (_ctrl.value * 0.35);
        Widget bar(double w, double h) => Container(
              width: w,
              height: h,
              decoration: BoxDecoration(
                color: AppTheme.divider.withOpacity(o),
                borderRadius: BorderRadius.circular(6),
              ),
            );

        return Container(
          decoration: BoxDecoration(
            color: AppTheme.cardBackground,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppTheme.divider),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: AppTheme.divider.withOpacity(o),
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(16),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    bar(double.infinity, 11),
                    const SizedBox(height: 7),
                    bar(70, 11),
                    const SizedBox(height: 10),
                    bar(56, 13),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
