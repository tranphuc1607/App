import 'package:flutter/material.dart';
import '../services/address_data_service.dart';
import '../utils/app_theme.dart';

/// Giá trị đặc biệt trả về từ bảng chọn.
class AdminUnitPickerResult {
  /// Người dùng chọn "Nhập tay" khi không tải được danh sách.
  static const int manualCode = -1;
}

/// Bảng chọn đơn vị hành chính, có ô gõ để lọc.
///
/// Gõ "h" sẽ ra các tỉnh bắt đầu bằng H trước, rồi mới tới các tỉnh có chữ h
/// ở giữa. Gõ không dấu vẫn tìm được: "ha noi" ra "Hà Nội".
///
/// Trả về đơn vị được chọn, hoặc null nếu người dùng đóng bảng.
Future<AdminUnit?> showAdminUnitPicker({
  required BuildContext context,
  required String title,
  required Future<List<AdminUnit>> Function() loader,
  String? currentName,
}) {
  return showModalBottomSheet<AdminUnit>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _PickerSheet(
      title: title,
      loader: loader,
      currentName: currentName,
    ),
  );
}

class _PickerSheet extends StatefulWidget {
  final String title;
  final Future<List<AdminUnit>> Function() loader;
  final String? currentName;

  const _PickerSheet({
    required this.title,
    required this.loader,
    this.currentName,
  });

  @override
  State<_PickerSheet> createState() => _PickerSheetState();
}

class _PickerSheetState extends State<_PickerSheet> {
  final _searchController = TextEditingController();

  List<AdminUnit> _all = [];
  bool _loading = true;
  String? _error;
  String _keyword = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await widget.loader();
      if (mounted) setState(() { _all = data; _loading = false; });
    } catch (_) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = 'Không tải được danh sách. Kiểm tra kết nối mạng rồi thử lại,\n'
              'hoặc đóng bảng này để tự nhập.';
        });
      }
    }
  }

  /// Lọc theo từ khoá: ưu tiên đơn vị BẮT ĐẦU bằng từ khoá, sau đó mới đến
  /// đơn vị chỉ chứa từ khoá ở giữa.
  List<AdminUnit> get _filtered {
    final kw = removeDiacritics(_keyword.trim()).toLowerCase();
    if (kw.isEmpty) return _all;

    // Từ khoá 1-2 ký tự thì chỉ khớp đầu tên. Nếu cho khớp giữa chuỗi,
    // gõ "h" sẽ lôi cả "Tỉnh Cao Bằng" vào vì chữ "tỉnh" có chữ h.
    final prefixOnly = kw.length < 3;

    final starts = <AdminUnit>[];
    final contains = <AdminUnit>[];
    for (final u in _all) {
      // So với tên lõi (đã cắt "Tỉnh"/"Thành phố") nên gõ "h" ra Hà Nội,
      // Hà Giang, Hải Phòng... chứ không ra toàn bộ danh sách.
      final core = u.searchKey;
      if (core.startsWith(kw)) {
        starts.add(u);
      } else if (!prefixOnly && (core.contains(kw) || u.fullKey.contains(kw))) {
        // Nhánh này để gõ đầy đủ "thanh pho ha noi" vẫn tìm thấy
        contains.add(u);
      }
    }
    return [...starts, ...contains];
  }

  @override
  Widget build(BuildContext context) {
    // Chừa chỗ cho bàn phím để danh sách không bị che
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: DraggableScrollableSheet(
        initialChildSize: 0.85,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        expand: false,
        builder: (context, scrollController) {
          return Container(
            decoration: const BoxDecoration(
              color: AppTheme.surface,
              borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
            ),
            child: Column(
              children: [
                const SizedBox(height: 10),
                Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppTheme.divider,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          widget.title,
                          style: const TextStyle(
                              fontSize: 16.5, fontWeight: FontWeight.w700),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () => Navigator.pop(context),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                  child: TextField(
                    controller: _searchController,
                    autofocus: true,
                    onChanged: (v) => setState(() => _keyword = v),
                    decoration: InputDecoration(
                      hintText: 'Gõ để tìm nhanh...',
                      prefixIcon: const Icon(Icons.search, size: 20),
                      isDense: true,
                      suffixIcon: _keyword.isEmpty
                          ? null
                          : IconButton(
                              icon: const Icon(Icons.close, size: 18),
                              onPressed: () {
                                _searchController.clear();
                                setState(() => _keyword = '');
                              },
                            ),
                    ),
                  ),
                ),
                const Divider(height: 1),
                Expanded(child: _buildBody(scrollController)),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildBody(ScrollController controller) {
    if (_loading) {
      return const Center(
        child: CircularProgressIndicator(color: AppTheme.primary),
      );
    }
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.cloud_off, size: 46, color: AppTheme.textHint),
              const SizedBox(height: 14),
              Text(_error!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppTheme.textSecondary)),
              const SizedBox(height: 18),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  ElevatedButton(onPressed: _load, child: const Text('Thử lại')),
                  const SizedBox(width: 10),
                  // Lối thoát: không có mạng vẫn phải đặt hàng được
                  OutlinedButton(
                    onPressed: () => Navigator.pop(
                      context,
                      const AdminUnit(
                          code: AdminUnitPickerResult.manualCode, name: ''),
                    ),
                    child: const Text('Nhập tay'),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    }

    final items = _filtered;
    if (items.isEmpty) {
      return Center(
        child: Text('Không tìm thấy "${_keyword.trim()}"',
            style: const TextStyle(color: AppTheme.textSecondary)),
      );
    }

    return ListView.separated(
      controller: controller,
      itemCount: items.length,
      separatorBuilder: (_, __) => const Divider(height: 1, indent: 16),
      itemBuilder: (context, i) {
        final u = items[i];
        final selected = u.name == widget.currentName;
        return ListTile(
          dense: true,
          title: Text(
            u.name,
            style: TextStyle(
              fontSize: 14.5,
              fontWeight: selected ? FontWeight.w700 : FontWeight.normal,
              color: selected ? AppTheme.primary : AppTheme.textPrimary,
            ),
          ),
          trailing: selected
              ? const Icon(Icons.check, color: AppTheme.primary, size: 20)
              : null,
          onTap: () => Navigator.pop(context, u),
        );
      },
    );
  }
}
