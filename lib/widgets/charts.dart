import 'dart:math';

import 'package:flutter/material.dart';

import '../core/format.dart';
import '../core/theme.dart';
import '../models/attendance.dart';
import '../models/office.dart';
import 'backdrop.dart';

/// Satu batang untuk tiap hari, tingginya lama kerja dibanding targetnya.
class WeekBars extends StatelessWidget {
  const WeekBars({super.key, required this.days, required this.office, required this.now, this.height = 150});
  final Map<String, WorkDay> days;
  final Office office;
  final DateTime now;
  final double height;

  @override
  Widget build(BuildContext context) {
    final c = context.c, from = DateTime(now.year, now.month, now.day - 6);
    final goal = (office.end - office.start).clamp(60, 1440);
    return SizedBox(
      height: height,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (var i = 0; i < 7; i++)
            Expanded(child: _bar(context, c, DateTime(from.year, from.month, from.day + i), goal, i)),
        ],
      ),
    );
  }

  Widget _bar(BuildContext context, Palette c, DateTime d, int goal, int i) {
    final w = days[dateKey(d)], m = w?.minutes(now) ?? 0, late = (w?.late(office) ?? 0) > 0, today = sameDay(d, now);
    final room = height - 52, dark = Theme.of(context).brightness == Brightness.dark;
    return Semantics(
      label: '${longDate(d)}, ${m == 0 ? 'kosong' : span(m)}',
      excludeSemantics: true,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Text(m < 30 ? '' : '${(m / 60).round()}', style: ui(14.5, w: 560, color: c.ink)),
          const SizedBox(height: 4),
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: m == 0 ? 0 : (m / goal).clamp(.08, 1.12)),
            duration: context.ms(700 + i * 90),
            curve: Curves.easeOutBack,
            builder: (_, v, _) => Container(
              height: max(8, room * v / 1.12),
              margin: const EdgeInsets.symmetric(horizontal: 5),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                color: m == 0 ? c.line : null,
                gradient: m == 0
                    ? null
                    : LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: late
                            ? const [Color(0xFFF7A87A), Color(0xFFE2703A)]
                            : dark
                            ? const [Brand.mint, Brand.aqua]
                            : const [Color(0xFF35B98A), Color(0xFF17758C)],
                      ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            dayNames[d.weekday - 1].substring(0, 3),
            style: ui(14, w: today ? 640 : 460, color: today ? c.accent : c.soft),
          ),
        ],
      ),
    );
  }
}

/// Jam masuk sepanjang bulan. Garis putus-putusnya jam mulai kerja; di atasnya lebih awal, di bawahnya telat.
class ArrivalChart extends StatefulWidget {
  const ArrivalChart({super.key, required this.days, required this.office, required this.month, this.onTap});
  final List<WorkDay> days;
  final Office office;
  final DateTime month;
  final ValueChanged<WorkDay>? onTap;

  @override
  State<ArrivalChart> createState() => _ArrivalChartState();
}

class _ArrivalChartState extends State<ArrivalChart> {
  WorkDay? _pick;

  @override
  void didUpdateWidget(ArrivalChart old) {
    super.didUpdateWidget(old);
    if (old.month != widget.month) _pick = null;
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c,
        list = [
          for (final d in widget.days)
            if (d.clockIn != null) d,
        ]..sort((a, b) => a.date.compareTo(b.date));
    final n = DateTime(widget.month.year, widget.month.month + 1, 0).day, p = _pick ?? list.lastOrNull;
    final late = p == null ? 0 : minuteOf(p.clockIn!.time) - widget.office.start;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          p == null
              ? 'Belum ada jam masuk'
              : '${longDate(p.date)} masuk ${clock(p.clockIn!.time)}, ${late == 0
                    ? 'pas'
                    : late > 0
                    ? '${span(late)} setelah mulai'
                    : '${span(-late)} lebih awal'}',
          style: ui(16.5, w: 500, color: c.ink),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 168,
          child: LayoutBuilder(
            builder: (_, box) {
              void pick(Offset o) {
                if (list.isEmpty) return;
                final day = (o.dx - 44) / (box.maxWidth - 56) * (n - 1) + 1;
                final near = list.reduce((a, b) => (a.date.day - day).abs() <= (b.date.day - day).abs() ? a : b);
                if (near != _pick) setState(() => _pick = near);
              }

              return MouseRegion(
                onHover: (e) => pick(e.localPosition),
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTapDown: (e) => pick(e.localPosition),
                  onTap: () => p == null ? null : widget.onTap?.call(p),
                  onHorizontalDragUpdate: (e) => pick(e.localPosition),
                  child: TweenAnimationBuilder<double>(
                    key: ValueKey(widget.month),
                    tween: Tween(begin: 0, end: 1),
                    duration: context.ms(1300),
                    curve: Curves.easeInOutCubic,
                    builder: (_, t, _) => CustomPaint(
                      size: Size.infinite,
                      painter: _Arrivals(
                        list,
                        widget.office,
                        n,
                        t,
                        p,
                        c,
                        Theme.of(context).brightness == Brightness.dark,
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _Arrivals extends CustomPainter {
  const _Arrivals(this.list, this.office, this.n, this.t, this.pick, this.c, this.dark);
  final List<WorkDay> list;
  final Office office;
  final int n;
  final double t;
  final WorkDay? pick;
  final Palette c;
  final bool dark;

  @override
  void paint(Canvas canvas, Size s) {
    const l = 44.0, r = 12.0;
    final lo = office.start - 45, hi = office.start + 60;
    double x(int day) => l + (s.width - l - r) * (day - 1) / (n - 1);
    double y(num m) => 10 + (s.height - 34) * ((m - lo) / (hi - lo)).clamp(0, 1);
    void label(String v, Offset o, {bool center = false}) {
      final p = TextPainter(
        text: TextSpan(
          text: v,
          style: ui(13.5, color: c.soft),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      p.paint(canvas, o - Offset(center ? p.width / 2 : 0, p.height / 2));
    }

    final base = y(office.start);
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTRB(l - 6, base, s.width, s.height - 24), const Radius.circular(12)),
      Paint()..color = (dark ? Brand.peach : const Color(0xFFE2703A)).withValues(alpha: .08),
    );
    for (var i = l; i < s.width; i += 11) {
      canvas.drawLine(
        Offset(i, base),
        Offset(i + 5, base),
        Paint()
          ..color = c.soft.withValues(alpha: .6)
          ..strokeWidth = 1.4,
      );
    }
    label(clockOf(lo), Offset(0, y(lo) + 2));
    label(clockOf(office.start), Offset(0, base));
    label(clockOf(hi), Offset(0, y(hi)));
    for (final d in [1, 8, 15, 22, n]) {
      label('$d', Offset(x(d), s.height - 8), center: true);
    }
    if (list.isEmpty) return;
    final pts = [for (final d in list) Offset(x(d.date.day), y(minuteOf(d.clockIn!.time)))];
    final path = Path()..moveTo(pts.first.dx, pts.first.dy);
    for (var i = 1; i < pts.length; i++) {
      final a = pts[i - 1], b = pts[i], m = (a.dx + b.dx) / 2;
      path.cubicTo(m, a.dy, m, b.dy, b.dx, b.dy);
    }
    final good = dark ? Brand.mint : const Color(0xFF1C9C78), bad = dark ? Brand.peach : const Color(0xFFE2703A);
    for (final m in path.computeMetrics()) {
      canvas.drawPath(
        m.extractPath(0, m.length * t),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.6
          ..strokeCap = StrokeCap.round
          ..color = good.withValues(alpha: .5),
      );
    }
    for (var i = 0; i < pts.length; i++) {
      final k = Curves.easeOutBack.transform(((t * (pts.length + 4) - i) / 4).clamp(0, 1));
      if (k <= 0) continue;
      final late = list[i].late(office) > 0, on = list[i].date == pick?.date;
      if (on) {
        canvas.drawPath(sparkle(pts[i], 15 * k, .3), Paint()..color = late ? bad : good);
      } else {
        canvas
          ..drawCircle(pts[i], 5.2 * k, Paint()..color = c.paper)
          ..drawCircle(pts[i], 4 * k, Paint()..color = late ? bad : good);
      }
    }
  }

  @override
  bool shouldRepaint(_Arrivals o) => o.t != t || o.pick != pick || o.list != list || o.dark != dark;
}

/// Garis waktu satu hari, dari jam masuk sampai pulang.
class DayLine extends StatelessWidget {
  const DayLine({super.key, required this.day, required this.office, required this.now});
  final WorkDay day;
  final Office office;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final c = context.c, a = day.clockIn?.time, b = day.clockOut?.time ?? (sameDay(now, day.date) ? now : null);
    final lo = office.start - 75, hi = office.end + 90, late = day.late(office) > 0;
    double f(num m) => ((m - lo) / (hi - lo)).clamp(0, 1);
    return LayoutBuilder(
      builder: (_, box) => SizedBox(
        height: 8,
        child: Stack(
          children: [
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(color: c.line, borderRadius: BorderRadius.circular(9)),
              ),
            ),
            if (a != null)
              Positioned(
                left: box.maxWidth * f(minuteOf(a)),
                width: max(8, box.maxWidth * (b == null ? .02 : f(minuteOf(b)) - f(minuteOf(a)))),
                top: 0,
                bottom: 0,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(9),
                    gradient: LinearGradient(
                      colors: late
                          ? const [Color(0xFFE2703A), Color(0xFFF7B48A)]
                          : const [Color(0xFF17758C), Color(0xFF52C79C)],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
