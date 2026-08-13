import 'package:flutter/material.dart';
import '../screens/auth/login_screen.dart';
import '../screens/auth/register_screen.dart';
import '../screens/main/main_screen.dart';
import '../screens/product/product_detail_screen.dart';
import '../screens/order/checkout_screen.dart';
import '../screens/order/order_detail_screen.dart';
import '../screens/order/add_address_screen.dart';
import '../screens/splash/splash_screen.dart';
import '../screens/admin/admin_home_screen.dart';

/// Tất cả tên route trong app
class AppRoutes {
  AppRoutes._();

  static const String splash = '/';
  static const String login = '/login';
  static const String register = '/register';
  static const String main = '/main';
  static const String productDetail = '/product-detail';
  static const String checkout = '/checkout';
  static const String orderDetail = '/order-detail';
  static const String addAddress = '/add-address';

  /// Khu vực quản trị - chỉ hiện lối vào khi user có role ADMIN.
  static const String admin = '/admin';
}

/// Map route đến Widget tương ứng
class AppRouter {
  AppRouter._();

  static Map<String, WidgetBuilder> get routes => {
    AppRoutes.splash: (_) => const SplashScreen(),
    AppRoutes.login: (_) => const LoginScreen(),
    AppRoutes.register: (_) => const RegisterScreen(),
    AppRoutes.main: (_) => const MainScreen(),
    AppRoutes.addAddress: (_) => const AddAddressScreen(),
    AppRoutes.admin: (_) => const AdminHomeScreen(),
  };

  /// Xử lý các route có tham số (không thể dùng Map thông thường)
  static Route<dynamic>? onGenerateRoute(RouteSettings settings) {
    switch (settings.name) {
      case AppRoutes.productDetail:
        final productId = settings.arguments as int;
        return MaterialPageRoute(
          builder: (_) => ProductDetailScreen(productId: productId),
        );
      case AppRoutes.checkout:
        return MaterialPageRoute(builder: (_) => const CheckoutScreen());
      case AppRoutes.orderDetail:
        final orderId = settings.arguments as int;
        return MaterialPageRoute(
          builder: (_) => OrderDetailScreen(orderId: orderId),
        );
      default:
        return null;
    }
  }
}
