import 'dart:math';

import 'package:flutter/material.dart';

import '../core/theme.dart';
import 'backdrop.dart';

/// Cincin garis-garis kecil: motif yang sama di kamera, di jam hari ini, dan di kalender.
class TickRing extends CustomPainter {
  const TickRing({
    required this.value,
    this.from = 0,
    this.ticks = 72,
    this.length = .085,
    this.sweep = 1,
    this.track = const Color(0x33FFFFFF),
    this.colors = const [Brand.gold, Brand.mint, Brand.aqua],
    this.star = false,
    this.oval = 1,
    this.pulse = 0,
  });

  /// Bagian yang menyala: dari [from] sampai [value], 0..1.
  final double value, from;
  final int ticks;

  /// Panjang garis dibanding lebar, busur yang dipakai (1 = penuh), dan tinggi dibanding lebar.
  final double length, sweep, oval, pulse;
  final Color track;
  final List<Color> colors;
  final bool star;

  Offset _at(Size s, double f, double r) {
    final a = -pi / 2 - pi * sweep + f * 2 * pi * sweep;
    return Offset(s.width / 2 + cos(a) * r, s.height / 2 + sin(a) * (r + (s.height - s.width) / 2));
  }

  @override
  void paint(Canvas canvas, Size s) {
    final R = s.width / 2,
        l = s.width * length,
        p = Paint()
          ..strokeCap = StrokeCap.round
          ..strokeWidth = max(s.width * .0105, 2.1);
    final n = sweep >= 1 ? ticks : ticks - 1;
    for (var i = 0; i < ticks; i++) {
      final f = i / n, on = f >= from - 1e-6 && f <= value && value > from;
      final near = on ? (1 - ((value - f) * ticks / 7)).clamp(0.0, 1.0) : 0.0;
      p.color = on ? _mix(f) : track;
      final grow = l * (on ? 1 + near * .35 + pulse * .25 : .72);
      canvas.drawLine(_at(s, f, R - l), _at(s, f, R - l + grow), p);
    }
    if (star && value > from) {
      final o = _at(s, value, R - l * .35);
      canvas
        ..drawCircle(
          o,
          l * 1.5,
          Paint()
            ..shader = RadialGradient(
              colors: [Brand.gold.withValues(alpha: .6), Brand.gold.withValues(alpha: 0)],
            ).createShader(Rect.fromCircle(center: o, radius: l * 1.5)),
        )
        ..drawPath(sparkle(o, l * .95), Paint()..color = const Color(0xFFFFF3D0));
    }
  }

  Color _mix(double f) {
    if (colors.length == 1) return colors.first;
    final x = f * (colors.length - 1), i = min(x.floor(), colors.length - 2);
    return Color.lerp(colors[i], colors[i + 1], x - i)!;
  }

  @override
  bool shouldRepaint(TickRing o) =>
      o.value != value || o.from != from || o.track != track || o.pulse != pulse || o.sweep != sweep;
}

/// Bintang yang menyebar saat absen berhasil.
class Burst extends CustomPainter {
  const Burst(this.t);
  final double t;

  @override
  void paint(Canvas canvas, Size s) {
    if (t <= 0 || t >= 1) return;
    final r = Random(4), c = s.center(Offset.zero), e = Curves.easeOutCubic.transform(t);
    for (var i = 0; i < 26; i++) {
      final a = i / 26 * 2 * pi + r.nextDouble() * .3, d = s.shortestSide * (.42 + r.nextDouble() * .5) * e;
      final o = c + Offset(cos(a) * d, sin(a) * d + 60 * t * t), k = (5 + r.nextDouble() * 15) * (1 - t * .6);
      final p = Paint()
        ..color = const [Brand.gold, Brand.mint, Brand.aqua, Brand.peach][i % 4].withValues(alpha: 1 - t * t);
      i % 4 == 3 ? canvas.drawCircle(o, k * .4, p) : canvas.drawPath(sparkle(o, k), p);
    }
  }

  @override
  bool shouldRepaint(Burst old) => old.t != t;
}
