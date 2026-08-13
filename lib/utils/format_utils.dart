import 'package:intl/intl.dart';

/// Định dạng tiền Việt Nam: 35.000 đ
final _currencyFormatter = NumberFormat('#,###', 'vi_VN');

String formatCurrency(double amount) {
  return '${_currencyFormatter.format(amount)} đ';
}

/// Định dạng ngày giờ: 30/07/2026 23:15
String formatDateTime(String? isoString) {
  if (isoString == null) return '';
  try {
    final dt = DateTime.parse(isoString);
    return DateFormat('dd/MM/yyyy HH:mm').format(dt);
  } catch (_) {
    return isoString;
  }
}

/// Viết hoa chữ cái đầu
String capitalize(String s) {
  if (s.isEmpty) return s;
  return s[0].toUpperCase() + s.substring(1).toLowerCase();
}
