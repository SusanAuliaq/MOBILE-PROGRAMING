import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/user_model.dart';
import '../services/database_service.dart';

/// Provider autentikasi untuk mengelola login, registrasi, logout, dan sesi SharedPreferences.
class AuthProvider extends ChangeNotifier {
  static const String _keyIsLoggedIn = 'is_logged_in';
  static const String _keyUserName = 'user_name';
  static const String _keyUserEmail = 'user_email';

  final DatabaseService _databaseService;

  UserModel? _currentUser;
  bool _isLoggedIn = false;
  bool _isLoading = false;
  bool _isInitialized = false;
  String? _errorMessage;

  AuthProvider({DatabaseService? databaseService})
      : _databaseService = databaseService ?? DatabaseService.instance;

  UserModel? get currentUser => _currentUser;
  bool get isLoggedIn => _isLoggedIn;
  bool get isLoading => _isLoading;
  bool get isInitialized => _isInitialized;
  String? get errorMessage => _errorMessage;

  /// Menghapus pesan error sebelumnya.
  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  /// Memeriksa status login yang tersimpan di SharedPreferences saat aplikasi dibuka.
  Future<void> checkLoginStatus() async {
    _isLoading = true;
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();
      final loggedIn = prefs.getBool(_keyIsLoggedIn) ?? false;
      final savedEmail = prefs.getString(_keyUserEmail);
      final savedName = prefs.getString(_keyUserName);

      if (loggedIn && savedEmail != null && savedEmail.isNotEmpty) {
        final dbUser = await _databaseService.getUserByEmail(savedEmail);
        _currentUser = dbUser ??
            UserModel(
              name: savedName ?? 'Mahasiswa',
              email: savedEmail,
              password: '',
            );
        _isLoggedIn = true;
      } else {
        _currentUser = null;
        _isLoggedIn = false;
      }
    } catch (e) {
      _errorMessage = 'Gagal memuat status login: $e';
      _isLoggedIn = false;
    } finally {
      _isLoading = false;
      _isInitialized = true;
      notifyListeners();
    }
  }

  /// Mendaftarkan akun pengguna baru dan menyimpannya secara lokal di SQLite.
  Future<bool> register({
    required String name,
    required String email,
    required String password,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final newUser = UserModel(
        name: name.trim(),
        email: email.trim().toLowerCase(),
        password: password,
      );
      await _databaseService.registerUser(newUser);
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Memproses login pengguna dan menyimpan status sesi ke SharedPreferences.
  Future<bool> login({
    required String email,
    required String password,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final user = await _databaseService.loginUser(
        email.trim().toLowerCase(),
        password,
      );

      if (user == null) {
        _errorMessage = 'Email atau password salah. Silakan coba lagi.';
        return false;
      }

      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_keyIsLoggedIn, true);
      await prefs.setString(_keyUserName, user.name);
      await prefs.setString(_keyUserEmail, user.email);

      _currentUser = user;
      _isLoggedIn = true;
      return true;
    } catch (e) {
      _errorMessage = 'Gagal melakukan login: $e';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Menghapus status login dari SharedPreferences dan mengeluarkan pengguna.
  Future<void> logout() async {
    _isLoading = true;
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_keyIsLoggedIn, false);
      await prefs.remove(_keyUserName);
      await prefs.remove(_keyUserEmail);

      _currentUser = null;
      _isLoggedIn = false;
      _errorMessage = null;
    } catch (e) {
      _errorMessage = 'Gagal melakukan logout: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
