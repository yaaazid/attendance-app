import 'dart:math';

import 'package:flutter/material.dart';

import '../core/format.dart';
import '../core/sky.dart';
import '../core/theme.dart';
import '../models/office.dart';

/// Peta kecil: kantor di tengah, lingkaran batasnya, dan posisimu.
class Radar extends StatelessWidget {
  const Radar({super.key, required this.office, this.at, this.onDrag, this.dark = false});
  final Office office;

  /// Posisi dalam meter dari kantor (timur, utara).
  final (double, double)? at;

  /// Hanya di mode coba: titiknya bisa digeser.
  final ValueChanged<(double, double)>? onDrag;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    final c = context.c, ink = dark ? Colors.white : c.ink;
    return LayoutBuilder(
      builder: (_, box) {
        final s = box.biggest, mid = s.center(Offset.zero), px = s.shortestSide * .3 / office.radius;
        final a = at, d = a == null ? null : sqrt(a.$1 * a.$1 + a.$2 * a.$2);
        // yang jauh sekali tetap terlihat di tepi
        final edge = s.shortestSide * .45;
        var o = a == null ? mid : Offset(a.$1 * px, -a.$2 * px);
        if (a != null && o.distance > edge) o = o / o.distance * edge;
        final inside = d != null && d <= office.radius;
        final view = Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned.fill(
              child: CustomPaint(painter: _Rings(s.shortestSide * .3, ink, inside ? c.good : c.warn, dark)),
            ),
            Positioned(
              left: mid.dx - s.shortestSide * .2,
              top: mid.dy - s.shortestSide * .2,
              child: Image.asset(
                officeImage(OfficeScene.kerja, dark ? DayPart.malam : DayPart.siang),
                width: s.shortestSide * .4,
                excludeFromSemantics: true,
              ),
            ),
            if (a != null)
              AnimatedPositioned(
                duration: context.ms(onDrag == null ? 700 : 90),
                curve: Curves.easeOutCubic,
                left: mid.dx + o.dx - 22,
                top: mid.dy + o.dy - 22,
                child: _Dot(inside ? (dark ? Brand.mint : c.good) : (dark ? Brand.peach : c.warn)),
              ),
          ],
        );
        if (onDrag == null) return view;
        void move(Offset p) => onDrag!(((p.dx - mid.dx) / px, (mid.dy - p.dy) / px));
        return Semantics(
          label: 'Posisi simulasi, ${metres(d ?? 0)} dari kantor',
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (e) => move(e.localPosition),
            onHorizontalDragUpdate: (e) => move(e.localPosition),
            onVerticalDragUpdate: (e) => move(e.localPosition),
            child: view,
          ),
        );
      },
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot(this.color);
  final Color color;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: 44,
    child: Center(
      child: AnimatedContainer(
        duration: context.ms(300),
        width: 24,
        height: 24,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 4),
          boxShadow: [BoxShadow(color: color.withValues(alpha: .5), blurRadius: 16, spreadRadius: 2)],
        ),
      ),
    ),
  );
}

class _Rings extends CustomPainter {
  const _Rings(this.r, this.ink, this.zone, this.dark);
  final double r;
  final Color ink, zone;
  final bool dark;

  @override
  void paint(Canvas canvas, Size s) {
    final c = s.center(Offset.zero),
        line = Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2;
    for (var i = 2; i < 6; i++) {
      canvas.drawCircle(c, r * i * .5 + r * .5, line..color = ink.withValues(alpha: .16 / i * 1.6));
    }
    canvas
      ..drawCircle(c, r, Paint()..color = zone.withValues(alpha: .14))
      ..drawCircle(
        c,
        r,
        line
          ..color = zone.withValues(alpha: .8)
          ..strokeWidth = 2.4,
      );
  }

  @override
  bool shouldRepaint(_Rings o) => o.zone != zone || o.r != r || o.ink != ink;
}
