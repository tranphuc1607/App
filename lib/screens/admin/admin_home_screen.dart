import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../utils/app_theme.dart';
import 'admin_dashboard_screen.dart';
import 'admin_orders_screen.dart';
import 'admin_catalog_screen.dart';
import 'admin_users_screen.dart';

/// Khu vực quản trị, gồm 4 tab. Chỉ tài khoản role ADMIN vào được.
///
/// Backend đã chặn sẵn bằng @PreAuthorize("hasRole('ADMIN')") nên đây là lớp
/// bảo vệ thứ hai cho giao diện: kể cả có điều hướng thẳng vào route này thì
/// user thường cũng chỉ thấy thông báo từ chối, không thấy màn hình rỗng.
class AdminHomeScreen extends StatefulWidget {
  const AdminHomeScreen({super.key});

  @override
  State<AdminHomeScreen> createState() => _AdminHomeScreenState();
}

class _AdminHomeScreenState extends State<AdminHomeScreen> {
  int _index = 0;

  static const _titles = [
    'Tổng quan',
    'Quản lý đơn hàng',
    'Quản lý thực đơn',
    'Quản lý người dùng',
  ];

  final _screens = const [
    AdminDashboardScreen(),
    AdminOrdersScreen(),
    AdminCatalogScreen(),
    AdminUsersScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;

    if (user == null || !user.isAdmin) {
      return Scaffold(
        appBar: AppBar(title: const Text('Quản trị')),
        body: const Center(
          child: Padding(
            padding: EdgeInsets.all(32),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.lock_outline, size: 64, color: AppTheme.textHint),
                SizedBox(height: 16),
                Text(
                  'Khu vực này chỉ dành cho quản trị viên',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppTheme.textSecondary),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(_titles[_index]),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Center(
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppTheme.secondary.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text('ADMIN',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.secondary,
                    )),
              ),
            ),
          ),
        ],
      ),
      body: IndexedStack(index: _index, children: _screens),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _index,
        onTap: (i) => setState(() => _index = i),
        type: BottomNavigationBarType.fixed,
        selectedItemColor: AppTheme.primary,
        unselectedItemColor: AppTheme.textSecondary,
        selectedFontSize: 11,
        unselectedFontSize: 11,
        items: const [
          BottomNavigationBarItem(
              icon: Icon(Icons.insights_outlined), label: 'Tổng quan'),
          BottomNavigationBarItem(
              icon: Icon(Icons.receipt_long_outlined), label: 'Đơn hàng'),
          BottomNavigationBarItem(
              icon: Icon(Icons.local_cafe_outlined), label: 'Thực đơn'),
          BottomNavigationBarItem(
              icon: Icon(Icons.people_outline), label: 'Người dùng'),
        ],
      ),
    );
  }
}
