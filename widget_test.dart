import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:tugas_akhir_mobile_programing/main.dart';
import 'package:tugas_akhir_mobile_programing/models/task_model.dart';
import 'package:tugas_akhir_mobile_programing/models/user_model.dart';
import 'package:tugas_akhir_mobile_programing/services/api_service.dart';

void main() {
  group('Model Data Tests', () {
    test('TaskModel mendukung fromJson, toJson, fromMap, dan toMap', () {
      final jsonPlaceholderData = {
        'userId': 1,
        'id': 10,
        'title': 'Menyelesaikan Tugas UAS Mobile',
        'completed': true,
      };

      final fromApi = TaskModel.fromJson(jsonPlaceholderData);

      expect(fromApi.id, 10);
      expect(fromApi.title, 'Menyelesaikan Tugas UAS Mobile');
      expect(fromApi.isCompleted, isTrue);
      expect(fromApi.isFromApi, isTrue);

      final deadline = DateTime(2026, 12, 25);

      final localTask = TaskModel(
        id: 1,
        title: 'Laporan Praktikum',
        course: 'Pemrograman Mobile',
        description: 'Buat aplikasi Flutter dengan SQLite dan Provider',
        deadline: deadline,
        priority: 'Tinggi',
        isCompleted: false,
        imagePath: '/storage/catatan.jpg',
        latitude: -6.200000,
        longitude: 106.816666,
        isFromApi: false,
        userEmail: 'mahasiswa@kampus.ac.id',
      );

      final map = localTask.toMap();
      final fromMap = TaskModel.fromMap(map);

      expect(fromMap.id, 1);
      expect(fromMap.title, 'Laporan Praktikum');
      expect(fromMap.course, 'Pemrograman Mobile');
      expect(fromMap.priority, 'Tinggi');
      expect(fromMap.isCompleted, isFalse);
      expect(fromMap.imagePath, '/storage/catatan.jpg');
      expect(fromMap.latitude, -6.200000);
      expect(fromMap.longitude, 106.816666);
      expect(fromMap.isFromApi, isFalse);
      expect(fromMap.userEmail, 'mahasiswa@kampus.ac.id');

      final json = localTask.toJson();

      expect(json['title'], 'Laporan Praktikum');
      expect(json['completed'], isFalse);
      expect(json['userId'], 1);
    });

    test('UserModel mendukung fromJson, toJson, fromMap, dan toMap', () {
      const user = UserModel(
        id: 1,
        name: 'Budi Santoso',
        email: 'budi@kampus.ac.id',
        password: 'password123',
      );

      final json = user.toJson();
      final fromJson = UserModel.fromJson(json);

      expect(fromJson.name, 'Budi Santoso');
      expect(fromJson.email, 'budi@kampus.ac.id');

      final map = user.toMap();
      final fromMap = UserModel.fromMap(map);

      expect(fromMap.id, 1);
      expect(fromMap.name, 'Budi Santoso');
      expect(fromMap.password, 'password123');
    });
  });

  group('ApiService Tests', () {
    test('fetchSampleTodos mengembalikan list TaskModel dari JSON', () async {
      final mockClient = MockClient((request) async {
        expect(request.method, 'GET');
        expect(request.url.path, '/todos');

        return http.Response(
          jsonEncode([
            {
              'userId': 1,
              'id': 1,
              'title': 'Review materi Flutter',
              'completed': false,
            },
          ]),
          200,
        );
      });

      final apiService = ApiService(client: mockClient);
      final todos = await apiService.fetchSampleTodos(limit: 1);

      expect(todos.length, 1);
      expect(todos.first.title, 'Review materi Flutter');
      expect(todos.first.isFromApi, isTrue);
    });

    test('createTodoOnApi mengirim POST dan mengembalikan TaskModel',
            () async {
          final mockClient = MockClient((request) async {
            expect(request.method, 'POST');
            expect(request.url.path, '/todos');

            final body = jsonDecode(request.body) as Map<String, dynamic>;

            return http.Response(
              jsonEncode({...body, 'id': 201}),
              201,
            );
          });

          final apiService = ApiService(client: mockClient);

          final created = await apiService.createTodoOnApi(
            TaskModel(
              title: 'Tugas Baru',
              course: 'Basis Data',
              description: 'Desain ERD',
              deadline: DateTime(2026, 12, 30),
              priority: 'Sedang',
            ),
          );

          expect(created.id, 201);
          expect(created.title, 'Tugas Baru');
          expect(created.course, 'Basis Data');
        });
  });

  group('Widget & Navigasi Tests', () {
    testWidgets(
      'Menampilkan halaman Login, validasi form, dan navigasi ke Registrasi',
          (WidgetTester tester) async {
        SharedPreferences.setMockInitialValues({});

        await tester.pumpWidget(const TugasKuApp());
        await tester.pumpAndSettle();

        expect(find.text('TugasKu'), findsOneWidget);
        expect(find.text('Masuk ke Akun'), findsOneWidget);
        expect(find.text('Daftar Sekarang'), findsOneWidget);

        await tester.tap(find.widgetWithText(ElevatedButton, 'Masuk'));
        await tester.pumpAndSettle();

        expect(find.text('Email wajib diisi'), findsOneWidget);
        expect(find.text('Password wajib diisi'), findsOneWidget);

        await tester.ensureVisible(find.text('Daftar Sekarang'));
        await tester.tap(find.text('Daftar Sekarang'));
        await tester.pumpAndSettle();

        expect(find.text('Buat Akun TugasKu'), findsOneWidget);
        expect(find.text('Daftar Akun'), findsOneWidget);
      },
    );
  });
}
