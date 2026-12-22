import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:uuid/uuid.dart';
import 'database_service.dart';
import 'user_model.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _dbService = DatabaseService.instance;
  late Future<List<UserModel>> _usersFuture;

  @override
  void initState() {
    super.initState();
    _usersFuture = _dbService.getUsers();
  }

  void _taiLaiDanhSach() {
    setState(() {
      _usersFuture = _dbService.getUsers();
    });
  }

  // Mở khung trượt từ dưới lên để thêm mới hoặc sửa
  Future<void> _moFormNguoiDung({UserModel? userCu}) async {
    final daLuu = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _UserFormSheet(userCu: userCu),
    );

    if (daLuu == true && mounted) {
      _taiLaiDanhSach();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            userCu == null ? 'Đã thêm người dùng!' : 'Đã cập nhật thông tin!',
          ),
        ),
      );
    }
  }

  Future<void> _xacNhanXoa(UserModel user) async {
    final dongY = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Xác nhận xóa'),
        content: Text('Xóa "${user.name}" khỏi danh sách?'),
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

    if (dongY != true) return;

    try {
      await _dbService.deleteUser(user.id);
      if (!mounted) return;
      _taiLaiDanhSach();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Đã xóa người dùng!')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Xóa thất bại: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Quản lý người dùng (SQLite)'),
        centerTitle: true,
      ),
      body: FutureBuilder<List<UserModel>>(
        future: _usersFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Lỗi đọc dữ liệu:\n${snapshot.error}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.red),
                    ),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: _taiLaiDanhSach,
                      child: const Text('Thử lại'),
                    ),
                  ],
                ),
              ),
            );
          }

          final users = snapshot.data ?? [];
          if (users.isEmpty) {
            return const Center(
              child: Text(
                'Chưa có người dùng nào. Bấm nút + để thêm.',
                style: TextStyle(color: Colors.grey),
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 88),
            itemCount: users.length,
            itemBuilder: (context, index) {
              final user = users[index];
              final chuCaiDau = user.name.trim().isNotEmpty
                  ? user.name.trim()[0].toUpperCase()
                  : '?';

              return Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: ListTile(
                  leading: CircleAvatar(child: Text(chuCaiDau)),
                  title: Text(
                    user.name,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text('${user.email}\nTuổi: ${user.age}'),
                  isThreeLine: true,
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: 'Sửa',
                        icon: const Icon(Icons.edit),
                        onPressed: () => _moFormNguoiDung(userCu: user),
                      ),
                      IconButton(
                        tooltip: 'Xóa',
                        icon: const Icon(Icons.delete, color: Colors.red),
                        onPressed: () => _xacNhanXoa(user),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _moFormNguoiDung(),
        child: const Icon(Icons.add),
      ),
    );
  }
}

// Form nằm trong BottomSheet dùng chung cho cả Thêm và Sửa
class _UserFormSheet extends StatefulWidget {
  final UserModel? userCu;

  const _UserFormSheet({this.userCu});

  @override
  State<_UserFormSheet> createState() => _UserFormSheetState();
}

class _UserFormSheetState extends State<_UserFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _emailCtrl;
  late final TextEditingController _ageCtrl;
  bool _dangLuu = false;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.userCu?.name ?? '');
    _emailCtrl = TextEditingController(text: widget.userCu?.email ?? '');
    _ageCtrl = TextEditingController(
      text: widget.userCu != null ? widget.userCu!.age.toString() : '',
    );
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _ageCtrl.dispose();
    super.dispose();
  }

  Future<void> _luu() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() => _dangLuu = true);

    final laSua = widget.userCu != null;
    final user = UserModel(
      id: laSua ? widget.userCu!.id : const Uuid().v4(),
      name: _nameCtrl.text.trim(),
      email: _emailCtrl.text.trim(),
      age: int.parse(_ageCtrl.text.trim()),
    );

    try {
      if (laSua) {
        await DatabaseService.instance.editUser(user);
      } else {
        await DatabaseService.instance.insertUser(user);
      }
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _dangLuu = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Lưu thất bại: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final laSua = widget.userCu != null;
    final dayBanPhim = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 20, 20, dayBanPhim + 20),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                laSua ? 'Sửa người dùng' : 'Thêm người dùng mới',
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _nameCtrl,
                decoration: const InputDecoration(
                  labelText: 'Họ tên',
                  border: OutlineInputBorder(),
                ),
                validator: (v) {
                  if (v == null || v.trim().isEmpty) {
                    return 'Vui lòng nhập họ tên';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _emailCtrl,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  labelText: 'Email',
                  border: OutlineInputBorder(),
                ),
                validator: (v) {
                  final text = v?.trim() ?? '';
                  if (text.isEmpty || !text.contains('@')) {
                    return 'Vui lòng nhập email hợp lệ';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _ageCtrl,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: const InputDecoration(
                  labelText: 'Tuổi',
                  border: OutlineInputBorder(),
                ),
                validator: (v) {
                  final tuoi = int.tryParse(v?.trim() ?? '');
                  if (tuoi == null || tuoi <= 0 || tuoi > 150) {
                    return 'Nhập tuổi từ 1 đến 150';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 18),
              FilledButton(
                onPressed: _dangLuu ? null : _luu,
                child: _dangLuu
                    ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
                    : Text(laSua ? 'Lưu thay đổi' : 'Thêm mới'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}