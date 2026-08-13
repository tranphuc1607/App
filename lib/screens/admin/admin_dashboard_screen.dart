import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/admin_provider.dart';
import '../../models/dashboard_stats.dart';
import '../../utils/app_theme.dart';
import '../../utils/format_utils.dart';
import '../../widgets/common_widgets.dart';

/// Dashboard admin: doanh thu, số đơn theo trạng thái, doanh thu theo tháng.
class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AdminProvider>().loadDashboard();
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<AdminProvider>();

    if (p.isLoading && p.stats == null) {
      return const LoadingWidget(message: 'Đang tải thống kê...');
    }
    if (p.errorMessage != null && p.stats == null) {
      return AppErrorWidget(
        message: p.errorMessage!,
        onRetry: () => context.read<AdminProvider>().loadDashboard(),
      );
    }
    final s = p.stats;
    if (s == null) {
      return const EmptyWidget(
        icon: Icons.bar_chart,
        message: 'Chưa có số liệu',
      );
    }

    return RefreshIndicator(
      onRefresh: () => context.read<AdminProvider>().loadDashboard(),
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _revenueCard(s),
          const SizedBox(height: 16),
          const Text('Đơn hàng',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          const SizedBox(height: 10),
          _statGrid(s),
          const SizedBox(height: 20),
          const Text('Doanh thu theo tháng',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          const SizedBox(height: 10),
          _monthlyChart(s),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _revenueCard(DashboardStats s) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppTheme.primary, AppTheme.primaryDark],
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Tổng doanh thu',
              style: TextStyle(color: Colors.white70, fontSize: 13)),
          const SizedBox(height: 6),
          Text(
            formatCurrency(s.totalRevenue),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 28,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          const Text('Chỉ tính đơn đã giao thành công',
              style: TextStyle(color: Colors.white70, fontSize: 11)),
          const Divider(color: Colors.white24, height: 24),
          Row(
            children: [
              _miniStat(Icons.receipt_long, '${s.totalOrders}', 'đơn hàng'),
              const SizedBox(width: 24),
              _miniStat(Icons.people_outline, '${s.totalUsers}', 'người dùng'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _miniStat(IconData icon, String value, String label) {
    return Row(
      children: [
        Icon(icon, color: Colors.white, size: 18),
        const SizedBox(width: 6),
        Text(value,
            style: const TextStyle(
                color: Colors.white, fontWeight: FontWeight.w700, fontSize: 16)),
        const SizedBox(width: 4),
        Text(label,
            style: const TextStyle(color: Colors.white70, fontSize: 12)),
      ],
    );
  }

  Widget _statGrid(DashboardStats s) {
    final items = [
      _Stat('Chờ xác nhận', s.pendingOrders, AppTheme.warning, Icons.schedule),
      _Stat('Đang pha chế', s.otherOrders, AppTheme.secondary, Icons.coffee_maker_outlined),
      _Stat('Đang giao', s.deliveringOrders, AppTheme.primary, Icons.delivery_dining),
      _Stat('Đã giao', s.deliveredOrders, AppTheme.success, Icons.check_circle_outline),
      _Stat('Đã huỷ', s.cancelledOrders, AppTheme.error, Icons.cancel_outlined),
    ];
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: items.map((it) {
        return Container(
          width: (MediaQuery.of(context).size.width - 42) / 2,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppTheme.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppTheme.divider),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: it.color.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(it.icon, color: it.color, size: 20),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${it.value}',
                        style: const TextStyle(
                            fontSize: 18, fontWeight: FontWeight.w700)),
                    Text(it.label,
                        style: const TextStyle(
                            fontSize: 11, color: AppTheme.textSecondary)),
                  ],
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  /// Biểu đồ cột đơn giản vẽ bằng Container - không cần thêm thư viện.
  Widget _monthlyChart(DashboardStats s) {
    final entries = s.monthlyRevenue.entries.toList()
      ..sort((a, b) => a.key.compareTo(b.key));
    if (entries.isEmpty) {
      return const Text('Chưa có dữ liệu',
          style: TextStyle(color: AppTheme.textSecondary));
    }
    final maxVal = entries.map((e) => e.value).fold<double>(0, (a, b) => a > b ? a : b);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.divider),
      ),
      child: Column(
        children: entries.map((e) {
          final ratio = maxVal == 0 ? 0.0 : e.value / maxVal;
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 5),
            child: Row(
              children: [
                SizedBox(
                  width: 54,
                  child: Text(e.key,
                      style: const TextStyle(
                          fontSize: 11, color: AppTheme.textSecondary)),
                ),
                Expanded(
                  child: Stack(
                    children: [
                      Container(
                        height: 18,
                        decoration: BoxDecoration(
                          color: AppTheme.inputFill,
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                      FractionallySizedBox(
                        widthFactor: ratio == 0 ? 0.008 : ratio,
                        child: Container(
                          height: 18,
                          decoration: BoxDecoration(
                            color: AppTheme.primary,
                            borderRadius: BorderRadius.circular(6),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  width: 78,
                  child: Text(
                    formatCurrency(e.value),
                    textAlign: TextAlign.right,
                    style: const TextStyle(fontSize: 11),
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _Stat {
  final String label;
  final int value;
  final Color color;
  final IconData icon;
  _Stat(this.label, this.value, this.color, this.icon);
}
