import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../models/task_model.dart';

/// Layanan komunikasi HTTP dengan API JSONPlaceholder (/todos).
class ApiService {
  static const String _baseUrl = 'https://jsonplaceholder.typicode.com';
  static const Duration _requestTimeout = Duration(seconds: 10);

  final http.Client _client;

  ApiService({http.Client? client}) : _client = client ?? http.Client();

  /// Mengambil daftar tugas contoh dari endpoint GET /todos JSONPlaceholder.
  Future<List<TaskModel>> fetchSampleTodos({int limit = 5}) async {
    final uri = Uri.parse('$_baseUrl/todos?_limit=$limit');

    try {
      final response = await _client.get(
        uri,
        headers: {'Accept': 'application/json'},
      ).timeout(_requestTimeout);

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        if (decoded is! List) {
          throw Exception('Format data API tidak valid.');
        }

        return decoded
            .whereType<Map<String, dynamic>>()
            .map(
              (item) => TaskModel.fromJson(item).copyWith(isFromApi: true),
            )
            .toList();
      }

      throw Exception(
        'Gagal mengambil data dari server (Kode HTTP: ${response.statusCode}).',
      );
    } on TimeoutException {
      throw Exception(
        'Koneksi ke server timeout. Periksa jaringan internet Anda.',
      );
    } on SocketException {
      throw Exception(
        'Tidak ada koneksi internet. Gagal terhubung ke JSONPlaceholder.',
      );
    } on FormatException {
      throw Exception('Respons JSON dari server tidak dapat dibaca.');
    } catch (e) {
      throw Exception('Terjadi kesalahan saat mengambil data API: $e');
    }
  }

  /// Mengirim data tugas baru ke endpoint POST /todos JSONPlaceholder.
  Future<TaskModel> createTodoOnApi(TaskModel task) async {
    final uri = Uri.parse('$_baseUrl/todos');

    try {
      final response = await _client
          .post(
            uri,
            headers: {
              'Content-Type': 'application/json; charset=UTF-8',
              'Accept': 'application/json',
            },
            body: jsonEncode(task.toJson()),
          )
          .timeout(_requestTimeout);

      if (response.statusCode == 201 || response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        if (decoded is Map<String, dynamic>) {
          return TaskModel.fromJson(decoded).copyWith(isFromApi: false);
        }
        return task;
      }

      throw Exception(
        'Gagal mengirim data ke server (Kode HTTP: ${response.statusCode}).',
      );
    } on TimeoutException {
      throw Exception(
        'Permintaan ke server timeout saat mengirim tugas.',
      );
    } on SocketException {
      throw Exception(
        'Tidak ada koneksi internet. Tugas tetap tersimpan di perangkat.',
      );
    } on FormatException {
      throw Exception('Respons JSON dari server tidak valid.');
    } catch (e) {
      throw Exception('Terjadi kesalahan saat mengirim data ke API: $e');
    }
  }
}
