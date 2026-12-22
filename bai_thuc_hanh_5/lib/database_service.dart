import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';
import 'user_model.dart';

class DatabaseService {
  // Singleton: toàn app chỉ dùng chung đúng 1 kết nối tới users.db
  DatabaseService._internal();
  static final DatabaseService instance = DatabaseService._internal();
  factory DatabaseService() => instance;

  Database? _database;

  Future<Database> get database async {
    _database ??= await initDatabase();
    return _database!;
  }

  // Định vị file users.db và tạo bảng Users lần đầu
  Future<Database> initDatabase() async {
    final dir = await getApplicationDocumentsDirectory();
    final dbPath = '${dir.path}/users.db';

    return openDatabase(
      dbPath,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE Users (
            id TEXT PRIMARY KEY,
            name TEXT,
            email TEXT,
            age INTEGER
          )
        ''');
      },
    );
  }

  // Thêm người dùng mới
  Future<int> insertUser(UserModel user) async {
    final db = await database;
    return db.insert(
      'Users',
      user.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  // Lấy toàn bộ danh sách người dùng
  Future<List<UserModel>> getUsers() async {
    final db = await database;
    final rows = await db.query('Users');
    return rows.map((row) => UserModel.fromJson(Map<String, dynamic>.from(row))).toList();
  }

  // Cập nhật thông tin theo id
  Future<int> editUser(UserModel user) async {
    final db = await database;
    return db.update(
      'Users',
      user.toMap(),
      where: 'id = ?',
      whereArgs: [user.id],
    );
  }

  // Xóa người dùng theo id
  Future<int> deleteUser(String id) async {
    final db = await database;
    return db.delete(
      'Users',
      where: 'id = ?',
      whereArgs: [id],
    );
  }
}