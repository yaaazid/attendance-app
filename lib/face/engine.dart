import 'package:flutter/widgets.dart';

import 'engine_mobile.dart' if (dart.library.js_interop) 'engine_web.dart' as real;
import 'liveness.dart';

/// Kenapa kameranya tidak bisa dipakai.
enum CameraTrouble {
  denied('Izin kameranya belum diberikan. Buka pengaturan izin untuk aplikasi ini, lalu nyalakan kamera.'),
  missing('Kameranya tidak ditemukan atau sedang dipakai aplikasi lain.'),
  engine('Pembaca wajahnya gagal dimuat. Periksa internetmu, lalu coba lagi.');

  const CameraTrouble(this.message);
  final String message;
}

/// Pembaca wajah. Gambar kameranya diolah di perangkat dan tidak pernah disimpan atau dikirim.
abstract class FaceEngine {
  /// Mesin untuk perangkat ini.
  factory FaceEngine.camera() = real.CameraFaceEngine;

  /// Nama mesinnya, karena ciri wajah dari mesin berbeda tidak bisa dibandingkan.
  String get key;

  /// Jarak paling jauh yang masih dianggap orang yang sama.
  double get threshold;
  bool get knowsSide;

  /// Melempar [CameraTrouble] kalau gagal.
  Future<void> start();
  Widget preview();
  Future<FaceReading?> read();

  /// Kosong kalau wajahnya tidak terbaca.
  Future<List<double>> describe();
  Future<void> dispose();
}
