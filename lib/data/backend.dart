import '../models/attendance.dart';
import '../models/office.dart';
import '../models/profile.dart';

/// Kegagalan dengan kalimat yang siap ditampilkan.
class Failure implements Exception {
  const Failure(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Tempat data disimpan: Firebase, atau di perangkat saja untuk mode coba.
abstract class Backend {
  bool get isDemo;

  /// Akun yang masih masuk dari sesi sebelumnya.
  Future<Profile?> restore();
  Future<void> signOut();

  Future<Office?> loadOffice();
  Future<void> saveOffice(Office office);

  Future<List<Attendance>> loadAttendance();

  /// Mengembalikan catatan dengan waktu yang benar-benar tersimpan.
  Future<Attendance> record(Attendance a);

  Future<Profile> saveFace(Profile p, String engine, List<double> face);
  Future<Profile> deleteFaces(Profile p);
}
