import 'package:flutter/foundation.dart';

import '../models/task_model.dart';
import '../services/api_service.dart';
import '../services/database_service.dart';

/// Provider untuk mengelola daftar tugas kuliah (SQLite lokal dan API JSONPlaceholder).
class TaskProvider extends ChangeNotifier {
  final DatabaseService _databaseService;
  final ApiService _apiService;

  TaskProvider({
    DatabaseService? databaseService,
    ApiService? apiService,
  })  : _databaseService = databaseService ?? DatabaseService.instance,
        _apiService = apiService ?? ApiService();

  List<TaskModel> _localTasks = [];
  List<TaskModel> _apiTasks = [];
  bool _isLoading = false;
  String? _errorMessage;
  String? _lastApiSyncInfo;

  List<TaskModel> get localTasks => List.unmodifiable(_localTasks);
  List<TaskModel> get apiTasks => List.unmodifiable(_apiTasks);

  /// Menggabungkan tugas pribadi dari SQLite dan tugas contoh dari JSONPlaceholder.
  List<TaskModel> get allTasks => [..._localTasks, ..._apiTasks];

  int get totalTasks => allTasks.length;
  int get completedTasksCount =>
      allTasks.where((task) => task.isCompleted).length;
  int get pendingTasksCount =>
      allTasks.where((task) => !task.isCompleted).length;

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  String? get lastApiSyncInfo => _lastApiSyncInfo;

  /// Menghapus pesan error dan info sinkronisasi terakhir.
  void clearMessages() {
    _errorMessage = null;
    _lastApiSyncInfo = null;
    notifyListeners();
  }

  /// Memuat tugas pribadi dari SQLite dan mengambil data contoh dari API JSONPlaceholder.
  Future<void> loadTasks({String? userEmail, bool fetchApi = true}) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _localTasks = await _databaseService.getTasks(userEmail: userEmail);
    } catch (e) {
      _errorMessage = 'Gagal memuat data lokal SQLite: $e';
    }

    if (fetchApi) {
      try {
        _apiTasks = await _apiService.fetchSampleTodos(limit: 5);
      } catch (e) {
        _errorMessage = e.toString().replaceFirst('Exception: ', '');
      }
    }

    _isLoading = false;
    notifyListeners();
  }

  /// Menambahkan tugas baru ke SQLite dan mengirimkannya ke JSONPlaceholder via HTTP POST.
  Future<bool> addTask(TaskModel task) async {
    _isLoading = true;
    _errorMessage = null;
    _lastApiSyncInfo = null;
    notifyListeners();

    try {
      final savedTask = await _databaseService.insertTask(
        task.copyWith(isFromApi: false),
      );
      _localTasks.insert(0, savedTask);

      try {
        await _apiService.createTodoOnApi(savedTask);
        _lastApiSyncInfo =
            'Tugas tersimpan di perangkat dan berhasil dikirim ke API JSONPlaceholder.';
      } catch (apiError) {
        _lastApiSyncInfo =
            'Tugas tersimpan di SQLite perangkat (sinkronisasi API gagal: ${apiError.toString().replaceFirst('Exception: ', '')}).';
      }

      return true;
    } catch (e) {
      _errorMessage = 'Gagal menyimpan tugas ke database: $e';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Memperbarui data tugas di SQLite (atau di daftar sementara untuk contoh API).
  Future<bool> updateTask(TaskModel updatedTask) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      if (updatedTask.isFromApi) {
        final index = _apiTasks.indexWhere((t) => t.id == updatedTask.id);
        if (index != -1) {
          _apiTasks[index] = updatedTask;
        }
      } else {
        await _databaseService.updateTask(updatedTask);
        final index = _localTasks.indexWhere((t) => t.id == updatedTask.id);
        if (index != -1) {
          _localTasks[index] = updatedTask;
        }
      }
      return true;
    } catch (e) {
      _errorMessage = 'Gagal memperbarui tugas: $e';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Mengubah status selesai/belum selesai sebuah tugas.
  Future<void> toggleTaskStatus(TaskModel task) async {
    final newStatus = !task.isCompleted;
    final updated = task.copyWith(isCompleted: newStatus);

    if (task.isFromApi) {
      final index = _apiTasks.indexWhere((t) => t.id == task.id);
      if (index != -1) {
        _apiTasks[index] = updated;
        notifyListeners();
      }
      return;
    }

    if (task.id == null) return;

    try {
      await _databaseService.toggleTaskCompletion(task.id!, newStatus);
      final index = _localTasks.indexWhere((t) => t.id == task.id);
      if (index != -1) {
        _localTasks[index] = updated;
        notifyListeners();
      }
    } catch (e) {
      _errorMessage = 'Gagal mengubah status tugas: $e';
      notifyListeners();
    }
  }

  /// Menghapus tugas dari SQLite (atau dari daftar contoh API).
  Future<bool> deleteTask(TaskModel task) async {
    _errorMessage = null;

    try {
      if (task.isFromApi) {
        _apiTasks.removeWhere((t) => t.id == task.id);
        notifyListeners();
        return true;
      }

      if (task.id == null) return false;
      await _databaseService.deleteTask(task.id!);
      _localTasks.removeWhere((t) => t.id == task.id);
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Gagal menghapus tugas: $e';
      notifyListeners();
      return false;
    }
  }

  /// Membersihkan daftar tugas lokal di memori saat pengguna logout.
  void resetTasks() {
    _localTasks = [];
    _apiTasks = [];
    _errorMessage = null;
    _lastApiSyncInfo = null;
    notifyListeners();
  }
}
