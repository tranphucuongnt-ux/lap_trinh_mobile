class UserModel {
  final String id;
  final String name;
  final String email;
  final int age;

  UserModel({
    required this.id,
    required this.name,
    required this.email,
    required this.age,
  });

  // Đổi dữ liệu đọc từ SQLite thành đối tượng UserModel
  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: (json['id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      age: json['age'] is int
          ? json['age'] as int
          : int.tryParse('${json['age']}') ?? 0,
    );
  }

  // Đổi đối tượng UserModel thành Map để ghi xuống SQLite
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'age': age,
    };
  }
}