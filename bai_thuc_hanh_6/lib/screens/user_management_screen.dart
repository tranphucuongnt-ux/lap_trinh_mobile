import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/user_model.dart';
import '../services/user_service.dart';
import 'profile_screen.dart';

class UserManagementScreen extends StatefulWidget {
  final String currentUid;

  const UserManagementScreen({super.key, required this.currentUid});

  @override
  State<UserManagementScreen> createState() => _UserManagementScreenState();
}

class _UserManagementScreenState extends State<UserManagementScreen> {
  final _userService = UserService();
  late final Stream<List<UserModel>> _usersStream;

  @override
  void initState() {
    super.initState();
    _usersStream = _userService.getAllUsersStream();
  }

  Future<void> _xuLyMenu(UserModel user, String action) async {
    try {
      switch (action) {
        case 'edit':
          final ok = await showDialog<bool>(
            context: context,
            builder: (_) => _AdminEditUserDialog(
              user: user,
              userService: _userService,
            ),
          );
          if (ok == true && mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Đã cập nhật thông tin!')),
            );
          }
          break;
        case 'toggle_role':
          final newRole = user.role == 'Admin' ? 'User' : 'Admin';
          await _userService.updateUserRole(user.id, newRole);
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Đã đổi ${user.fullName} sang $newRole')),
          );
          break;
        case 'toggle_status':
          final newStatus = user.status == 'Active' ? 'Blocked' : 'Active';
          await _userService.updateUserStatus(user.id, newStatus);
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                newStatus == 'Blocked'
                    ? 'Đã khóa ${user.fullName}'
                    : 'Đã mở khóa ${user.fullName}',
              ),
            ),
          );
          break;
        case 'delete':
          final dongY = await showDialog<bool>(
            context: context,
            builder: (ctx) => AlertDialog(
              title: const Text('Xác nhận xóa hồ sơ'),
              content: Text(
                'Xóa dữ liệu của "${user.fullName}" khỏi Realtime Database?',
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: const Text('Hủy'),
                ),
                FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: Colors.red),
                  onPressed: () => Navigator.pop(ctx, true),
                  child: const Text('Xóa'),
                ),
              ],
            ),
          );
          if (dongY == true) {
            await _userService.deleteUserRecord(user.id);
            if (!mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Đã xóa hồ sơ user!')),
            );
          }
          break;
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(UserService.formatError(e))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Quản lý người dùng (Admin)'),
        centerTitle: true,
        actions: [
          IconButton(
            tooltip: 'Hồ sơ của tôi',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => ProfileScreen(uid: widget.currentUid),
                ),
              );
            },
            icon: const Icon(Icons.person_outline),
          ),
          IconButton(
            tooltip: 'Đăng xuất',
            onPressed: () async {
              await _userService.signOut();
            },
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: StreamBuilder<List<UserModel>>(
        stream: _usersStream,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Lỗi tải danh sách:\n${snapshot.error}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.red),
                ),
              ),
            );
          }

          final users = snapshot.data ?? [];
          if (users.isEmpty) {
            return const Center(
              child: Text(
                'Chưa có người dùng nào trong hệ thống.',
                style: TextStyle(color: Colors.grey),
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: users.length,
            itemBuilder: (context, index) {
              final user = users[index];
              final laChinhMinh = user.id == widget.currentUid;
              final biKhoa = user.status == 'Blocked';
              final chuCaiDau = user.fullName.trim().isNotEmpty
                  ? user.fullName.trim()[0].toUpperCase()
                  : '?';

              return Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: biKhoa ? Colors.red.shade100 : null,
                    child: Text(chuCaiDau),
                  ),
                  title: Text(
                    laChinhMinh ? '${user.fullName} (bạn)' : user.fullName,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(user.email),
                      if (user.phone.isNotEmpty) Text('SĐT: ${user.phone}'),
                      const SizedBox(height: 4),
                      Wrap(
                        spacing: 6,
                        children: [
                          Text(
                            user.role,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: user.role == 'Admin'
                                  ? Colors.indigo
                                  : Colors.grey.shade700,
                            ),
                          ),
                          Text(
                            '• ${biKhoa ? 'Blocked' : 'Active'}',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: biKhoa ? Colors.red : Colors.green,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  isThreeLine: true,
                  trailing: PopupMenuButton<String>(
                    onSelected: (value) => _xuLyMenu(user, value),
                    itemBuilder: (_) => [
                      const PopupMenuItem(
                        value: 'edit',
                        child: Text('Sửa tên / SĐT'),
                      ),
                      if (!laChinhMinh) ...[
                        PopupMenuItem(
                          value: 'toggle_role',
                          child: Text(
                            user.role == 'Admin'
                                ? 'Chuyển về User'
                                : 'Nâng lên Admin',
                          ),
                        ),
                        PopupMenuItem(
                          value: 'toggle_status',
                          child: Text(
                            biKhoa ? 'Mở khóa tài khoản' : 'Khóa tài khoản',
                          ),
                        ),
                        const PopupMenuItem(
                          value: 'delete',
                          child: Text(
                            'Xóa hồ sơ',
                            style: TextStyle(color: Colors.red),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _AdminEditUserDialog extends StatefulWidget {
  final UserModel user;
  final UserService userService;

  const _AdminEditUserDialog({
    required this.user,
    required this.userService,
  });

  @override
  State<_AdminEditUserDialog> createState() => _AdminEditUserDialogState();
}

class _AdminEditUserDialogState extends State<_AdminEditUserDialog> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _phoneCtrl;
  bool _dangLuu = false;
  String? _loi;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.user.fullName);
    _phoneCtrl = TextEditingController(text: widget.user.phone);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  Future<void> _luu() async {
    if (_nameCtrl.text.trim().isEmpty) {
      setState(() => _loi = 'Tên không được để trống.');
      return;
    }

    setState(() {
      _dangLuu = true;
      _loi = null;
    });

    try {
      await widget.userService.updateProfile(
        uid: widget.user.id,
        fullName: _nameCtrl.text,
        phone: _phoneCtrl.text,
      );
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _dangLuu = false;
        _loi = UserService.formatError(e);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Sửa thông tin user'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _nameCtrl,
            decoration: const InputDecoration(
              labelText: 'Họ và tên',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _phoneCtrl,
            keyboardType: TextInputType.phone,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: const InputDecoration(
              labelText: 'Số điện thoại',
              border: OutlineInputBorder(),
            ),
          ),
          if (_loi != null) ...[
            const SizedBox(height: 8),
            Text(_loi!, style: const TextStyle(color: Colors.red, fontSize: 13)),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: _dangLuu ? null : () => Navigator.pop(context, false),
          child: const Text('Hủy'),
        ),
        FilledButton(
          onPressed: _dangLuu ? null : _luu,
          child: const Text('Lưu'),
        ),
      ],
    );
  }
}