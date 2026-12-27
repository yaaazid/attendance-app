import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

import '../core/format.dart';
import '../firebase_options.dart';
import '../models/attendance.dart';
import '../models/office.dart';
import '../models/profile.dart';
import 'backend.dart';

/// Akun sungguhan. Koleksi dan nama kolomnya sama dengan versi lama:
/// users, attendances, dan config.
class FirebaseBackend implements Backend {
  FirebaseBackend(this._auth, this._db);
  final FirebaseAuth _auth;
  final FirebaseFirestore _db;

  /// Firebase baru dihubungi saat dibutuhkan, jadi mode coba tetap jalan tanpa internet.
  static Future<FirebaseBackend> connect() async {
    try {
      if (Firebase.apps.isEmpty) await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
      return FirebaseBackend(FirebaseAuth.instance, FirebaseFirestore.instance);
    } catch (_) {
      throw const Failure('Tidak bisa terhubung ke server. Periksa internetmu, lalu coba lagi.');
    }
  }

  @override
  bool get isDemo => false;

  Future<T> _run<T>(Future<T> Function() f) async {
    try {
      return await f();
    } on FirebaseException catch (e) {
      throw Failure(explain(e.code));
    }
  }

  static String explain(String code) => switch (code) {
    'invalid-credential' || 'wrong-password' || 'user-not-found' => 'Email atau kata sandinya tidak cocok.',
    'invalid-email' => 'Tulisan emailnya belum benar.',
    'email-already-in-use' => 'Email ini sudah punya akun. Coba masuk saja.',
    'weak-password' => 'Kata sandinya terlalu pendek. Pakai minimal 6 huruf atau angka.',
    'user-disabled' => 'Akun ini sedang dinonaktifkan. Hubungi admin.',
    'too-many-requests' => 'Terlalu sering mencoba. Tunggu beberapa menit.',
    'network-request-failed' || 'unavailable' => 'Tidak ada internet. Coba lagi setelah tersambung.',
    'permission-denied' => 'Ditolak oleh server. Akunmu tidak punya izin untuk ini.',
    'already-exists' => 'Kamu sudah absen untuk bagian ini hari ini.',
    _ => 'Ada masalah di server ($code). Coba lagi sebentar.',
  };

  Future<Profile> signIn(String email, String password) => _run(() async {
    final c = await _auth.signInWithEmailAndPassword(email: email.trim(), password: password);
    return _profile(c.user!);
  });

  /// Data akunnya dibuat dulu sampai selesai, baru dianggap masuk.
  Future<Profile> signUp(String name, String email, String password) => _run(() async {
    final c = await _auth.createUserWithEmailAndPassword(email: email.trim(), password: password);
    await c.user!.updateDisplayName(name.trim());
    return _profile(c.user!, name: name.trim());
  });

  @override
  Future<Profile?> restore() => _run(() async {
    final u = await _auth.authStateChanges().first;
    return u == null ? null : _profile(u);
  });

  DocumentReference<Map<String, dynamic>> _user(String id) => _db.collection('users').doc(id);

  Future<Profile> _profile(User u, {String? name}) async {
    final doc = await _user(u.uid).get();
    var m = doc.data();
    if (m == null) {
      // juga menyembuhkan akun lama yang datanya gagal dibuat
      m = {
        'uid': u.uid,
        'email': u.email ?? '',
        'displayName': name ?? u.displayName ?? u.email?.split('@').first ?? 'Karyawan',
        'role': 'basic',
        'createdAt': FieldValue.serverTimestamp(),
      };
      await _user(u.uid).set(m);
    }
    return Profile(
      id: u.uid,
      name: m['displayName'] as String? ?? '',
      email: m['email'] as String? ?? '',
      role: m['role'] as String? ?? 'basic',
      faces: {
        for (final (k, f) in _fields)
          if ((m[f] as List?)?.isNotEmpty ?? false) k: numbers(m[f]),
      },
    );
  }

  /// faceEmbedding dipakai versi lama di ponsel.
  static const _fields = [('ponsel', 'faceEmbedding'), ('web', 'faceEmbeddingWeb')];

  @override
  Future<void> signOut() => _auth.signOut();

  @override
  Future<Office?> loadOffice() => _run(() async {
    final q = await _db.collection('config').limit(1).get();
    if (q.docs.isEmpty) return null;
    final m = q.docs.first.data(), g = m['coords'] as GeoPoint;
    return Office.fromJson({...m, 'lat': g.latitude, 'lng': g.longitude});
  });

  @override
  Future<void> saveOffice(Office o) => _run(() async {
    final q = await _db.collection('config').limit(1).get();
    final ref = q.docs.isEmpty ? _db.collection('config').doc('office') : q.docs.first.reference;
    await ref.set({
      'coords': GeoPoint(o.lat, o.lng),
      'radius': o.radius,
      'name': o.name,
      'start': o.start,
      'end': o.end,
    }, SetOptions(merge: true));
  });

  @override
  Future<List<Attendance>> loadAttendance() => _run(() async {
    final q = await _db
        .collection('attendances')
        .where('userId', isEqualTo: _auth.currentUser!.uid)
        .orderBy('timestamp', descending: true)
        .limit(400)
        .get();
    return [for (final d in q.docs) ?_read(d.data())];
  });

  static Attendance? _read(Map<String, dynamic> m) {
    final t = m['timestamp'], g = m['location'];
    if (t is! Timestamp || g is! GeoPoint) return null;
    return Attendance(
      type: ClockType.of(m['type'] as String?),
      time: t.toDate(),
      lat: g.latitude,
      lng: g.longitude,
      distance: (m['distanceToTargetMeters'] as num?)?.toDouble() ?? 0,
    );
  }

  /// Satu dokumen untuk satu jenis absen per hari, dan jamnya diisi server, bukan jam ponsel.
  @override
  Future<Attendance> record(Attendance a) => _run(() async {
    final uid = _auth.currentUser!.uid,
        ref = _db.collection('attendances').doc('${uid}_${dateKey(a.time)}_${a.type.code}');
    if ((await ref.get()).exists) throw const Failure('Kamu sudah absen untuk bagian ini hari ini.');
    await ref.set({
      'id': ref.id,
      'userId': uid,
      'type': a.type.code,
      'location': GeoPoint(a.lat, a.lng),
      'distanceToTargetMeters': a.distance,
      'timestamp': FieldValue.serverTimestamp(),
    });
    return _read((await ref.get()).data()!) ?? a;
  });

  @override
  Future<Profile> saveFace(Profile p, String engine, List<double> face) => _run(() async {
    await _user(p.id).set({_fields.firstWhere((f) => f.$1 == engine).$2: face}, SetOptions(merge: true));
    return p.copyWith(faces: {...p.faces, engine: face});
  });

  /// Termasuk tautan foto selfie dari versi lama.
  @override
  Future<Profile> deleteFaces(Profile p) => _run(() async {
    await _user(
      p.id,
    ).update({for (final (_, f) in _fields) f: FieldValue.delete(), 'faceImageUrl': FieldValue.delete()});
    return p.copyWith(faces: {});
  });
}
