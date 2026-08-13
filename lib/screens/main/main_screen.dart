import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/cart_provider.dart';
import '../../widgets/common_widgets.dart';
import '../home/home_screen.dart';
import '../cart/cart_screen.dart';
import '../order/order_history_screen.dart';
import '../profile/profile_screen.dart';

/// Màn hình chính - chứa BottomNavigationBar với 4 tab:
/// Home | Cart | Orders | Profile
///
/// Tìm kiếm không còn là tab riêng: ô tìm kiếm nằm ngay đầu Trang chủ
/// và kết quả hiện tại chỗ, đỡ một lần chuyển tab.
class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _currentIndex = 0;

  // Danh sách các tab
  final List<Widget> _screens = [
    const HomeScreen(),
    const CartScreen(),
    const OrderHistoryScreen(),
    const ProfileScreen(),
  ];

  @override
  void initState() {
    super.initState();
    // Tải giỏ hàng khi vào màn hình chính
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<CartProvider>().loadCart();
    });
  }

  void _onTabTapped(int index) {
    setState(() => _currentIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    // Lắng nghe số lượng sản phẩm trong giỏ để hiển thị badge
    final cartCount = context.watch<CartProvider>().itemCount;

    return Scaffold(
      // IndexedStack giữ nguyên state của mỗi tab khi chuyển tab
      body: IndexedStack(
        index: _currentIndex,
        children: _screens,
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: _onTabTapped,
        items: [
          const BottomNavigationBarItem(
            icon: Icon(Icons.home_outlined),
            activeIcon: Icon(Icons.home),
            label: 'Trang chủ',
          ),
          // Tab giỏ hàng có badge số lượng
          BottomNavigationBarItem(
            icon: BadgeWidget(
              count: cartCount,
              child: const Icon(Icons.shopping_cart_outlined),
            ),
            activeIcon: BadgeWidget(
              count: cartCount,
              child: const Icon(Icons.shopping_cart),
            ),
            label: 'Giỏ hàng',
          ),
          const BottomNavigationBarItem(
            icon: Icon(Icons.receipt_long_outlined),
            activeIcon: Icon(Icons.receipt_long),
            label: 'Đơn hàng',
          ),
          const BottomNavigationBarItem(
            icon: Icon(Icons.person_outline),
            activeIcon: Icon(Icons.person),
            label: 'Cá nhân',
          ),
        ],
      ),
    );
  }
}
