import 'dart:math';

import 'package:flutter/material.dart';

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

/// Langit teal dengan bintang dan titik logo yang mengambang pelan.
class Backdrop extends StatefulWidget {
  const Backdrop({super.key, required this.child, this.still = false});
  final Widget child;
  final bool still;

  @override
  State<Backdrop> createState() => _BackdropState();
}

class _BackdropState extends State<Backdrop> with SingleTickerProviderStateMixin {
  late final _t = AnimationController(vsync: this, duration: const Duration(seconds: 24));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final run = !widget.still && !context.calm;
    if (run && !_t.isAnimating) _t.repeat();
    if (!run) _t.stop();
  }

  @override
  void dispose() {
    _t.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      RepaintBoundary(child: CustomPaint(painter: _Sky(_t))),
      widget.child,
    ],
  );
}

class _Sky extends CustomPainter {
  _Sky(this.t) : super(repaint: t);
  final Animation<double> t;

  static const _colors = [Brand.gold, Brand.aqua, Brand.peach, Brand.mint];
  static final _items = () {
    final r = Random(9);
    return [
      for (var i = 0; i < 22; i++)
        (r.nextDouble(), r.nextDouble(), 2.5 + pow(r.nextDouble(), 3) * 17, r.nextInt(4), r.nextDouble(), i % 3 == 0),
    ];
  }();

  @override
  void paint(Canvas canvas, Size s) {
    final rect = Offset.zero & s;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF256778), Brand.teal, Brand.deep],
          stops: [0, .42, 1],
        ).createShader(rect),
    );
    for (final (x, y, c) in [(.12, .06, Brand.aqua), (.95, .32, Brand.mint), (.3, 1.02, Brand.gold)]) {
      final o = Offset(x * s.width, y * s.height), r = s.longestSide * .5;
      canvas.drawCircle(
        o,
        r,
        Paint()
          ..shader = RadialGradient(
            colors: [c.withValues(alpha: .22), c.withValues(alpha: 0)],
          ).createShader(Rect.fromCircle(center: o, radius: r)),
      );
    }
    for (final (x, y, r, c, ph, dot) in _items) {
      final a = (t.value + ph) * 2 * pi, o = Offset(x * s.width + sin(a) * 9, y * s.height + cos(a * 2) * 7);
      final p = Paint()..color = _colors[c].withValues(alpha: .3 + .45 * (.5 + .5 * sin(a * 3)));
      dot ? canvas.drawCircle(o, r * .34, p) : canvas.drawPath(sparkle(o, r), p);
    }
  }

  @override
  bool shouldRepaint(_Sky old) => false;
}
