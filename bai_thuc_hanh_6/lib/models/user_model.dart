import 'package:firebase_database/firebase_database.dart';

class UserModel {
  final String id;
  final String fullName;
  final String email;
  final String phone;
  final String role; // 'Admin' hoặc 'User'
  final String status; // 'Active' hoặc 'Blocked'
  final String createdAt;

  const UserModel({
    required this.id,
    required this.fullName,
    required this.email,
    required this.phone,
    this.role = 'User',
    this.status = 'Active',
    required this.createdAt,
  });

  // Đổi dữ liệu đọc từ Realtime Database thành UserModel
  factory UserModel.fromSnapshot(DataSnapshot snapshot) {
    final raw = snapshot.value;
    final data =
    raw is Map ? Map<String, dynamic>.from(raw) : <String, dynamic>{};

    return UserModel(
      id: snapshot.key ?? '',
      fullName: (data['fullName'] ?? '').toString(),
      email: (data['email'] ?? '').toString(),
      phone: (data['phone'] ?? '').toString(),
      role: (data['role'] ?? 'User').toString(),
      status: (data['status'] ?? 'Active').toString(),
      createdAt: (data['createdAt'] ?? '').toString(),
    );
  }

  // Đổi UserModel thành Map để ghi lên /users/{uid}
  Map<String, dynamic> toMap() {
    return {
      'fullName': fullName,
      'email': email,
      'phone': phone,
      'role': role,
      'status': status,
      'createdAt': createdAt,
    };
  }
}