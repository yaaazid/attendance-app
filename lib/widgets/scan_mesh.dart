import 'dart:math';

import 'package:flutter/material.dart';

import '../core/theme.dart';

/// Jaring titik di atas wajah, disapu cahaya selama dipindai.
class ScanMesh extends StatefulWidget {
  const ScanMesh({super.key, this.fast = false});
  final bool fast;

  @override
  State<ScanMesh> createState() => _ScanMeshState();
}

class _ScanMeshState extends State<ScanMesh> with SingleTickerProviderStateMixin {
  late final _t = AnimationController(vsync: this);

  void _go() {
    _t.duration = Duration(milliseconds: widget.fast ? 900 : 2600);
    if (context.calm) {
      _t.value = .5;
    } else {
      _t.repeat(reverse: true);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _go();
  }

  @override
  void didUpdateWidget(ScanMesh old) {
    super.didUpdateWidget(old);
    if (old.fast != widget.fast) _go();
  }

  @override
  void dispose() {
    _t.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => CustomPaint(painter: _Mesh(_t), size: Size.infinite);
}

class _Mesh extends CustomPainter {
  _Mesh(this.t) : super(repaint: t);
  final Animation<double> t;

  @override
  void paint(Canvas canvas, Size s) {
    final y0 = s.height * (.08 + .84 * Curves.easeInOut.transform(t.value)), step = s.width / 15, band = s.height * .16;
    for (var j = 0; j * step * .87 < s.height; j++) {
      final y = j * step * .87, d = (y - y0).abs();
      if (d > band) continue;
      final a = pow(1 - d / band, 1.6).toDouble();
      for (var i = 0; i <= 15; i++) {
        final x = (i + (j.isOdd ? .5 : 0)) * step;
        canvas.drawCircle(Offset(x, y), 1 + 1.3 * a, Paint()..color = Colors.white.withValues(alpha: .85 * a));
      }
    }
    canvas.drawRect(
      Rect.fromCenter(center: Offset(s.width / 2, y0), width: s.width, height: band * 1.2),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Brand.mint.withValues(alpha: 0), Brand.mint.withValues(alpha: .28), Brand.mint.withValues(alpha: 0)],
        ).createShader(Rect.fromLTWH(0, y0 - band * .6, s.width, band * 1.2)),
    );
    canvas.drawLine(
      Offset(0, y0),
      Offset(s.width, y0),
      Paint()
        ..color = Colors.white.withValues(alpha: .8)
        ..strokeWidth = 1.6,
    );
  }

  @override
  bool shouldRepaint(_Mesh old) => false;
}
