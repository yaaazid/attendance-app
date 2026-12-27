import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hadirin/face/engine_sim.dart';
import 'package:hadirin/face/liveness.dart';
import 'package:hadirin/main.dart';
import 'package:hadirin/models/attendance.dart';
import 'package:hadirin/state/app_state.dart';
import 'package:hadirin/widgets/radar.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  Future<AppState> open(WidgetTester t, Size size, {bool demo = true}) async {
    t.view.physicalSize = size;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    t.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await t.runAsync(() => (FontLoader('Outfit')..addFont(rootBundle.load('assets/fonts/Outfit.ttf'))).load());
    SharedPreferences.setMockInitialValues({});
    final s = AppState(await SharedPreferences.getInstance(), clock: () => DateTime(2026, 12, 28, 8, 20));
    if (demo) await s.tryDemo('Nama yang lumayan panjang');
    await s.restore();
    await t.pumpWidget(HadirinApp(state: s));
    await t.pump(const Duration(seconds: 1));
    return s;
  }

  const sizes = [Size(360, 640), Size(390, 844), Size(844, 390), Size(820, 1180), Size(1024, 700), Size(1440, 900)];
  for (final size in sizes) {
    final name = '${size.width.round()}x${size.height.round()}';
    testWidgets('halaman depan dan formulir muat di $name', (t) async {
      await open(t, size, demo: false);
      expect(find.text('Absen cukup\npakai wajah'), findsOneWidget);
      await t.ensureVisible(find.text('Masuk'));
      await t.tap(find.text('Masuk'));
      await t.pump();
      await t.pump(const Duration(seconds: 1));
      await t.tap(find.text('Belum punya akun? Buat dulu'));
      await t.pump(const Duration(seconds: 1));
      await t.ensureVisible(find.text('Buat akun').last);
      await t.tap(find.text('Buat akun').last);
      await t.pump(const Duration(seconds: 1));
      expect(find.text('Tulis namamu dulu'), findsOneWidget);
      expect(t.takeException(), isNull);
    });

    testWidgets('hari ini, riwayat, dan pengaturan muat di $name', (t) async {
      await open(t, size);
      expect(find.text('Absen masuk'), findsOneWidget);
      expect(t.takeException(), isNull);
      for (final tab in ['Riwayat', 'Pengaturan']) {
        await t.tap(find.text(tab).last);
        await t.pump(const Duration(seconds: 1));
        expect(t.takeException(), isNull);
      }
    });
  }

  testWidgets('titik lokasi simulasi bisa digeser keluar area', (t) async {
    final s = await open(t, const Size(1440, 900));
    await t.tap(find.text('Pengaturan'));
    await t.pump(const Duration(seconds: 1));
    final c = t.getCenter(find.byType(Radar));
    await t.dragFrom(c, const Offset(300, 0));
    await t.pump(const Duration(seconds: 1));
    expect((await s.checkPlace()).inside, isFalse);
    expect(find.textContaining('di luar area'), findsOneWidget);
    await t.tapAt(c + const Offset(10, 0));
    await t.pump(const Duration(seconds: 1));
    expect((await s.checkPlace()).inside, isTrue);
  });

  testWidgets('daftar wajah lalu langsung absen, dengan simulasi', (t) async {
    final s = await open(t, const Size(390, 844));
    await t.tap(find.text('Absen masuk'));
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    await t.tap(find.text('Pakai simulasi'));
    Future<void> wait(Finder f) async {
      for (var i = 0; i < 80 && f.evaluate().isEmpty; i++) {
        await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 60)));
        await t.pump(const Duration(milliseconds: 260));
      }
      expect(f, findsOneWidget);
    }

    await wait(find.text('Wajahmu terdaftar'));
    expect(s.hasFace('simulasi'), isTrue);
    await t.tap(find.text('Absen masuk sekarang'));
    await wait(find.text('Masuk jam 08.20'));
    expect((s.next, s.today.late(s.office!)), (ClockType.pulang, 20));
    await t.tap(find.text('Selesai'));
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    expect(find.text('Absen pulang'), findsOneWidget);
    expect(find.text('telat 20 menit'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  test('wajah simulasi mengikuti petunjuk di kedua urutan', () async {
    for (final left in [true, false]) {
      final live = Liveness(leftFirst: left), e = SimFaceEngine(() => live, instant: true);
      await e.start();
      for (var i = 0; i < 20 && live.step != LiveStep.selesai; i++) {
        live.feed((await e.read())!);
      }
      expect(live.step, LiveStep.selesai);
    }
  });
}
