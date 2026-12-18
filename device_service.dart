import 'dart:async';

import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';

/// Layanan perangkat untuk mengambil foto catatan dosen (kamera/galeri) dan koordinat lokasi.
class DeviceService {
  final ImagePicker _imagePicker;

  DeviceService({ImagePicker? imagePicker})
      : _imagePicker = imagePicker ?? ImagePicker();

  /// Mengambil foto dari kamera atau galeri dan mengembalikan path file gambar.
  Future<String?> pickImage({required ImageSource source}) async {
    try {
      final pickedFile = await _imagePicker.pickImage(
        source: source,
        imageQuality: 80,
        maxWidth: 1600,
      );
      return pickedFile?.path;
    } on PlatformException catch (e) {
      throw Exception(
        'Gagal mengakses ${source == ImageSource.camera ? "kamera" : "galeri"}: ${e.message ?? e.code}',
      );
    } catch (e) {
      throw Exception('Terjadi kesalahan saat memilih foto: $e');
    }
  }

  /// Memeriksa izin GPS dan mengambil koordinat lokasi perangkat saat ini.
  Future<Position> getCurrentLocation() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        throw Exception(
          'Layanan lokasi (GPS) nonaktif. Silakan aktifkan GPS pada perangkat Anda.',
        );
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          throw Exception(
            'Izin lokasi ditolak. Berikan izin lokasi untuk mencatat koordinat.',
          );
        }
      }

      if (permission == LocationPermission.deniedForever) {
        throw Exception(
          'Izin lokasi ditolak permanen. Silakan aktifkan izin lokasi melalui Pengaturan aplikasi.',
        );
      }

      return await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 15),
        ),
      );
    } on TimeoutException {
      throw Exception(
        'Waktu pengambilan koordinat lokasi habis. Coba lagi di area dengan sinyal lebih baik.',
      );
    } catch (e) {
      if (e is Exception) rethrow;
      throw Exception('Gagal mengambil koordinat lokasi: $e');
    }
  }
}
