import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../../providers/admin_provider.dart';
import '../../services/api_client.dart';
import '../../services/upload_service.dart';
import '../../utils/app_theme.dart';
import '../../widgets/common_widgets.dart';

/// Form thêm/sửa sản phẩm. productId = null nghĩa là thêm mới.
class ProductFormScreen extends StatefulWidget {
  final int? productId;
  const ProductFormScreen({super.key, this.productId});

  @override
  State<ProductFormScreen> createState() => _ProductFormScreenState();
}

class _ProductFormScreenState extends State<ProductFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _imageCtrl = TextEditingController();

  int? _categoryId;
  bool _active = true;
  bool _loading = true;
  bool _saving = false;

  final _picker = ImagePicker();
  final _uploadService = UploadService();
  bool _uploading = false;

  /// Mỗi size là một cặp controller: tên size + giá.
  final List<_SizeRow> _sizes = [];

  bool get _isEdit => widget.productId != null;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _prepare());
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _descCtrl.dispose();
    _imageCtrl.dispose();
    for (final s in _sizes) {
      s.dispose();
    }
    super.dispose();
  }

  Future<void> _prepare() async {
    final p = context.read<AdminProvider>();
    if (p.categories.isEmpty) await p.loadCatalog();

    if (_isEdit) {
      // API danh sách không trả sizes nên phải gọi chi tiết.
      final prod = await p.fetchProductDetail(widget.productId!);
      if (prod != null) {
        _nameCtrl.text = prod.name;
        _descCtrl.text = prod.description ?? '';
        _imageCtrl.text = prod.imageUrl ?? '';
        _categoryId = prod.categoryId;
        _active = prod.active;
        for (final s in prod.sizes) {
          _sizes.add(_SizeRow(name: s.sizeName, price: s.price));
        }
      }
    }
    if (_sizes.isEmpty) _sizes.add(_SizeRow());
    if (_categoryId == null && p.activeCategories.isNotEmpty) {
      _categoryId = p.activeCategories.first.id;
    }
    if (mounted) setState(() => _loading = false);
  }

  /// Chọn ảnh rồi upload ngay, lấy đường dẫn server trả về điền vào ô link.
  /// Upload trước khi lưu món để nếu ảnh hỏng thì biết ngay, không phải chờ
  /// tới lúc bấm Lưu mới báo lỗi.
  Future<void> _pickAndUpload(ImageSource source) async {
    try {
      final picked = await _picker.pickImage(
        source: source,
        // Giảm kích thước ngay trên máy: ảnh điện thoại thường 3-5MB,
        // vượt giới hạn 5MB của server và tải rất chậm.
        maxWidth: 1200,
        imageQuality: 85,
      );
      if (picked == null) return;

      setState(() => _uploading = true);
      final url = await _uploadService.uploadImage(picked);
      if (!mounted) return;
      setState(() {
        _imageCtrl.text = url;
        _uploading = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Đã tải ảnh lên'),
        backgroundColor: AppTheme.success,
      ));
    } catch (e) {
      if (!mounted) return;
      setState(() => _uploading = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(getErrorMessage(e)),
        backgroundColor: AppTheme.error,
      ));
    }
  }

  Future<void> _chooseSource() async {
    // Trên web phải gọi thẳng, không chèn bottom sheet vào giữa.
    // Trình duyệt chỉ cho mở hộp thoại chọn file ngay trong cử chỉ của người
    // dùng; chờ bottom sheet xong là hết hạn cử chỉ và trình duyệt chặn im lặng.
    // Trên web cũng không có "chụp ảnh mới" đúng nghĩa nên bỏ luôn lựa chọn đó.
    if (kIsWeb) {
      await _pickAndUpload(ImageSource.gallery);
      return;
    }

    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (c) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Chọn từ thư viện'),
              onTap: () => Navigator.pop(c, ImageSource.gallery),
            ),
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Chụp ảnh mới'),
              onTap: () => Navigator.pop(c, ImageSource.camera),
            ),
          ],
        ),
      ),
    );
    if (source != null) await _pickAndUpload(source);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<AdminProvider>();

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEdit ? 'Sửa món' : 'Thêm món mới'),
      ),
      body: _loading
          ? const LoadingWidget(message: 'Đang tải...')
          : Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  TextFormField(
                    controller: _nameCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Tên món *',
                      hintText: 'Ví dụ: Trà sữa trân châu',
                    ),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Vui lòng nhập tên món'
                        : null,
                  ),
                  const SizedBox(height: 14),
                  DropdownButtonFormField<int>(
                    initialValue: _categoryId,
                    decoration: const InputDecoration(labelText: 'Danh mục *'),
                    items: p.activeCategories
                        .map((c) => DropdownMenuItem(
                              value: c.id,
                              child: Text(c.name),
                            ))
                        .toList(),
                    onChanged: (v) => setState(() => _categoryId = v),
                    validator: (v) => v == null ? 'Vui lòng chọn danh mục' : null,
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _descCtrl,
                    maxLines: 2,
                    decoration: const InputDecoration(labelText: 'Mô tả'),
                  ),
                  const SizedBox(height: 18),
                  _buildImageSection(),
                  if (_isEdit)
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Đang bán',
                          style: TextStyle(fontSize: 14)),
                      subtitle: const Text('Tắt để ẩn món khỏi app khách',
                          style: TextStyle(fontSize: 11.5)),
                      value: _active,
                      activeThumbColor: AppTheme.primary,
                      onChanged: (v) => setState(() => _active = v),
                    ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Size và giá *',
                          style: TextStyle(fontWeight: FontWeight.w700)),
                      TextButton.icon(
                        onPressed: () => setState(() => _sizes.add(_SizeRow())),
                        icon: const Icon(Icons.add, size: 18),
                        label: const Text('Thêm size'),
                      ),
                    ],
                  ),
                  ..._sizes.asMap().entries.map((e) => _sizeRow(e.key)),
                  const SizedBox(height: 6),
                  const Text(
                    'Tên size không được trùng nhau. Giá phải lớn hơn 0.',
                    style: TextStyle(fontSize: 11.5, color: AppTheme.textSecondary),
                  ),
                  const SizedBox(height: 24),
                  LoadingButton(
                    label: _isEdit ? 'Lưu thay đổi' : 'Tạo món',
                    isLoading: _saving,
                    onPressed: _submit,
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
    );
  }

  /// Khu vực ảnh: xem trước + nút tải ảnh lên / đổi / gỡ.
  Widget _buildImageSection() {
    final hasImage = _imageCtrl.text.trim().isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Ảnh món', style: TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        GestureDetector(
          onTap: _uploading ? null : _chooseSource,
          child: Container(
            height: 170,
            width: double.infinity,
            decoration: BoxDecoration(
              color: AppTheme.inputFill,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: hasImage ? AppTheme.divider : AppTheme.primary.withOpacity(0.4),
                style: hasImage ? BorderStyle.solid : BorderStyle.none,
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: _uploading
                ? const Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CircularProgressIndicator(color: AppTheme.primary),
                        SizedBox(height: 10),
                        Text('Đang tải ảnh lên...',
                            style: TextStyle(fontSize: 12.5)),
                      ],
                    ),
                  )
                : hasImage
                    ? NetworkImageWidget(
                        imageUrl: _imageCtrl.text.trim(),
                        width: double.infinity,
                        height: 170,
                        fit: BoxFit.cover,
                      )
                    : const Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.add_photo_alternate_outlined,
                                size: 38, color: AppTheme.primary),
                            SizedBox(height: 8),
                            Text('Chạm để tải ảnh lên',
                                style: TextStyle(
                                    color: AppTheme.textSecondary, fontSize: 13)),
                          ],
                        ),
                      ),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            TextButton.icon(
              onPressed: _uploading ? null : _chooseSource,
              icon: const Icon(Icons.upload_outlined, size: 18),
              label: Text(hasImage ? 'Đổi ảnh khác' : 'Tải ảnh lên'),
            ),
            if (hasImage)
              TextButton.icon(
                onPressed: _uploading
                    ? null
                    : () => setState(() => _imageCtrl.clear()),
                icon: const Icon(Icons.delete_outline, size: 18),
                label: const Text('Gỡ ảnh'),
                style: TextButton.styleFrom(foregroundColor: AppTheme.error),
              ),
          ],
        ),
        const Text(
          'Nhận JPG, PNG hoặc WebP, tối đa 5MB.',
          style: TextStyle(fontSize: 11.5, color: AppTheme.textSecondary),
        ),
      ],
    );
  }

  Widget _sizeRow(int i) {
    final row = _sizes[i];
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Row(
        children: [
          Expanded(
            flex: 2,
            child: TextFormField(
              controller: row.nameCtrl,
              textCapitalization: TextCapitalization.characters,
              decoration: const InputDecoration(
                labelText: 'Size',
                hintText: 'S / M / L',
                isDense: true,
              ),
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Thiếu' : null,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            flex: 3,
            child: TextFormField(
              controller: row.priceCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Giá (đ)',
                hintText: '30000',
                isDense: true,
              ),
              validator: (v) {
                final d = double.tryParse((v ?? '').trim());
                if (d == null) return 'Số không hợp lệ';
                if (d <= 0) return 'Phải > 0';
                return null;
              },
            ),
          ),
          IconButton(
            icon: const Icon(Icons.remove_circle_outline,
                color: AppTheme.error, size: 20),
            // Backend yêu cầu ít nhất 1 size (@NotEmpty), nên chặn xoá hết.
            onPressed: _sizes.length == 1
                ? null
                : () => setState(() => _sizes.removeAt(i).dispose()),
          ),
        ],
      ),
    );
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    // Chặn trùng tên size ngay tại app để không phải chờ 400 từ server.
    final names = _sizes
        .map((s) => s.nameCtrl.text.trim().toUpperCase())
        .toList();
    if (names.toSet().length != names.length) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Có tên size bị trùng nhau'),
        backgroundColor: AppTheme.error,
      ));
      return;
    }

    setState(() => _saving = true);
    final p = context.read<AdminProvider>();
    final success = await p.saveProduct(
      id: widget.productId,
      categoryId: _categoryId!,
      name: _nameCtrl.text.trim(),
      description: _descCtrl.text.trim().isEmpty ? null : _descCtrl.text.trim(),
      imageUrl: _imageCtrl.text.trim().isEmpty ? null : _imageCtrl.text.trim(),
      active: _isEdit ? _active : null,
      sizes: [
        for (int i = 0; i < _sizes.length; i++)
          {
            'sizeName': names[i],
            'price': double.parse(_sizes[i].priceCtrl.text.trim()),
          }
      ],
    );
    if (!mounted) return;
    setState(() => _saving = false);

    if (success) {
      Navigator.pop(context, true);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(_isEdit ? 'Đã lưu thay đổi' : 'Đã tạo món mới'),
        backgroundColor: AppTheme.success,
      ));
    } else {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(p.errorMessage ?? 'Lưu thất bại'),
        backgroundColor: AppTheme.error,
      ));
    }
  }
}

/// Giữ controller cho một dòng size để không bị mất chữ khi rebuild.
class _SizeRow {
  final TextEditingController nameCtrl;
  final TextEditingController priceCtrl;

  _SizeRow({String? name, double? price})
      : nameCtrl = TextEditingController(text: name ?? ''),
        priceCtrl = TextEditingController(
            text: price == null ? '' : price.toStringAsFixed(0));

  void dispose() {
    nameCtrl.dispose();
    priceCtrl.dispose();
  }
}
