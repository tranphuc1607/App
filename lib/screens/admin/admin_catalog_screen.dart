import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/admin_provider.dart';
import '../../models/product_model.dart';
import '../../models/category_model.dart';
import '../../utils/app_theme.dart';
import '../../utils/format_utils.dart';
import '../../widgets/common_widgets.dart';
import 'product_form_screen.dart';

/// Quản lý thực đơn: 2 tab Sản phẩm / Danh mục.
class AdminCatalogScreen extends StatefulWidget {
  const AdminCatalogScreen({super.key});

  @override
  State<AdminCatalogScreen> createState() => _AdminCatalogScreenState();
}

class _AdminCatalogScreenState extends State<AdminCatalogScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tab;

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 2, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AdminProvider>().loadCatalog();
    });
  }

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<AdminProvider>();

    return Column(
      children: [
        Container(
          color: AppTheme.surface,
          child: TabBar(
            controller: _tab,
            labelColor: AppTheme.primary,
            unselectedLabelColor: AppTheme.textSecondary,
            indicatorColor: AppTheme.primary,
            tabs: const [
              Tab(text: 'Sản phẩm'),
              Tab(text: 'Danh mục'),
            ],
          ),
        ),
        Expanded(
          child: TabBarView(
            controller: _tab,
            children: [_products(p), _categories(p)],
          ),
        ),
      ],
    );
  }

  // ============ TAB SẢN PHẨM ============

  Widget _products(AdminProvider p) {
    if (p.isLoading && p.products.isEmpty) {
      return const LoadingWidget(message: 'Đang tải thực đơn...');
    }
    if (p.errorMessage != null && p.products.isEmpty) {
      return AppErrorWidget(
        message: p.errorMessage!,
        onRetry: () => context.read<AdminProvider>().loadCatalog(),
      );
    }

    return Stack(
      children: [
        RefreshIndicator(
          onRefresh: () => context.read<AdminProvider>().loadCatalog(),
          child: p.products.isEmpty
              ? const EmptyWidget(
                  icon: Icons.local_cafe_outlined,
                  message: 'Chưa có sản phẩm nào')
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 90),
                  itemCount: p.products.length,
                  itemBuilder: (_, i) => _productTile(p.products[i]),
                ),
        ),
        Positioned(
          right: 16,
          bottom: 16,
          child: FloatingActionButton.extended(
            onPressed: () => _openProductForm(null),
            backgroundColor: AppTheme.primary,
            icon: const Icon(Icons.add),
            label: const Text('Thêm món'),
          ),
        ),
      ],
    );
  }

  Widget _productTile(Product prod) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.divider),
      ),
      child: Row(
        children: [
          // Ảnh thật của món, để admin nhận ra ngay món nào chưa có ảnh
          NetworkImageWidget(
            imageUrl: prod.imageUrl,
            width: 44,
            height: 44,
            fit: BoxFit.cover,
            borderRadius: BorderRadius.circular(10),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(prod.name,
                    style: const TextStyle(
                        fontWeight: FontWeight.w600, fontSize: 14)),
                const SizedBox(height: 2),
                Text(
                  '${prod.categoryName} · từ ${formatCurrency(prod.minPrice)}',
                  style: const TextStyle(
                      fontSize: 11.5, color: AppTheme.textSecondary),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Sửa',
            icon: const Icon(Icons.edit_outlined, size: 20),
            onPressed: () => _openProductForm(prod.id),
          ),
          IconButton(
            tooltip: 'Ẩn món',
            icon: const Icon(Icons.visibility_off_outlined,
                size: 20, color: AppTheme.error),
            onPressed: () => _confirmHide(prod),
          ),
        ],
      ),
    );
  }

  Future<void> _openProductForm(int? productId) async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => ProductFormScreen(productId: productId)),
    );
    if (changed == true && mounted) {
      context.read<AdminProvider>().loadCatalog();
    }
  }

  Future<void> _confirmHide(Product prod) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Ẩn sản phẩm?'),
        content: Text(
            '"${prod.name}" sẽ không còn hiện với khách. Dữ liệu vẫn được giữ, '
            'bật lại được bằng cách sửa món và tick Đang bán.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: const Text('Không')),
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Ẩn', style: TextStyle(color: AppTheme.error)),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final p = context.read<AdminProvider>();
    final success = await p.hideProduct(prod.id);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(success ? 'Đã ẩn "${prod.name}"' : (p.errorMessage ?? 'Lỗi')),
      backgroundColor: success ? AppTheme.success : AppTheme.error,
    ));
  }

  // ============ TAB DANH MỤC ============

  Widget _categories(AdminProvider p) {
    return Stack(
      children: [
        RefreshIndicator(
          onRefresh: () => context.read<AdminProvider>().loadCatalog(),
          child: p.categories.isEmpty
              ? const EmptyWidget(
                  icon: Icons.category_outlined,
                  message: 'Chưa có danh mục nào')
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 90),
                  itemCount: p.categories.length,
                  itemBuilder: (_, i) => _categoryTile(p.categories[i]),
                ),
        ),
        Positioned(
          right: 16,
          bottom: 16,
          child: FloatingActionButton.extended(
            onPressed: () => _categoryDialog(null),
            backgroundColor: AppTheme.primary,
            icon: const Icon(Icons.add),
            label: const Text('Thêm danh mục'),
          ),
        ),
      ],
    );
  }

  Widget _categoryTile(Category c) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.divider),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(c.name,
                        style: const TextStyle(
                            fontWeight: FontWeight.w600, fontSize: 14)),
                    const SizedBox(width: 8),
                    if (!c.active)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: AppTheme.textHint.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Text('đang ẩn',
                            style: TextStyle(
                                fontSize: 10, color: AppTheme.textSecondary)),
                      ),
                  ],
                ),
                if (c.description != null && c.description!.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(c.description!,
                        style: const TextStyle(
                            fontSize: 11.5, color: AppTheme.textSecondary)),
                  ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Sửa',
            icon: const Icon(Icons.edit_outlined, size: 20),
            onPressed: () => _categoryDialog(c),
          ),
          IconButton(
            tooltip: 'Xoá',
            icon: const Icon(Icons.delete_outline,
                size: 20, color: AppTheme.error),
            onPressed: () => _confirmDeleteCategory(c),
          ),
        ],
      ),
    );
  }

  Future<void> _categoryDialog(Category? c) async {
    final nameCtrl = TextEditingController(text: c?.name ?? '');
    final descCtrl = TextEditingController(text: c?.description ?? '');
    bool active = c?.active ?? true;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: Text(c == null ? 'Thêm danh mục' : 'Sửa danh mục'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'Tên danh mục'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: descCtrl,
                decoration: const InputDecoration(labelText: 'Mô tả'),
              ),
              if (c != null)
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Hiện với khách',
                      style: TextStyle(fontSize: 13)),
                  value: active,
                  activeThumbColor: AppTheme.primary,
                  onChanged: (v) => setLocal(() => active = v),
                ),
            ],
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Huỷ')),
            TextButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Lưu')),
          ],
        ),
      ),
    );

    if (saved != true || !mounted) return;
    if (nameCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Tên danh mục không được để trống'),
        backgroundColor: AppTheme.error,
      ));
      return;
    }

    final p = context.read<AdminProvider>();
    final success = await p.saveCategory(
      id: c?.id,
      name: nameCtrl.text.trim(),
      description: descCtrl.text.trim().isEmpty ? null : descCtrl.text.trim(),
      active: c == null ? null : active,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(success ? 'Đã lưu danh mục' : (p.errorMessage ?? 'Lỗi')),
      backgroundColor: success ? AppTheme.success : AppTheme.error,
    ));
  }

  Future<void> _confirmDeleteCategory(Category c) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Xoá danh mục?'),
        content: Text('"${c.name}" sẽ bị xoá vĩnh viễn. '
            'Nếu danh mục còn sản phẩm, server sẽ từ chối — khi đó hãy ẩn thay vì xoá.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Không')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Xoá', style: TextStyle(color: AppTheme.error)),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final p = context.read<AdminProvider>();
    final success = await p.deleteCategory(c.id);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(success ? 'Đã xoá "${c.name}"' : (p.errorMessage ?? 'Lỗi')),
      backgroundColor: success ? AppTheme.success : AppTheme.error,
    ));
  }
}
