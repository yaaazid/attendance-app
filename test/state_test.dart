import 'package:cloud_firestore/cloud_firestore.dart' hide Settings;
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hadirin/data/backend.dart';
import 'package:hadirin/data/firebase_backend.dart';
import 'package:hadirin/data/locator.dart';
import 'package:hadirin/models/attendance.dart';
import 'package:hadirin/state/app_state.dart';
import 'package:shared_preferences/shared_preferences.dart';

const me = [.1, .2, .3], other = [.9, -.8, .4];
Matcher says(String s) => throwsA(isA<Failure>().having((f) => f.message, 'pesan', contains(s)));

void main() {
  var now = DateTime(2026, 12, 28, 7, 52);
  setUp(() {
    now = DateTime(2026, 12, 28, 7, 52);
    SharedPreferences.setMockInitialValues({});
  });
  Future<AppState> open({Fix? fix, FirebaseBackend? fb}) async => AppState(
    await SharedPreferences.getInstance(),
    clock: () => now,
    connect: () async => fb!,
    locate: () async => fix ?? const Fix(0, 0),
  );
  Future<Attendance> clockIn(AppState s, [List<double> face = me]) async =>
      s.clockNow('web', .5, face, await s.checkPlace());

  test('mode coba: masuk, pulang, lalu selesai, dan tetap ada setelah dibuka lagi', () async {
    final s = await open();
    await s.tryDemo('Yaya');
    expect(s.records.length, greaterThan(40));
    expect(s.next, ClockType.masuk);
    await s.enroll('web', me);
    await clockIn(s);
    expect((s.next, s.today.clockIn!.time), (ClockType.pulang, now));
    now = DateTime(2026, 12, 28, 17, 10);
    await clockIn(s);
    expect((s.next, s.today.minutes()), (null, 558));
    await expectLater(clockIn(s), says('sudah lengkap'));

    final again = await open();
    await again.restore();
    expect((again.profile!.name, again.next, again.hasFace('web')), ('Yaya', null, true));
    now = now.add(const Duration(days: 1));
    expect(again.next, ClockType.masuk);
  });

  test('ditolak: wajah lain, belum terdaftar, di luar radius, lokasi palsu', () async {
    final s = await open(fix: const Fix(-6.17539, 106.82715, mocked: true));
    await s.tryDemo('Yaya');
    await expectLater(clockIn(s), says('belum terdaftar'));
    await s.enroll('web', me);
    await expectLater(clockIn(s, other), says('tidak cocok'));
    await expectLater(clockIn(s, []), says('belum terbaca'));
    s.simulate((300, 0));
    await expectLater(clockIn(s), says('Kamu 300 m'));
    s.simulate(null);
    await expectLater(clockIn(s), says('memalsukan'));
    expect(s.next, ClockType.masuk);
  });

  test('keluar dari mode coba menghapus semuanya', () async {
    final s = await open();
    await s.tryDemo('Yaya');
    await s.enroll('web', me);
    await s.signOut();
    expect((await SharedPreferences.getInstance()).getKeys(), isEmpty);
    expect(s.profile, isNull);
  });

  test('telat dihitung lewat dari lima menit', () async {
    final s = await open();
    await s.tryDemo('Yaya');
    Attendance a(int m) =>
        Attendance(type: ClockType.masuk, time: DateTime(2026, 12, 28, 8, m), lat: 0, lng: 0, distance: 0);
    expect(WorkDay(now, a(5), null).late(s.office!), 0);
    expect(WorkDay(now, a(20), null).late(s.office!), 20);
  });

  group('Firebase', () {
    late FakeFirebaseFirestore db;
    late MockFirebaseAuth auth;
    late FirebaseBackend fb;
    setUp(() async {
      db = FakeFirebaseFirestore();
      auth = MockFirebaseAuth();
      fb = FirebaseBackend(auth, db);
      await db.collection('config').add({'coords': const GeoPoint(-6.2, 106.8), 'radius': 100});
    });

    test('pendaftar baru langsung punya data dan tidak macet', () async {
      final s = await open(fb: fb);
      await s.signUp(' Yaya ', 'a@b.co', 'rahasia');
      expect((s.profile!.name, s.profile!.role, s.office!.radius), ('Yaya', 'basic', 100));
      final doc = (await db.collection('users').doc(s.profile!.id).get()).data()!;
      expect((doc['displayName'], doc['email']), ('Yaya', 'a@b.co'));
    });

    test('akun, wajah, dan riwayat versi lama tetap terbaca', () async {
      auth = MockFirebaseAuth(
        signedIn: true,
        mockUser: MockUser(uid: 'u1', email: 'a@b.co'),
      );
      fb = FirebaseBackend(auth, db);
      await db.collection('users').doc('u1').set({
        'uid': 'u1', 'email': 'a@b.co', 'displayName': 'Lama', 'role': 'basic', //
        'createdAt': Timestamp.now(), 'faceEmbedding': [1, .5], 'faceImageUrl': 'https://contoh/selfie.jpg',
      });
      await db.collection('attendances').add({
        'id': null, 'userId': 'u1', 'type': 'clock-in', 'location': const GeoPoint(-6.2, 106.8), //
        'distanceToTargetMeters': 12.5, 'timestamp': Timestamp.fromDate(DateTime(2026, 1, 5, 8, 1)),
      });
      SharedPreferences.setMockInitialValues({'backend': 'firebase'});
      final s = await open(fb: fb);
      await s.restore();
      expect(s.profile!.name, 'Lama');
      expect(s.profile!.faces, {
        'ponsel': [1.0, .5],
      });
      expect((s.records.single.type, s.records.single.distance), (ClockType.masuk, 12.5));
      await s.forgetFaces();
      final doc = (await db.collection('users').doc('u1').get()).data()!;
      expect(doc.containsKey('faceEmbedding') || doc.containsKey('faceImageUrl'), isFalse);
    });

    test('satu absen masuk per hari, walau dicoba dari dua perangkat', () async {
      // jam server tiruannya memakai jam komputer
      now = DateTime.now();
      final s = await open(fb: fb, fix: const Fix(-6.2, 106.8005));
      await s.signUp('Yaya', 'a@b.co', 'rahasia');
      await s.enroll('web', me);
      final old = s.profile!;
      await clockIn(s);
      expect((await db.collection('attendances').get()).docs.single.data()['type'], 'clock-in');
      s.records = [];
      s.profile = old;
      await expectLater(clockIn(s), says('sudah absen'));
    });
  });
}
