import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/user_model.dart';
import '../services/user_service.dart';

class ProfileScreen extends StatefulWidget {
  final String uid;

  const ProfileScreen({super.key, required this.uid});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _userService = UserService();
  late Stream<UserModel?> _userStream;

  @override
  void initState() {
    super.initState();
    _userStream = _userService.getUserStream(widget.uid);
  }

  @override
  void didUpdateWidget(covariant ProfileScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.uid != widget.uid) {
      _userStream = _userService.getUserStream(widget.uid);
    }
  }

  Future<void> _dangXuat() async {
    await _userService.signOut();
    if (!mounted) return;
    Navigator.popUntil(context, (route) => route.isFirst);
  }

  Future<void> _moSuaHoSo(UserModel user) async {
    final daLuu = await showDialog<bool>(
      context: context,
      builder: (_) => _EditProfileDialog(
        user: user,
        userService: _userService,
      ),
    );
    if (daLuu == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Đã cập nhật hồ sơ!')),
      );
    }
  }

  Future<void> _moDoiMatKhau() async {
    final daDoi = await showDialog<bool>(
      context: context,
      builder: (_) => _ChangePasswordDialog(userService: _userService),
    );
    if (daDoi == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Đã đổi mật khẩu thành công!')),
      );
    }
  }

  String _formatDate(String iso) {
    if (iso.contains('T')) return iso.split('T').first;
    return iso.isEmpty ? 'Chưa rõ' : iso;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Hồ sơ cá nhân'),
        centerTitle: true,
        actions: [
          IconButton(
            tooltip: 'Đăng xuất',
            onPressed: _dangXuat,
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: StreamBuilder<UserModel?>(
        stream: _userStream,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Lỗi tải dữ liệu:\n${snapshot.error}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.red),
                ),
              ),
            );
          }

          final user = snapshot.data;
          if (user == null) {
            final authUser = _userService.currentUser;
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'Chưa có dữ liệu hồ sơ trên Realtime Database.',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    if (authUser != null)
                      FilledButton(
                        onPressed: () async {
                          try {
                            await _userService.createDefaultProfile(authUser);
                          } catch (e) {
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(UserService.formatError(e)),
                              ),
                            );
                          }
                        },
                        child: const Text('Tạo hồ sơ mặc định'),
                      ),
                  ],
                ),
              ),
            );
          }

          final chuCaiDau = user.fullName.trim().isNotEmpty
              ? user.fullName.trim()[0].toUpperCase()
              : '?';

          return SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: CircleAvatar(
                        radius: 36,
                        child: Text(
                          chuCaiDau,
                          style: const TextStyle(fontSize: 28),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      user.fullName,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      alignment: WrapAlignment.center,
                      children: [
                        Chip(label: Text('Vai trò: ${user.role}')),
                        Chip(
                          label: Text(
                            user.status == 'Active' ? 'Đang hoạt động' : 'Bị khóa',
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          children: [
                            _dongThongTin(Icons.email_outlined, 'Email', user.email),
                            const Divider(),
                            _dongThongTin(
                              Icons.phone_outlined,
                              'Số điện thoại',
                              user.phone.isEmpty ? 'Chưa cập nhật' : user.phone,
                            ),
                            const Divider(),
                            _dongThongTin(
                              Icons.calendar_today_outlined,
                              'Ngày tạo',
                              _formatDate(user.createdAt),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    FilledButton.icon(
                      onPressed: () => _moSuaHoSo(user),
                      icon: const Icon(Icons.edit),
                      label: const Text('Sửa thông tin cá nhân'),
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      onPressed: _moDoiMatKhau,
                      icon: const Icon(Icons.lock_reset),
                      label: const Text('Đổi mật khẩu'),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _dongThongTin(IconData icon, String nhan, String giaTri) {
    return Row(
      children: [
        Icon(icon, size: 20),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(nhan, style: const TextStyle(fontSize: 12, color: Colors.grey)),
              const SizedBox(height: 2),
              Text(giaTri, style: const TextStyle(fontSize: 15)),
            ],
          ),
        ),
      ],
    );
  }
}

class _EditProfileDialog extends StatefulWidget {
  final UserModel user;
  final UserService userService;

  const _EditProfileDialog({
    required this.user,
    required this.userService,
  });

  @override
  State<_EditProfileDialog> createState() => _EditProfileDialogState();
}

class _EditProfileDialogState extends State<_EditProfileDialog> {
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
      title: const Text('Sửa hồ sơ'),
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

class _ChangePasswordDialog extends StatefulWidget {
  final UserService userService;

  const _ChangePasswordDialog({required this.userService});

  @override
  State<_ChangePasswordDialog> createState() => _ChangePasswordDialogState();
}

class _ChangePasswordDialogState extends State<_ChangePasswordDialog> {
  final _passCtrl = TextEditingController();
  bool _dangLuu = false;
  String? _loi;

  @override
  void dispose() {
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _luu() async {
    if (_passCtrl.text.length < 6) {
      setState(() => _loi = 'Mật khẩu mới tối thiểu 6 ký tự.');
      return;
    }

    setState(() {
      _dangLuu = true;
      _loi = null;
    });

    try {
      await widget.userService.changePassword(_passCtrl.text);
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
      title: const Text('Đổi mật khẩu'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _passCtrl,
            obscureText: true,
            decoration: const InputDecoration(
              labelText: 'Mật khẩu mới (>= 6 ký tự)',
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
          child: const Text('Cập nhật'),
        ),
      ],
    );
  }
}