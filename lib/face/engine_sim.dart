import 'dart:math';

import 'package:flutter/material.dart';

import 'engine.dart';
import 'liveness.dart';

/// Wajah gambar yang mengikuti petunjuk sendiri, untuk mencoba tanpa kamera.
class SimFaceEngine implements FaceEngine {
  SimFaceEngine(this.live, {this.instant = false});

  /// Dibaca untuk tahu arah mana yang sedang diminta.
  final Liveness Function() live;
  final bool instant;

  final turn = ValueNotifier<double>(0);
  DateTime? _began;

  @override
  String get key => 'simulasi';
  @override
  double get threshold => .5;
  @override
  bool get knowsSide => true;

  @override
  Future<void> start() async {
    if (!instant) await Future<void>.delayed(const Duration(milliseconds: 500));
    _began = DateTime.now();
  }

  @override
  Widget preview() => ValueListenableBuilder(
    valueListenable: turn,
    builder: (_, t, _) => TweenAnimationBuilder(
      tween: Tween<double>(end: t),
      duration: const Duration(milliseconds: 420),
      curve: Curves.easeInOutCubic,
      builder: (_, v, _) => CustomPaint(painter: FacePainter(v), size: Size.infinite),
    ),
  );

  @override
  Future<FaceReading?> read() async {
    if (!instant) {
      if (DateTime.now().difference(_began!) < const Duration(milliseconds: 700)) return const FaceReading();
      await Future<void>.delayed(const Duration(milliseconds: 230));
    }
    final to = live().wanted * .62;
    turn.value = instant ? to : turn.value + (to - turn.value).clamp(-.32, .32);
    return FaceReading(count: 1, height: .45, turn: turn.value);
  }

  @override
  Future<List<double>> describe() async => List.generate(128, (i) => sin(i * .7) / 8);

  @override
  Future<void> dispose() async => turn.dispose();
}

/// Kepala sederhana yang bagian wajahnya bergeser saat menoleh.
class FacePainter extends CustomPainter {
  const FacePainter(this.turn);
  final double turn;

  @override
  void paint(Canvas canvas, Size s) {
    // pratinjau kamera depan dicerminkan, jadi menoleh ke kiri terlihat ke kiri
    final t = -turn, u = s.shortestSide / 100, c = Offset(s.width / 2, s.height * .5);
    canvas.drawRect(
      Offset.zero & s,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF9ED8DE), Color(0xFF4F9FAE)],
        ).createShader(Offset.zero & s),
    );
    Paint p(int v) => Paint()..color = Color(v);
    void oval(double x, double y, double w, double h, Paint q) =>
        canvas.drawOval(Rect.fromCenter(center: c + Offset(x * u, y * u), width: w * u, height: h * u), q);
    RRect box(double x, double y, double w, double h, double r) => RRect.fromRectAndRadius(
      Rect.fromCenter(center: c + Offset(x * u, y * u), width: w * u, height: h * u),
      Radius.circular(r * u),
    );
    canvas.drawRRect(box(0, 72, 104, 60, 30), p(0xFFF6C667));
    canvas.drawRRect(box(0, 38, 22, 34, 9), p(0xFFD98E63));
    oval(-t * 5, -10, 66, 68, p(0xFF2C2A3A));
    for (final e in [-1, 1]) {
      final x = e * 28 - t * 6;
      if (e * t > -.55) oval(x, 3, 10, 14, p(0xFFE59C70));
    }
    canvas.drawRRect(box(0, 2, 54, 64, 27), p(0xFFF0AD82));
    canvas
      ..save()
      ..clipRRect(box(0, 2, 54, 64, 27));
    oval(t * 16 + 22, 6, 40, 80, p(0x14A0472A));
    final f = t * 15;
    canvas.drawPath(
      Path()
        ..moveTo(c.dx - 40 * u, c.dy - 40 * u)
        ..lineTo(c.dx + 40 * u, c.dy - 40 * u)
        ..lineTo(c.dx + 30 * u, c.dy - 6 * u)
        ..quadraticBezierTo(c.dx + (12 + f) * u, c.dy - 22 * u, c.dx + (-6 + f) * u, c.dy - 17 * u)
        ..quadraticBezierTo(c.dx - 22 * u, c.dy - 14 * u, c.dx - 29 * u, c.dy - 4 * u)
        ..close(),
      p(0xFF2C2A3A),
    );
    for (final e in [-1, 1]) {
      final x = e * 11.0 + f, w = 1 - .35 * max(0, e * t);
      oval(x, 1, 6 * w, 7, p(0xFF2C2A3A));
      oval(x + 1.2, -.6, 1.9 * w, 2.1, p(0xFFFFFFFF));
      canvas.drawRRect(box(x, -7.5, 9 * w, 2.2, 1.1), p(0xFF2C2A3A));
      oval(e * 17 + f, 12, 8 * w, 5, p(0x40E0565B));
    }
    canvas.drawRRect(box(f * 1.35, 8, 4.6, 7, 2.3), p(0xFFDE8F64));
    canvas.drawArc(
      Rect.fromCenter(center: c + Offset(f * u, 16 * u), width: 15 * u, height: 11 * u),
      .25,
      pi - .5,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.3 * u
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xFF9B3B34),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(FacePainter old) => old.turn != turn;
}
