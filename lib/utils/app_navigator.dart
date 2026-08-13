import 'package:flutter/material.dart';

/// Khoá điều hướng và thông báo dùng chung cho toàn app.
///
/// Cần thiết vì interceptor của Dio không nằm trong cây widget nên không có
/// BuildContext. Khi token hết hạn, nó phải đưa người dùng về màn đăng nhập
/// mà không thể gọi Navigator.of(context) theo cách thường.
final GlobalKey<NavigatorState> appNavigatorKey = GlobalKey<NavigatorState>();

final GlobalKey<ScaffoldMessengerState> appMessengerKey =
    GlobalKey<ScaffoldMessengerState>();
