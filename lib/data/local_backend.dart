import 'dart:convert';
import 'dart:math';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/attendance.dart';
import '../models/office.dart';
import '../models/profile.dart';
import 'backend.dart';

/// Mode coba: semuanya disimpan di perangkat ini, tanpa akun dan tanpa internet.
class LocalBackend implements Backend {
  LocalBackend(this._p, {this.clock = DateTime.now});
  final SharedPreferences _p;
  final DateTime Function() clock;

  static const demoOffice = Office(lat: -6.17539, lng: 106.82715, name: 'Kantor contoh');

  @override
  bool get isDemo => true;

  Future<Profile> begin(String name) async {
    final p = Profile(id: 'coba', name: name, role: 'admin');
    await _p.setString('demo_profile', jsonEncode(p));
    await _p.setString('demo_office', jsonEncode(demoOffice.toJson()));
    await _write(sampleHistory(clock(), demoOffice));
    return p;
  }

  @override
  Future<Profile?> restore() async {
    final s = _p.getString('demo_profile');
    return s == null ? null : Profile.fromJson(jsonDecode(s) as Map<String, dynamic>);
  }

  @override
  Future<void> signOut() async {
    for (final k in ['demo_profile', 'demo_office', 'demo_records']) {
      await _p.remove(k);
    }
  }

  @override
  Future<Office?> loadOffice() async {
    final s = _p.getString('demo_office');
    return s == null ? demoOffice : Office.fromJson(jsonDecode(s) as Map<String, dynamic>);
  }

  @override
  Future<void> saveOffice(Office office) => _p.setString('demo_office', jsonEncode(office.toJson()));

  @override
  Future<List<Attendance>> loadAttendance() async => [
    for (final m in jsonDecode(_p.getString('demo_records') ?? '[]') as List)
      Attendance.fromJson(m as Map<String, dynamic>),
  ];

  Future<void> _write(List<Attendance> l) => _p.setString('demo_records', jsonEncode([for (final a in l) a.toJson()]));

  @override
  Future<Attendance> record(Attendance a) async {
    await _write([...await loadAttendance(), a]);
    return a;
  }

  @override
  Future<Profile> saveFace(Profile p, String engine, List<double> face) =>
      _save(p.copyWith(faces: {...p.faces, engine: face}));

  @override
  Future<Profile> deleteFaces(Profile p) => _save(p.copyWith(faces: {}));

  Future<Profile> _save(Profile p) async {
    await _p.setString('demo_profile', jsonEncode(p));
    return p;
  }

  /// Enam minggu hari kerja sebelum hari ini, supaya rekapnya tidak kosong.
  static List<Attendance> sampleHistory(DateTime now, Office o) {
    final r = Random(11), out = <Attendance>[];
    for (var i = 42; i > 0; i--) {
      final d = DateTime(now.year, now.month, now.day - i);
      if (d.weekday > 5 || r.nextDouble() < .06) continue;
      final start = o.start + (r.nextDouble() < .16 ? 8 + r.nextInt(38) : -26 + r.nextInt(30));
      final end = o.end - 12 + r.nextInt(64);
      for (final (t, m) in [(ClockType.masuk, start), (ClockType.pulang, end)]) {
        out.add(
          Attendance(
            type: t,
            time: d.add(Duration(minutes: m)),
            lat: o.lat,
            lng: o.lng,
            distance: 6 + r.nextDouble() * 48,
            sample: true,
          ),
        );
      }
    }
    return out;
  }
}
