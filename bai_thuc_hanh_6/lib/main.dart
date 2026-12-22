import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'models/user_model.dart';
import 'screens/login_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/user_management_screen.dart';
import 'services/user_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (kIsWeb) {
    await Firebase.initializeApp(
      options: const FirebaseOptions(
        apiKey: 'AIzaSyA1N1tT5nYfQDN52qXS8cxKaPsoKYsXXlI',
        authDomain: 'bai-thuc-hanh-6-e9fbc.firebaseapp.com',
        databaseURL: 'https://bai-thuc-hanh-6-e9fbc-default-rtdb.firebaseio.com',
        projectId: 'bai-thuc-hanh-6-e9fbc',
        storageBucket: 'bai-thuc-hanh-6-e9fbc.firebasestorage.app',
        messagingSenderId: '302675012525',
        appId: '1:302675012525:web:2a19141c76f9349063cf24',
        measurementId: 'G-Y4J09QD1J7',
      ),
    );
  } else {
    await Firebase.initializeApp();
  }
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Bài thực hành 6 - Firebase',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
        useMaterial3: true,
      ),
      home: const AuthGate(),
    );
  }
}

// Tự giữ đăng nhập và chuyển màn hình theo vai trò Admin / User
class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  final _userService = UserService();
  late final Stream<User?> _authStream;
  String? _cachedUid;
  Stream<UserModel?>? _profileStream;

  @override
  void initState() {
    super.initState();
    _authStream = _userService.authStateChanges;
  }

  Stream<UserModel?> _layStreamHoSo(String uid) {
    if (_cachedUid != uid || _profileStream == null) {
      _cachedUid = uid;
      _profileStream = _userService.getUserStream(uid);
    }
    return _profileStream!;
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: _authStream,
      builder: (context, authSnap) {
        if (authSnap.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final user = authSnap.data;
        if (user == null) {
          _cachedUid = null;
          _profileStream = null;
          return const LoginScreen();
        }

        return StreamBuilder<UserModel?>(
          stream: _layStreamHoSo(user.uid),
          builder: (context, profileSnap) {
            if (profileSnap.connectionState == ConnectionState.waiting) {
              return const Scaffold(
                body: Center(child: CircularProgressIndicator()),
              );
            }

            if (profileSnap.hasError) {
              return Scaffold(
                body: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Lỗi đọc hồ sơ:\n${profileSnap.error}',
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: Colors.red),
                        ),
                        const SizedBox(height: 16),
                        FilledButton(
                          onPressed: _userService.signOut,
                          child: const Text('Đăng xuất'),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }

            final profile = profileSnap.data;
            if (profile == null) {
              return ProfileScreen(uid: user.uid);
            }

            if (profile.status == 'Blocked') {
              return Scaffold(
                body: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.block, color: Colors.red, size: 48),
                        const SizedBox(height: 12),
                        const Text(
                          'Tài khoản của bạn đã bị Admin khóa.',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 16),
                        ),
                        const SizedBox(height: 16),
                        FilledButton(
                          onPressed: _userService.signOut,
                          child: const Text('Đăng xuất'),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }

            if (profile.role == 'Admin') {
              return UserManagementScreen(currentUid: user.uid);
            }

            return ProfileScreen(uid: user.uid);
          },
        );
      },
    );
  }
}