import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/admin_provider.dart';
import '../../models/order_model.dart';
import '../../utils/app_theme.dart';
import '../../utils/format_utils.dart';
import '../../widgets/common_widgets.dart';

/// Quản lý đơn hàng: xem tất cả đơn, lọc theo trạng thái, đổi trạng thái.
class AdminOrdersScreen extends StatefulWidget {
  const AdminOrdersScreen({super.key});

  @override
  State<AdminOrdersScreen> createState() => _AdminOrdersScreenState();
}

class _AdminOrdersScreenState extends State<AdminOrdersScreen> {
  // null = tất cả
  String? _filter;

  static const _filters = <String, String>{
    'PENDING': 'Chờ xác nhận',
    'CONFIRMED': 'Đã xác nhận',
    'PREPARING': 'Đang pha chế',
    'DELIVERING': 'Đang giao',
    'DELIVERED': 'Đã giao',
    'CANCELLED': 'Đã huỷ',
  };

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AdminProvider>().loadOrders();
    });
  }

  void _select(String? status) {
    setState(() => _filter = status);
    context.read<AdminProvider>().loadOrders(status: status);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<AdminProvider>();

    return Column(
      children: [
        _dateBar(p),
        _filterBar(),
        Expanded(child: _body(p)),
      ],
    );
  }

  /// Thanh chọn thời gian. Áp dụng cho mọi tab trạng thái.
  /// Hai chế độ: xem một ngày (có nút lùi/tiến) hoặc một khoảng tự chọn.
  Widget _dateBar(AdminProvider p) {
    final today = p.isViewingToday;
    final range = p.isRangeMode;

    return Container(
      color: AppTheme.surface,
      padding: const EdgeInsets.fromLTRB(6, 8, 6, 0),
      child: Row(
        children: [
          // Ở chế độ khoảng thì lùi/tiến từng ngày không còn ý nghĩa
          if (range)
            const SizedBox(width: 48)
          else
            IconButton(
              tooltip: 'Ngày trước',
              icon: const Icon(Icons.chevron_left),
              onPressed: () => context.read<AdminProvider>().previousDay(),
            ),
          Expanded(
            child: InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: () => _openTimeMenu(p),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                            range
                                ? Icons.date_range_outlined
                                : Icons.calendar_today_outlined,
                            size: 15),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            range
                                ? _rangeLabel(p.rangeFrom!, p.rangeTo!)
                                : _dateLabel(p.orderDate),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontWeight: FontWeight.w700, fontSize: 14.5),
                          ),
                        ),
                        const SizedBox(width: 4),
                        const Icon(Icons.expand_more, size: 17),
                      ],
                    ),
                    Text(
                      range
                          ? '${_countDays(p.rangeFrom!, p.rangeTo!)} ngày'
                          : _weekday(p.orderDate),
                      style: const TextStyle(
                          fontSize: 11.5, color: AppTheme.textSecondary),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (range)
            IconButton(
              tooltip: 'Bỏ lọc khoảng, về hôm nay',
              icon: const Icon(Icons.close, size: 20),
              onPressed: () => context.read<AdminProvider>().clearRange(),
            )
          else
            IconButton(
              // Không cho xem tương lai: đang ở hôm nay thì nút này tắt.
              tooltip: today ? 'Đang ở hôm nay' : 'Ngày sau',
              icon: Icon(Icons.chevron_right,
                  color: today ? AppTheme.textHint : null),
              onPressed:
                  today ? null : () => context.read<AdminProvider>().nextDay(),
            ),
        ],
      ),
    );
  }

  String _rangeLabel(DateTime from, DateTime to) =>
      '${_two(from.day)}/${_two(from.month)} - ${_two(to.day)}/${_two(to.month)}/${to.year}';

  int _countDays(DateTime from, DateTime to) =>
      to.difference(from).inDays + 1;

  /// Bảng chọn nhanh khoảng thời gian, kèm lối vào bộ chọn tự do.
  Future<void> _openTimeMenu(AdminProvider p) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    await showModalBottomSheet<void>(
      context: context,
      builder: (sheetCtx) {
        Widget item(IconData icon, String label, VoidCallback onTap,
                {String? sub}) =>
            ListTile(
              leading: Icon(icon, size: 20),
              title: Text(label, style: const TextStyle(fontSize: 14.5)),
              subtitle: sub == null
                  ? null
                  : Text(sub, style: const TextStyle(fontSize: 11.5)),
              onTap: () {
                Navigator.pop(sheetCtx);
                onTap();
              },
            );

        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(16, 14, 16, 6),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text('Lọc theo thời gian',
                      style: TextStyle(
                          fontWeight: FontWeight.w700, fontSize: 15.5)),
                ),
              ),
              item(Icons.today_outlined, 'Hôm nay',
                  () => context.read<AdminProvider>().goToToday()),
              item(
                  Icons.history,
                  'Hôm qua',
                  () => context.read<AdminProvider>().loadOrders(
                      status: _filter,
                      date: today.subtract(const Duration(days: 1)))),
              item(
                  Icons.date_range_outlined,
                  '7 ngày qua',
                  () => context.read<AdminProvider>().setDateRange(
                      today.subtract(const Duration(days: 6)), today)),
              item(
                  Icons.date_range_outlined,
                  '30 ngày qua',
                  () => context.read<AdminProvider>().setDateRange(
                      today.subtract(const Duration(days: 29)), today)),
              item(
                  Icons.calendar_month_outlined,
                  'Tháng này',
                  () => context.read<AdminProvider>().setDateRange(
                      DateTime(today.year, today.month, 1), today)),
              const Divider(height: 1),
              item(Icons.event_outlined, 'Chọn một ngày cụ thể...',
                  () => _pickDate(p)),
              item(Icons.tune, 'Chọn khoảng thời gian tự do...',
                  () => _pickRange(p), sub: 'Từ ngày - đến ngày'),
              const SizedBox(height: 8),
            ],
          ),
        );
      },
    );
  }

  Future<void> _pickRange(AdminProvider p) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(now.year - 2),
      // Không cho chọn tương lai
      lastDate: today,
      initialDateRange: p.isRangeMode
          ? DateTimeRange(start: p.rangeFrom!, end: p.rangeTo!)
          : DateTimeRange(
              start: today.subtract(const Duration(days: 6)), end: today),
      helpText: 'Chọn khoảng thời gian',
      cancelText: 'Huỷ',
      confirmText: 'Áp dụng',
      saveText: 'Áp dụng',
    );
    if (picked != null && mounted) {
      context.read<AdminProvider>().setDateRange(picked.start, picked.end);
    }
  }

  String _two(int n) => n.toString().padLeft(2, '0');

  String _dateLabel(DateTime d) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final diff = today.difference(DateTime(d.year, d.month, d.day)).inDays;
    if (diff == 0) return 'Hôm nay';
    if (diff == 1) return 'Hôm qua';
    return '${_two(d.day)}/${_two(d.month)}/${d.year}';
  }

  String _weekday(DateTime d) {
    const names = ['Thứ hai', 'Thứ ba', 'Thứ tư', 'Thứ năm', 'Thứ sáu', 'Thứ bảy', 'Chủ nhật'];
    return '${names[d.weekday - 1]}, ${_two(d.day)}/${_two(d.month)}/${d.year}';
  }

  Future<void> _pickDate(AdminProvider p) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: p.orderDate,
      firstDate: DateTime(now.year - 2),
      // Chặn chọn ngày tương lai ngay trong lịch
      lastDate: DateTime(now.year, now.month, now.day),
      helpText: 'Chọn ngày xem đơn',
      cancelText: 'Huỷ',
      confirmText: 'Chọn',
    );
    if (picked != null && mounted) {
      context.read<AdminProvider>().loadOrders(status: _filter, date: picked);
    }
  }

  Widget _filterBar() {
    final chips = <Widget>[
      _chip(null, 'Tất cả'),
      ..._filters.entries.map((e) => _chip(e.key, e.value)),
    ];
    return Container(
      color: AppTheme.surface,
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Row(children: chips),
      ),
    );
  }

  Widget _chip(String? value, String label) {
    final selected = _filter == value;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => _select(value),
        selectedColor: AppTheme.primary,
        labelStyle: TextStyle(
          color: selected ? Colors.white : AppTheme.textPrimary,
          fontSize: 12,
          fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
        ),
        backgroundColor: AppTheme.inputFill,
        side: BorderSide.none,
      ),
    );
  }

  Widget _body(AdminProvider p) {
    if (p.isLoading && p.orders.isEmpty) {
      return const LoadingWidget(message: 'Đang tải đơn hàng...');
    }
    if (p.errorMessage != null && p.orders.isEmpty) {
      return AppErrorWidget(
        message: p.errorMessage!,
        onRetry: () => _select(_filter),
      );
    }
    if (p.orders.isEmpty) {
      final st = _filter == null ? '' : ' ở trạng thái "${_filters[_filter]}"';
      final when = p.isRangeMode
          ? 'Khoảng ${_rangeLabel(p.rangeFrom!, p.rangeTo!)}'
          : _dateLabel(p.orderDate);
      return EmptyWidget(
        icon: Icons.receipt_long_outlined,
        message: '$when chưa có đơn hàng nào$st',
        // Lối tắt quay về hôm nay khi đang lạc ở ngày cũ hoặc khoảng cũ
        actionLabel: p.isViewingToday ? null : 'Về hôm nay',
        onAction: p.isViewingToday
            ? null
            : () => context.read<AdminProvider>().goToToday(),
      );
    }
    return RefreshIndicator(
      onRefresh: () async => _select(_filter),
      child: ListView.builder(
        padding: const EdgeInsets.all(12),
        itemCount: p.orders.length,
        itemBuilder: (_, i) => _orderCard(p.orders[i]),
      ),
    );
  }

  Widget _orderCard(Order o) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.divider),
      ),
      child: Theme(
        // Bỏ đường kẻ mặc định của ExpansionTile
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
          title: Row(
            children: [
              Text('#${o.id}',
                  style: const TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(o.userFullName,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 13)),
              ),
              _statusBadge(o.status),
            ],
          ),
          subtitle: Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              '${formatCurrency(o.totalAmount)} · ${o.paymentMethodLabel}',
              style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
            ),
          ),
          children: [
            _row(Icons.person_outline, o.recipientName),
            _row(Icons.phone_outlined, o.recipientPhone),
            _row(Icons.location_on_outlined, o.deliveryAddress),
            if (o.note != null && o.note!.isNotEmpty)
              _row(Icons.edit_note, o.note!),
            const Divider(height: 18),
            ...o.items.map((it) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${it.productName} (${it.sizeName})'
                          '${it.toppingName != null ? ' + ${it.toppingName}' : ''}',
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                      Text('x${it.quantity}',
                          style: const TextStyle(
                              fontSize: 12, color: AppTheme.textSecondary)),
                      const SizedBox(width: 10),
                      Text(formatCurrency(it.subtotal),
                          style: const TextStyle(fontSize: 12)),
                    ],
                  ),
                )),
            const SizedBox(height: 12),
            _statusActions(o),
          ],
        ),
      ),
    );
  }

  Widget _row(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 15, color: AppTheme.textSecondary),
          const SizedBox(width: 8),
          Expanded(
            child: Text(text, style: const TextStyle(fontSize: 12.5)),
          ),
        ],
      ),
    );
  }

  Widget _statusBadge(OrderStatus s) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: Color(s.colorValue).withOpacity(0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        s.label,
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w600,
          color: Color(s.colorValue),
        ),
      ),
    );
  }

  /// Các bước chuyển trạng thái hợp lệ tiếp theo.
  /// Đơn đã huỷ thì backend từ chối mọi cập nhật nên không hiện nút.
  List<String> _nextStates(OrderStatus s) {
    switch (s) {
      case OrderStatus.pending:
        return ['CONFIRMED', 'CANCELLED'];
      case OrderStatus.confirmed:
        return ['PREPARING', 'CANCELLED'];
      case OrderStatus.preparing:
        return ['DELIVERING', 'CANCELLED'];
      case OrderStatus.delivering:
        return ['DELIVERED', 'CANCELLED'];
      case OrderStatus.delivered:
      case OrderStatus.cancelled:
        return [];
    }
  }

  Widget _statusActions(Order o) {
    final next = _nextStates(o.status);
    if (next.isEmpty) {
      return Text(
        o.status == OrderStatus.cancelled
            ? 'Đơn đã huỷ, không thể cập nhật'
            : 'Đơn đã hoàn tất',
        style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
      );
    }
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: next.map((st) {
        final isCancel = st == 'CANCELLED';
        return SizedBox(
          height: 34,
          child: ElevatedButton(
            onPressed: () => _confirmChange(o, st),
            style: ElevatedButton.styleFrom(
              backgroundColor: isCancel ? AppTheme.error : AppTheme.primary,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              textStyle: const TextStyle(fontSize: 12.5),
            ),
            child: Text(isCancel ? 'Huỷ đơn' : _filters[st] ?? st),
          ),
        );
      }).toList(),
    );
  }

  Future<void> _confirmChange(Order o, String status) async {
    final label = _filters[status] ?? status;
    if (status == 'CANCELLED') {
      final ok = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: const Text('Huỷ đơn hàng?'),
          content: Text('Đơn #${o.id} sẽ bị huỷ và không thể cập nhật lại.'),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(c, false),
                child: const Text('Không')),
            TextButton(
              onPressed: () => Navigator.pop(c, true),
              child: const Text('Huỷ đơn',
                  style: TextStyle(color: AppTheme.error)),
            ),
          ],
        ),
      );
      if (ok != true) return;
    }
    if (!mounted) return;

    final p = context.read<AdminProvider>();
    final success = await p.changeOrderStatus(o.id, status);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(success
            ? 'Đơn #${o.id} → $label'
            : (p.errorMessage ?? 'Cập nhật thất bại')),
        backgroundColor: success ? AppTheme.success : AppTheme.error,
      ),
    );
  }
}
