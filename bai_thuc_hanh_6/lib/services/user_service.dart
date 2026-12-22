import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import '../models/user_model.dart';

class UserService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final DatabaseReference _dbRef = FirebaseDatabase.instance.ref();

  User? get currentUser => _auth.currentUser;

  // Theo dõi trạng thái đăng nhập (mở lại app vẫn giữ phiên)
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  // Đăng ký tài khoản + tự tạo hồ sơ ở /users/{uid}
  Future<void> registerUser({
    required String fullName,
    required String email,
    required String password,
    required String phone,
  }) async {
    final res = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );

    final user = res.user;
    if (user == null) {
      throw Exception('Không tạo được tài khoản.');
    }

    await user.updateDisplayName(fullName.trim());

    final newUser = UserModel(
      id: user.uid,
      fullName: fullName.trim(),
      email: email.trim(),
      phone: phone.trim(),
      role: 'User',
      status: 'Active',
      createdAt: DateTime.now().toIso8601String(),
    );

    await _dbRef.child('users/${user.uid}').set(newUser.toMap());
  }

  // Đăng nhập + chặn nếu tài khoản đang bị khóa
  Future<void> signIn({
    required String email,
    required String password,
  }) async {
    final res = await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );

    final uid = res.user?.uid;
    if (uid != null) {
      final snap = await _dbRef.child('users/$uid/status').get();
      if (snap.value?.toString() == 'Blocked') {
        await _auth.signOut();
        throw Exception('Tài khoản này đã bị Admin khóa.');
      }
    }
  }

  // Gửi mail đặt lại mật khẩu
  Future<void> resetPassword(String email) async {
    await _auth.sendPasswordResetEmail(email: email.trim());
  }

  // Đăng xuất
  Future<void> signOut() async {
    await _auth.signOut();
  }

  // Lắng nghe hồ sơ 1 user theo thời gian thực
  Stream<UserModel?> getUserStream(String uid) {
    return _dbRef.child('users/$uid').onValue.map((event) {
      if (!event.snapshot.exists || event.snapshot.value == null) {
        return null;
      }
      return UserModel.fromSnapshot(event.snapshot);
    });
  }

  // Lắng nghe toàn bộ danh sách user (cho Admin)
  Stream<List<UserModel>> getAllUsersStream() {
    return _dbRef.child('users').onValue.map((event) {
      final List<UserModel> usersList = [];
      if (event.snapshot.exists && event.snapshot.value != null) {
        final data = event.snapshot.value;
        if (data is Map) {
          for (final key in data.keys) {
            final childSnap = event.snapshot.child(key.toString());
            if (childSnap.exists && childSnap.value is Map) {
              usersList.add(UserModel.fromSnapshot(childSnap));
            }
          }
        }
      }
      return usersList;
    });
  }

  // Tạo hồ sơ mặc định nếu tài khoản tạo tay trên Firebase Console chưa có node /users/{uid}
  Future<void> createDefaultProfile(User user) async {
    final newUser = UserModel(
      id: user.uid,
      fullName: (user.displayName ?? '').trim().isNotEmpty
          ? user.displayName!.trim()
          : (user.email ?? 'Người dùng'),
      email: user.email ?? '',
      phone: '',
      role: 'User',
      status: 'Active',
      createdAt: DateTime.now().toIso8601String(),
    );
    await _dbRef.child('users/${user.uid}').set(newUser.toMap());
  }

  // Sửa tên và số điện thoại
  Future<void> updateProfile({
    required String uid,
    required String fullName,
    required String phone,
  }) async {
    final cleanName = fullName.trim();
    await _dbRef.child('users/$uid').update({
      'fullName': cleanName,
      'phone': phone.trim(),
    });
    if (_auth.currentUser?.uid == uid) {
      await _auth.currentUser!.updateDisplayName(cleanName);
    }
  }

  // Đổi mật khẩu tài khoản đang đăng nhập
  Future<void> changePassword(String newPassword) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw Exception('Bạn chưa đăng nhập.');
    }
    await user.updatePassword(newPassword);
  }

  // Đổi vai trò User <-> Admin
  Future<void> updateUserRole(String uid, String newRole) async {
    await _dbRef.child('users/$uid').update({'role': newRole});
  }

  // Khóa / mở khóa tài khoản
  Future<void> updateUserStatus(String uid, String newStatus) async {
    await _dbRef.child('users/$uid').update({'status': newStatus});
  }

  // Xóa hồ sơ user trong Realtime Database
  Future<void> deleteUserRecord(String uid) async {
    await _dbRef.child('users/$uid').remove();
  }

  // Đổi mã lỗi Firebase sang tiếng Việt dễ đọc
  static String formatError(Object error) {
    if (error is FirebaseAuthException) {
      switch (error.code) {
        case 'weak-password':
          return 'Mật khẩu quá yếu (tối thiểu 6 ký tự).';
        case 'email-already-in-use':
          return 'Email này đã được đăng ký rồi.';
        case 'user-not-found':
          return 'Không tìm thấy tài khoản với email này.';
        case 'wrong-password':
          return 'Mật khẩu không đúng.';
        case 'invalid-credential':
          return 'Email hoặc mật khẩu không đúng.';
        case 'invalid-email':
          return 'Email không đúng định dạng.';
        case 'user-disabled':
          return 'Tài khoản đã bị vô hiệu hóa.';
        case 'too-many-requests':
          return 'Thử sai quá nhiều lần. Đợi chút rồi thử lại.';
        case 'requires-recent-login':
          return 'Đăng nhập lại rồi mới đổi mật khẩu được.';
        case 'network-request-failed':
          return 'Lỗi mạng. Kiểm tra Wi-Fi/4G rồi thử lại.';
        default:
          return error.message ?? 'Lỗi xác thực (${error.code}).';
      }
    }
    return error.toString().replaceFirst('Exception: ', '');
  }
}