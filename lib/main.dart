import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';
import 'providers/auth_provider.dart';
import 'providers/cart_provider.dart';
import 'providers/product_provider.dart';
import 'providers/order_provider.dart';
import 'providers/admin_provider.dart';
import 'routes/app_routes.dart';
import 'services/api_client.dart';
import 'utils/app_navigator.dart';
import 'utils/app_theme.dart';

/// Entry point của ứng dụng DrinkOrder.
/// Khởi tạo:
///   - ApiClient (Dio + JWT interceptor)
///   - Providers (AuthProvider, CartProvider, ProductProvider, OrderProvider)
///   - Theme và Routes
void main() {
  // Khởi tạo Dio client trước khi chạy app
  ApiClient().init();

  // Token hết hạn: dọn phiên và đưa về màn đăng nhập kèm lời giải thích,
  // thay vì để người dùng kẹt ở màn hình báo "Chưa đăng nhập".
  ApiClient.onSessionExpired = () {
    final ctx = appNavigatorKey.currentContext;
    if (ctx != null) {
      ctx.read<AuthProvider>().forceLogout();
    }
    appNavigatorKey.currentState
        ?.pushNamedAndRemoveUntil(AppRoutes.login, (_) => false);
    appMessengerKey.currentState?.showSnackBar(const SnackBar(
      content: Text('Phiên đăng nhập đã hết hạn. Vui lòng đăng nhập lại.'),
      duration: Duration(seconds: 4),
    ));
  };

  runApp(const DrinkOrderApp());
}

class DrinkOrderApp extends StatelessWidget {
  const DrinkOrderApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      // Đăng ký tất cả providers - đặt ở root để toàn app truy cập được
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => ProductProvider()),
        ChangeNotifierProvider(create: (_) => CartProvider()),
        ChangeNotifierProvider(create: (_) => OrderProvider()),
        // Chỉ dùng cho khu vực quản trị (role ADMIN)
        ChangeNotifierProvider(create: (_) => AdminProvider()),
      ],
      child: MaterialApp(
        title: 'DrinkOrder',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,

        // Cho phép interceptor điều hướng và hiện thông báo khi hết phiên
        navigatorKey: appNavigatorKey,
        scaffoldMessengerKey: appMessengerKey,

        // Tiếng Việt cho các widget dựng sẵn của Flutter.
        // Không khai báo thì lịch chọn ngày hiện "August 2026", "Wed, Aug 12".
        locale: const Locale('vi'),
        supportedLocales: const [Locale('vi'), Locale('en')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],

        // Route mặc định (Splash Screen)
        initialRoute: AppRoutes.splash,

        // Routes tĩnh (không có tham số)
        routes: AppRouter.routes,

        // Routes động (có tham số như productId, orderId)
        onGenerateRoute: AppRouter.onGenerateRoute,
      ),
    );
  }
}
