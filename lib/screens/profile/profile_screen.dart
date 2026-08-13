import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/order_provider.dart';
import '../../utils/app_theme.dart';
import '../../routes/app_routes.dart';
import '../../widgets/common_widgets.dart';
import '../../models/user_model.dart';

/// Màn hình Profile - Thông tin cá nhân, địa chỉ, đăng xuất
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();

    if (!authProvider.isAuthenticated) {
      return Scaffold(
        appBar: AppBar(title: const Text('Tài khoản')),
        body: EmptyWidget(
          message: 'Đăng nhập để xem thông tin cá nhân',
          icon: Icons.person_outline,
          actionLabel: 'Đăng nhập',
          onAction: () => Navigator.pushNamed(context, AppRoutes.login),
        ),
      );
    }

    final user = authProvider.user!;

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text('Tài khoản'),
        automaticallyImplyLeading: false,
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            // ====== Header: Avatar + Tên ======
            _buildProfileHeader(user),
            const SizedBox(height: 16),

            // ====== Menu items ======
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                children: [
                  // Khu vực quản trị - chỉ hiện với tài khoản role ADMIN.
                  // Khách hàng thường không thấy mục này.
                  if (user.isAdmin) ...[
                    _buildMenuSection(
                      title: 'Quản trị',
                      items: [
                        _MenuItem(
                          icon: Icons.admin_panel_settings_outlined,
                          label: 'Trang quản trị',
                          onTap: () =>
                              Navigator.pushNamed(context, AppRoutes.admin),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                  ],

                  // Thông tin cá nhân
                  _buildMenuSection(
                    title: 'Tài khoản',
                    items: [
                      _MenuItem(
                        icon: Icons.person_outline,
                        label: 'Thông tin cá nhân',
                        onTap: () => _showProfileInfo(context, user),
                      ),
                      _MenuItem(
                        icon: Icons.location_on_outlined,
                        label: 'Địa chỉ giao hàng',
                        onTap: () => _showAddresses(context),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // Đơn hàng
                  _buildMenuSection(
                    title: 'Đơn hàng',
                    items: [
                      _MenuItem(
                        icon: Icons.receipt_long_outlined,
                        label: 'Lịch sử đơn hàng',
                        onTap: () => _goToOrders(context),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // Thông tin app
                  _buildMenuSection(
                    title: 'Ứng dụng',
                    items: [
                      _MenuItem(
                        icon: Icons.info_outline,
                        label: 'Về ứng dụng',
                        onTap: () => _showAbout(context),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),

                  // Nút đăng xuất
                  OutlinedButton.icon(
                    onPressed: () => _confirmLogout(context, authProvider),
                    icon: const Icon(Icons.logout, color: AppTheme.error),
                    label: const Text(
                      'Đăng xuất',
                      style: TextStyle(color: AppTheme.error),
                    ),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: AppTheme.error),
                      minimumSize: const Size(double.infinity, 50),
                    ),
                  ),
                  const SizedBox(height: 32),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Header: Avatar chữ cái đầu + Tên + Email
  Widget _buildProfileHeader(UserModel user) {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [AppTheme.primary, Color(0xFFFF9A7A)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 30),
      child: Column(
        children: [
          // Avatar
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.15),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Center(
              child: Text(
                user.fullName.isNotEmpty
                    ? user.fullName[0].toUpperCase()
                    : 'U',
                style: const TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.primary,
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          // Tên
          Text(
            user.fullName,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          // Email
          Text(
            user.email,
            style: const TextStyle(color: Colors.white70, fontSize: 14),
          ),
          if (user.phone != null && user.phone!.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(
              user.phone!,
              style: const TextStyle(color: Colors.white70, fontSize: 13),
            ),
          ],
          const SizedBox(height: 12),
          // Badge Role
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              user.role == 'ADMIN' ? '👑 Quản trị viên' : '🛒 Khách hàng',
              style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMenuSection({required String title, required List<_MenuItem> items}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 6),
          child: Text(
            title.toUpperCase(),
            style: const TextStyle(
              color: AppTheme.textHint,
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.8,
            ),
          ),
        ),
        Container(
          decoration: BoxDecoration(
            color: AppTheme.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppTheme.divider),
          ),
          child: Column(
            children: items.asMap().entries.map((entry) {
              final i = entry.key;
              final item = entry.value;
              return Column(
                children: [
                  ListTile(
                    leading: Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: AppTheme.primary.withOpacity(0.08),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(item.icon, color: AppTheme.primary, size: 20),
                    ),
                    title: Text(item.label, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
                    trailing: const Icon(Icons.arrow_forward_ios, size: 14, color: AppTheme.textHint),
                    onTap: item.onTap,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
                  ),
                  if (i < items.length - 1) const Divider(height: 1, indent: 64),
                ],
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  void _showProfileInfo(BuildContext context, UserModel user) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Center(
              child: Text(
                'Thông tin cá nhân',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
              ),
            ),
            const SizedBox(height: 20),
            _infoRow(Icons.person, 'Họ và tên', user.fullName),
            _infoRow(Icons.email_outlined, 'Email', user.email),
            if (user.phone != null) _infoRow(Icons.phone_outlined, 'Số điện thoại', user.phone!),
            _infoRow(Icons.shield_outlined, 'Vai trò', user.role == 'ADMIN' ? 'Quản trị viên' : 'Khách hàng'),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  Widget _infoRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(icon, size: 18, color: AppTheme.primary),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12)),
              Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
            ],
          ),
        ],
      ),
    );
  }

  void _showAddresses(BuildContext context) {
    final orderProvider = context.read<OrderProvider>();
    orderProvider.loadAddresses();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) {
          final addrs = orderProvider.addresses;
          return Container(
            padding: const EdgeInsets.all(20),
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(ctx).size.height * 0.7,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Text('Địa chỉ giao hàng',
                        style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                    const Spacer(),
                    TextButton.icon(
                      onPressed: () {
                        Navigator.pop(ctx);
                        Navigator.pushNamed(context, AppRoutes.addAddress).then((_) {
                          orderProvider.loadAddresses();
                        });
                      },
                      icon: const Icon(Icons.add, size: 16),
                      label: const Text('Thêm'),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (addrs.isEmpty)
                  const Center(
                    child: Text('Chưa có địa chỉ nào', style: TextStyle(color: AppTheme.textSecondary)),
                  )
                else
                  Expanded(
                    child: ListView.builder(
                      itemCount: addrs.length,
                      itemBuilder: (_, i) {
                        final addr = addrs[i];
                        return ListTile(
                          leading: Icon(
                            addr.isDefault ? Icons.location_on : Icons.location_on_outlined,
                            color: addr.isDefault ? AppTheme.primary : AppTheme.textSecondary,
                          ),
                          title: Text(addr.recipientName),
                          subtitle: Text(addr.fullAddress, maxLines: 2, overflow: TextOverflow.ellipsis),
                          trailing: addr.isDefault
                              ? Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: AppTheme.primary.withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: const Text('Mặc định',
                                      style: TextStyle(color: AppTheme.primary, fontSize: 11)),
                                )
                              : TextButton(
                                  onPressed: () async {
                                    await orderProvider.setDefaultAddress(addr.id);
                                    setState(() {});
                                  },
                                  child: const Text('Đặt mặc định', style: TextStyle(fontSize: 11)),
                                ),
                        );
                      },
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  void _goToOrders(BuildContext context) {
    // Switch to Orders tab (index 3) trong MainScreen
    // Dùng Navigator để chuyển nếu cần
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Chuyển đến tab Đơn hàng')),
    );
  }

  void _showAbout(BuildContext context) {
    showAboutDialog(
      context: context,
      applicationName: 'DrinkOrder',
      applicationVersion: '1.0.0',
      applicationLegalese: '© 2026 BTL Flutter + Spring Boot',
      children: [
        const Text('Ứng dụng đặt đồ uống trực tuyến\nXây dựng với Flutter & Spring Boot'),
      ],
    );
  }

  Future<void> _confirmLogout(BuildContext context, AuthProvider authProvider) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Đăng xuất?'),
        content: const Text('Bạn có chắc muốn đăng xuất không?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Hủy')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.error),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Đăng xuất'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await authProvider.logout();
      if (!context.mounted) return;
      Navigator.pushNamedAndRemoveUntil(context, AppRoutes.login, (_) => false);
    }
  }
}

/// Data class cho menu item
class _MenuItem {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _MenuItem({required this.icon, required this.label, required this.onTap});
}
