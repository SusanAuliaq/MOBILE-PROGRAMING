import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../models/task_model.dart';
import '../models/user_model.dart';

/// Layanan SQLite lokal untuk mengelola data akun pengguna dan tugas kuliah.
class DatabaseService {
  DatabaseService._init();

  static final DatabaseService instance = DatabaseService._init();

  static Database? _database;

  static const String _dbName = 'tugasku.db';
  static const int _dbVersion = 1;
  static const String _tableUsers = 'users';
  static const String _tableTasks = 'tasks';

  /// Mengambil instance database SQLite yang sudah terbuka atau menginisialisasinya.
  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, _dbName);

    return openDatabase(
      path,
      version: _dbVersion,
      onCreate: _onCreate,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE $_tableUsers (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        email TEXT NOT NULL UNIQUE,
        password TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE $_tableTasks (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        course TEXT NOT NULL,
        description TEXT NOT NULL,
        deadline TEXT NOT NULL,
        priority TEXT NOT NULL,
        is_completed INTEGER NOT NULL DEFAULT 0,
        image_path TEXT,
        latitude REAL,
        longitude REAL,
        is_from_api INTEGER NOT NULL DEFAULT 0,
        user_email TEXT
      )
    ''');
  }

  // ==================== OPERASI USER ====================

  /// Mendaftarkan akun baru ke SQLite. Melempar [Exception] jika email sudah terdaftar.
  Future<UserModel> registerUser(UserModel user) async {
    final db = await database;
    final normalizedEmail = user.email.trim().toLowerCase();

    final existing = await getUserByEmail(normalizedEmail);
    if (existing != null) {
      throw Exception('Email sudah terdaftar. Silakan gunakan email lain.');
    }

    final userToInsert = user.copyWith(email: normalizedEmail);
    final id = await db.insert(
      _tableUsers,
      userToInsert.toMap(),
      conflictAlgorithm: ConflictAlgorithm.abort,
    );

    return userToInsert.copyWith(id: id);
  }

  /// Mencari pengguna berdasarkan alamat email.
  Future<UserModel?> getUserByEmail(String email) async {
    final db = await database;
    final normalizedEmail = email.trim().toLowerCase();

    final maps = await db.query(
      _tableUsers,
      where: 'email = ?',
      whereArgs: [normalizedEmail],
      limit: 1,
    );

    if (maps.isEmpty) return null;
    return UserModel.fromMap(maps.first);
  }

  /// Memvalidasi login pengguna berdasarkan email dan password.
  Future<UserModel?> loginUser(String email, String password) async {
    final db = await database;
    final normalizedEmail = email.trim().toLowerCase();

    final maps = await db.query(
      _tableUsers,
      where: 'email = ? AND password = ?',
      whereArgs: [normalizedEmail, password],
      limit: 1,
    );

    if (maps.isEmpty) return null;
    return UserModel.fromMap(maps.first);
  }

  // ==================== OPERASI CRUD TUGAS ====================

  /// Menyimpan tugas kuliah baru ke SQLite dan mengembalikan [TaskModel] beserta ID.
  Future<TaskModel> insertTask(TaskModel task) async {
    final db = await database;
    final id = await db.insert(
      _tableTasks,
      task.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    return task.copyWith(id: id);
  }

  /// Mengambil daftar semua tugas dari SQLite (diurutkan berdasarkan status dan deadline).
  Future<List<TaskModel>> getTasks({String? userEmail}) async {
    final db = await database;
    final normalizedEmail = userEmail?.trim().toLowerCase();

    final List<Map<String, dynamic>> maps;
    if (normalizedEmail != null && normalizedEmail.isNotEmpty) {
      maps = await db.query(
        _tableTasks,
        where: 'user_email = ? OR user_email IS NULL',
        whereArgs: [normalizedEmail],
        orderBy: 'is_completed ASC, deadline ASC',
      );
    } else {
      maps = await db.query(
        _tableTasks,
        orderBy: 'is_completed ASC, deadline ASC',
      );
    }

    return maps.map(TaskModel.fromMap).toList();
  }

  /// Mengambil satu data tugas berdasarkan ID.
  Future<TaskModel?> getTaskById(int id) async {
    final db = await database;
    final maps = await db.query(
      _tableTasks,
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );

    if (maps.isEmpty) return null;
    return TaskModel.fromMap(maps.first);
  }

  /// Memperbarui data tugas yang sudah tersimpan di SQLite.
  Future<int> updateTask(TaskModel task) async {
    if (task.id == null) {
      throw Exception('ID tugas tidak boleh kosong saat memperbarui data.');
    }
    final db = await database;
    return db.update(
      _tableTasks,
      task.toMap(),
      where: 'id = ?',
      whereArgs: [task.id],
    );
  }

  /// Mengubah status selesai atau belum selesai untuk tugas tertentu.
  Future<int> toggleTaskCompletion(int id, bool isCompleted) async {
    final db = await database;
    return db.update(
      _tableTasks,
      {'is_completed': isCompleted ? 1 : 0},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// Menghapus tugas dari SQLite berdasarkan ID.
  Future<int> deleteTask(int id) async {
    final db = await database;
    return db.delete(
      _tableTasks,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// Menutup koneksi database SQLite.
  Future<void> close() async {
    final db = _database;
    if (db != null) {
      await db.close();
      _database = null;
    }
  }
}
