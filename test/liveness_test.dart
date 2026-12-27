import 'package:flutter_test/flutter_test.dart';
import 'package:hadirin/face/liveness.dart';

FaceReading at(double turn, {int n = 1, double h = .45, double x = .5}) =>
    FaceReading(count: n, height: h, turn: turn, x: x);

void run(Liveness l, List<double> turns) {
  for (final t in turns) {
    l.feed(at(t));
  }
}

void main() {
  test('orang yang mengikuti petunjuk lolos', () {
    final l = Liveness(leftFirst: true);
    run(l, [0, 0, 0]);
    expect((l.step, l.wanted, l.hint), (LiveStep.toleh, 1, 'Toleh pelan ke kiri'));
    run(l, [.2, .4]);
    expect((l.step, l.wanted, l.hint), (LiveStep.balik, -1, 'Toleh pelan ke kanan'));
    run(l, [0, -.2, -.5, -.1, 0]);
    expect(l.step, LiveStep.selesai);
  });

  test('foto diam tidak pernah lolos', () {
    final l = Liveness();
    run(l, List.filled(200, .02));
    expect(l.step, LiveStep.toleh);
  });

  test('menoleh ke arah yang salah tidak dihitung', () {
    final l = Liveness(leftFirst: false);
    run(l, [0, 0, 0, .6, .7]);
    expect(l.step, LiveStep.toleh);
  });

  test('kamera yang tercermin: arah pertama bebas, yang kedua harus berlawanan', () {
    final l = Liveness(leftFirst: true, knowsSide: false);
    run(l, [0, 0, 0, -.5, -.6]);
    expect(l.step, LiveStep.balik);
    run(l, [.5, 0, 0]);
    expect(l.step, LiveStep.selesai);
  });

  test('orang kedua muncul: diulang dari awal', () {
    final l = Liveness(leftFirst: true);
    run(l, [0, 0, 0, .5]);
    l.feed(at(0, n: 2));
    expect(l.step, LiveStep.cari);
  });

  test('wajah hilang sebentar masih boleh, lama harus mengulang', () {
    final l = Liveness(leftFirst: true);
    run(l, [0, 0, 0, .5]);
    for (var i = 0; i < 5; i++) {
      l.feed(const FaceReading());
    }
    expect(l.step, LiveStep.balik);
    l.feed(at(.4));
    for (var i = 0; i < 7; i++) {
      l.feed(const FaceReading());
    }
    expect(l.step, LiveStep.cari);
  });

  test('terlalu jauh, terlalu dekat, tidak di tengah', () {
    final l = Liveness();
    l.feed(at(0, h: .1));
    expect(l.hint, 'Dekatkan wajahmu sedikit');
    l.feed(at(0, h: .9));
    expect(l.hint, 'Mundur sedikit');
    l.feed(at(0, x: .9));
    expect(l.hint, 'Geser wajahmu ke tengah');
  });

  test('jarak ciri wajah', () {
    expect(faceDistance([1, 2], [1, 2]), 0);
    expect(faceDistance([1], [1, 2]), double.infinity);
    expect(faceDistance([], []), double.infinity);
  });
}
