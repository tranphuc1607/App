import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/admin_provider.dart';
import '../../providers/auth_provider.dart';
import '../../models/user_model.dart';
import '../../utils/app_theme.dart';
import '../../widgets/common_widgets.dart';

/// Quản lý người dùng: xem danh sách, vô hiệu hoá tài khoản.
class AdminUsersScreen extends StatefulWidget {
  const AdminUsersScreen({super.key});

  @override
  State<AdminUsersScreen> createState() => _AdminUsersScreenState();
}

class _AdminUsersScreenState extends State<AdminUsersScreen> {
  String _keyword = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AdminProvider>().loadUsers();
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<AdminProvider>();
    final me = context.read<AuthProvider>().user;

    if (p.isLoading && p.users.isEmpty) {
      return const LoadingWidget(message: 'Đang tải người dùng...');
    }
    if (p.errorMessage != null && p.users.isEmpty) {
      return AppErrorWidget(
        message: p.errorMessage!,
        onRetry: () => context.read<AdminProvider>().loadUsers(),
      );
    }

    final kw = _keyword.trim().toLowerCase();
    final list = kw.isEmpty
        ? p.users
        : p.users
            .where((u) =>
                u.fullName.toLowerCase().contains(kw) ||
                u.email.toLowerCase().contains(kw))
            .toList();

    return Column(
      children: [
        Container(
          color: AppTheme.surface,
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
          child: TextField(
            decoration: const InputDecoration(
              hintText: 'Tìm theo tên hoặc email',
              prefixIcon: Icon(Icons.search, size: 20),
              isDense: true,
            ),
            onChanged: (v) => setState(() => _keyword = v),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Row(
            children: [
              Text('${list.length} người dùng',
                  style: const TextStyle(
                      fontSize: 12.5, color: AppTheme.textSecondary)),
            ],
          ),
        ),
        Expanded(
          child: list.isEmpty
              ? const EmptyWidget(
                  icon: Icons.people_outline,
                  message: 'Không tìm thấy người dùng')
              : RefreshIndicator(
                  onRefresh: () => context.read<AdminProvider>().loadUsers(),
                  child: ListView.builder(
                    padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
                    itemCount: list.length,
                    itemBuilder: (_, i) => _userTile(list[i], me?.id),
                  ),
                ),
        ),
      ],
    );
  }

  Widget _userTile(UserModel u, int? myId) {
    final isMe = myId != null && u.id == myId;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.divider),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: (u.isAdmin ? AppTheme.secondary : AppTheme.primary)
                  .withOpacity(0.12),
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                u.fullName.isNotEmpty ? u.fullName.characters.first : '?',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: u.isAdmin ? AppTheme.secondary : AppTheme.primary,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(u.fullName,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontWeight: FontWeight.w600, fontSize: 14)),
                    ),
                    const SizedBox(width: 6),
                    if (u.isAdmin)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: AppTheme.secondary.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Text('ADMIN',
                            style: TextStyle(
                                fontSize: 9.5,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.secondary)),
                      ),
                    if (isMe)
                      const Padding(
                        padding: EdgeInsets.only(left: 6),
                        child: Text('(bạn)',
                            style: TextStyle(
                                fontSize: 10.5, color: AppTheme.textSecondary)),
                      ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(u.email,
                    style: const TextStyle(
                        fontSize: 11.5, color: AppTheme.textSecondary)),
                if (u.phone != null && u.phone!.isNotEmpty)
                  Text(u.phone!,
                      style: const TextStyle(
                          fontSize: 11.5, color: AppTheme.textSecondary)),
              ],
            ),
          ),
          // Không cho tự vô hiệu hoá chính mình - sẽ tự khoá mình khỏi app.
          IconButton(
            tooltip: isMe ? 'Không thể tự vô hiệu hoá' : 'Vô hiệu hoá',
            icon: Icon(Icons.block,
                size: 20,
                color: isMe ? AppTheme.textHint : AppTheme.error),
            onPressed: isMe ? null : () => _confirmDisable(u),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmDisable(UserModel u) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Vô hiệu hoá tài khoản?'),
        content: Text('${u.fullName} (${u.email}) sẽ không đăng nhập được nữa. '
            'Tài khoản không bị xoá, dữ liệu đơn hàng vẫn giữ.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: const Text('Không')),
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Vô hiệu hoá',
                style: TextStyle(color: AppTheme.error)),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final p = context.read<AdminProvider>();
    final success = await p.disableUser(u.id);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(
          success ? 'Đã vô hiệu hoá ${u.fullName}' : (p.errorMessage ?? 'Lỗi')),
      backgroundColor: success ? AppTheme.success : AppTheme.error,
    ));
  }
}
