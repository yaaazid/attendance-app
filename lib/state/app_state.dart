import 'dart:math';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/format.dart';
import '../data/backend.dart';
import '../data/firebase_backend.dart';
import '../data/local_backend.dart';
import '../data/locator.dart' as gps;
import '../face/liveness.dart';
import '../models/attendance.dart';
import '../models/office.dart';
import '../models/profile.dart';

/// Hasil pemeriksaan tempat sebelum absen dicatat.
class PlaceCheck {
  const PlaceCheck(this.fix, this.distance, this.office);
  final gps.Fix fix;
  final double distance;
  final Office office;

  /// Ketepatan GPS diperhitungkan, tapi paling banyak 50 meter.
  bool get inside => distance <= office.radius + min(fix.accuracy, 50);
}

class AppState extends ChangeNotifier {
  AppState(
    this._p, {
    this.clock = DateTime.now,
    Future<FirebaseBackend> Function()? connect,
    Future<gps.Fix> Function()? locate,
  }) : _connect = connect ?? FirebaseBackend.connect,
       _locate = locate ?? gps.locate {
    mode = ThemeMode.values.asNameMap()[_p.getString('mode')] ?? ThemeMode.system;
  }

  final SharedPreferences _p;
  final DateTime Function() clock;
  final Future<FirebaseBackend> Function() _connect;
  final Future<gps.Fix> Function() _locate;

  Backend? _backend;
  Profile? profile;
  Office? office;
  List<Attendance> records = [];
  late ThemeMode mode;
  bool ready = false;

  /// Titik lokasi simulasi di mode coba, dalam meter dari kantor (timur, utara). Null berarti GPS asli.
  (double, double)? simulated = (31, 22);

  DateTime get now => clock();
  bool get isDemo => _backend?.isDemo ?? false;
  bool get canManage => profile?.isAdmin ?? false;

  /* ---------- masuk dan keluar ---------- */
  Future<void> restore() async {
    try {
      final kind = _p.getString('backend');
      if (kind == 'demo') await _enter(LocalBackend(_p, clock: clock));
      if (kind == 'firebase') await _enter(await _connect());
    } on Failure {
      // masuk ulang dari layar depan
    }
    ready = true;
    notifyListeners();
  }

  Future<void> _enter(Backend b, [Profile? p]) async {
    p ??= await b.restore();
    if (p == null) return;
    _backend = b;
    final o = await b.loadOffice(), r = await b.loadAttendance();
    office = o;
    records = r;
    profile = p;
    await _p.setString('backend', b.isDemo ? 'demo' : 'firebase');
    notifyListeners();
  }

  Future<void> tryDemo(String name) async {
    final b = LocalBackend(_p, clock: clock);
    await _enter(b, await b.begin(name));
  }

  Future<void> signIn(String email, String password) async {
    final b = await _connect();
    await _enter(b, await b.signIn(email, password));
  }

  Future<void> signUp(String name, String email, String password) async {
    final b = await _connect();
    await _enter(b, await b.signUp(name, email, password));
  }

  Future<void> signOut() async {
    await _backend?.signOut();
    await _p.remove('backend');
    _backend = null;
    profile = office = null;
    records = [];
    simulated = (31, 22);
    notifyListeners();
  }

  Future<void> refresh() async {
    records = await _backend!.loadAttendance();
    office = await _backend!.loadOffice();
    notifyListeners();
  }

  void setMode(ThemeMode m) {
    mode = m;
    _p.setString('mode', m.name);
    notifyListeners();
  }

  /* ---------- wajah ---------- */
  bool hasFace(String engine) => profile?.faces.containsKey(engine) ?? false;

  Future<void> enroll(String engine, List<double> face) async {
    if (face.isEmpty) throw const Failure('Wajahnya belum terbaca jelas. Cari tempat yang lebih terang.');
    profile = await _backend!.saveFace(profile!, engine, face);
    notifyListeners();
  }

  Future<void> forgetFaces() async {
    profile = await _backend!.deleteFaces(profile!);
    notifyListeners();
  }

  /* ---------- tempat ---------- */
  Future<gps.Fix> whereAmI() async {
    final s = simulated, o = office;
    if (!isDemo || s == null || o == null) return _locate();
    return gps.Fix(o.lat + s.$2 / 111320, o.lng + s.$1 / (111320 * cos(o.lat * pi / 180)), accuracy: 0);
  }

  void simulate((double, double)? at) {
    simulated = at;
    notifyListeners();
  }

  Future<void> saveOffice(Office o) async {
    await _backend!.saveOffice(o);
    office = o;
    notifyListeners();
  }

  Future<PlaceCheck> checkPlace() async {
    final o = office;
    if (o == null) throw const Failure('Lokasi kantornya belum diatur. Hubungi admin.');
    final f = await whereAmI();
    if (f.mocked) throw const Failure('Ada aplikasi yang memalsukan lokasi. Matikan dulu, lalu coba lagi.');
    return PlaceCheck(f, o.distanceTo(f.lat, f.lng), o);
  }

  /* ---------- absen ---------- */
  Map<String, WorkDay> get days => WorkDay.group(records);
  WorkDay get today => days[dateKey(now)] ?? WorkDay(dateOnly(now), null, null);

  /// Yang ditunggu berikutnya. Null berarti hari ini sudah lengkap.
  ClockType? get next => today.clockIn == null ? ClockType.masuk : (today.clockOut == null ? ClockType.pulang : null);

  /// Semua syaratnya diperiksa lagi di sini, bukan cuma di layarnya.
  Future<Attendance> clockNow(String engine, double threshold, List<double> face, PlaceCheck place) async {
    final type = next;
    if (type == null) throw const Failure('Absenmu hari ini sudah lengkap.');
    final saved = profile!.faces[engine];
    if (saved == null) throw const Failure('Wajahmu belum terdaftar di perangkat ini.');
    if (face.isEmpty) throw const Failure('Wajahnya belum terbaca jelas. Cari tempat yang lebih terang.');
    if (faceDistance(saved, face) > threshold) {
      throw const Failure('Wajahnya tidak cocok dengan yang terdaftar.');
    }
    if (!place.inside) {
      throw Failure(
        'Kamu ${metres(place.distance)} dari ${place.office.name}. Batasnya ${metres(place.office.radius.toDouble())}.',
      );
    }
    final a = await _backend!.record(
      Attendance(type: type, time: now, lat: place.fix.lat, lng: place.fix.lng, distance: place.distance),
    );
    records = [...records, a];
    notifyListeners();
    return a;
  }

  /// Membersihkan layar jam tanpa menunggu perubahan data.
  void tick() => notifyListeners();
}
