import 'dart:math';

import 'package:flutter/material.dart';

import '../core/perangkat.dart';
import '../core/sky.dart';
import '../core/theme.dart';

/// Bintang bersudut empat dari logo.
Path sparkle(Offset c, double r, [double pinch = .16]) {
  final p = Path()..moveTo(c.dx, c.dy - r);
  for (var i = 1; i <= 4; i++) {
    final a = -pi / 2 + i * pi / 2, m = a - pi / 4;
    p.quadraticBezierTo(c.dx + cos(m) * r * pinch, c.dy + sin(m) * r * pinch, c.dx + cos(a) * r, c.dy + sin(a) * r);
  }
  return p..close();
}

/// Langit sesuai jam: awan bergerak di siang hari, bintang berkedip di malam hari.
class Backdrop extends StatefulWidget {
  const Backdrop({super.key, required this.child, this.part = DayPart.malam, this.still = false});
  final Widget child;
  final DayPart part;
  final bool still;

  @override
  State<Backdrop> createState() => _BackdropState();
}

class _BackdropState extends State<Backdrop> with SingleTickerProviderStateMixin {
  late final _t = AnimationController(vsync: this, duration: const Duration(seconds: 60));

  void _atur() {
    if (!mounted) return;
    final run = !widget.still && context.hiasan;
    if (run && !_t.isAnimating) _t.repeat();
    if (!run) _t.stop();
  }

  @override
  void initState() {
    super.initState();
    lemah.addListener(_atur);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _atur();
  }

  @override
  void dispose() {
    lemah.removeListener(_atur);
    _t.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      AnimatedSwitcher(
        duration: context.ms(1600),
        child: RepaintBoundary(
          key: ValueKey(widget.part),
          child: CustomPaint(painter: _Sky(_t, widget.part), size: Size.infinite),
        ),
      ),
      widget.child,
    ],
  );
}

class _Sky extends CustomPainter {
  _Sky(this.t, this.part) : super(repaint: t);
  final Animation<double> t;
  final DayPart part;

  static const _colors = [Brand.gold, Brand.aqua, Brand.peach, Brand.mint];
  static final _stars = () {
    final r = Random(9);
    return [
      for (var i = 0; i < 46; i++)
        (r.nextDouble(), r.nextDouble(), 1.4 + pow(r.nextDouble(), 4) * 13, r.nextInt(4), r.nextDouble()),
    ];
  }();

  @override
  void paint(Canvas canvas, Size s) {
    final rect = Offset.zero & s;
    // cahaya matahari dan awannya tidak boleh keluar dari panelnya
    canvas.clipRect(rect);
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: part.sky,
          stops: const [0, .52, 1],
        ).createShader(rect),
    );
    // matahari atau bulan sebagai cahaya besar di belakang kantornya
    final glow = switch (part) {
      DayPart.pagi => const (Alignment(.86, -.4), Color(0xFFFFEBD6)),
      DayPart.siang => const (Alignment(.5, -1.05), Color(0xFFFFFFFF)),
      DayPart.sore => const (Alignment(.75, .1), Color(0xFFFFE08A)),
      DayPart.malam => const (Alignment(.86, -.26), Color(0xFFBFE4F2)),
    };
    final o = glow.$1.alongSize(s), r = s.longestSide * (part.dark ? .3 : .52);
    canvas.drawCircle(
      o,
      r,
      Paint()
        ..shader = RadialGradient(
          colors: [
            glow.$2.withValues(alpha: part.dark ? .3 : .85),
            glow.$2.withValues(alpha: 0),
          ],
        ).createShader(Rect.fromCircle(center: o, radius: r)),
    );
    final disc = s.shortestSide * .05;
    if (part.dark) {
      final full = Path()..addOval(Rect.fromCircle(center: o, radius: disc));
      final cut = Path()..addOval(Rect.fromCircle(center: o + Offset(disc * .46, -disc * .24), radius: disc * .84));
      canvas.drawPath(Path.combine(PathOperation.difference, full, cut), Paint()..color = glow.$2);
    } else if (part != DayPart.siang) {
      canvas.drawCircle(o, disc, Paint()..color = glow.$2);
    }
    if (part.dark) {
      for (final (x, y, q, c, ph) in _stars) {
        final a = .25 + .65 * (.5 + .5 * sin((t.value * 9 + ph) * 2 * pi));
        final at = Offset(x * s.width, y * s.height);
        final p = Paint()..color = _colors[c].withValues(alpha: a * (1 - y * .55));
        q < 3 ? canvas.drawCircle(at, q * .55, p) : canvas.drawPath(sparkle(at, q), p);
      }
    } else {
      for (var i = 0; i < 6; i++) {
        final r = Random(i + 3), w = s.shortestSide * (.3 + r.nextDouble() * .38);
        final x = ((r.nextDouble() + t.value * (.5 + (i % 3) * .5).ceil()) % 1) * (s.width + w * 2) - w;
        _cloud(canvas, Offset(x, s.height * (.05 + r.nextDouble() * .62)), w, part == DayPart.sore ? .3 : .5, i);
      }
    }
  }

  void _cloud(Canvas canvas, Offset o, double w, double a, int seed) {
    final r = Random(seed * 7 + 1), path = Path();
    for (var i = 0; i < 6; i++) {
      final k = i / 5, h = w * (.07 + .15 * sin(k * pi) * (.75 + r.nextDouble() * .5));
      path.addOval(Rect.fromCircle(center: o + Offset((k - .5) * w * .82, -h * .55), radius: h));
    }
    path.addRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: o, width: w, height: w * .13), Radius.circular(w)));
    final b = path.getBounds();
    canvas.drawPath(
      path,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.white.withValues(alpha: a),
            Colors.white.withValues(alpha: a * .25),
          ],
        ).createShader(b),
    );
  }

  @override
  bool shouldRepaint(_Sky old) => old.part != part;
}
