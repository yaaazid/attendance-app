import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/format.dart';
import '../core/scope.dart';
import '../core/theme.dart';
import '../models/attendance.dart';
import '../models/office.dart';
import '../widgets/charts.dart';
import '../widgets/controls.dart';
import '../widgets/glass.dart';
import '../widgets/ring.dart';

class HistoryView extends StatefulWidget {
  const HistoryView({super.key, required this.top, required this.bottom});
  final double top, bottom;

  @override
  State<HistoryView> createState() => _HistoryViewState();
}

class _HistoryViewState extends State<HistoryView> {
  DateTime? _month;

  @override
  Widget build(BuildContext context) {
    final app = context.app, c = context.c, now = app.now, days = app.days;
    final o = app.office ?? const Office(lat: 0, lng: 0);
    final m = _month ?? DateTime(now.year, now.month), next = DateTime(m.year, m.month + 1);
    final list = [
      for (final d in days.values)
        if (!d.date.isBefore(m) && d.date.isBefore(next)) d,
    ]..sort((a, b) => b.date.compareTo(a.date));
    final came = [
      for (final d in list)
        if (d.clockIn != null) d,
    ];
    final late = came.where((d) => d.late(o) > 0).length, total = came.fold(0, (n, d) => n + d.minutes(now));
    final avg = came.isEmpty ? null : came.fold(0, (n, d) => n + minuteOf(d.clockIn!.time)) ~/ came.length;
    void go(int k) => setState(() => _month = DateTime(m.year, m.month + k));
    return ColoredBox(
      color: c.paper,
      child: RefreshIndicator(
        onRefresh: app.refresh,
        child: ListView(
          padding: EdgeInsets.fromLTRB(0, widget.top, 0, widget.bottom),
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 760),
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: MediaQuery.sizeOf(context).width >= 980 ? 40 : 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              '${monthNames[m.month - 1]}${m.year == now.year ? '' : ' ${m.year}'}',
                              style: ui(36, w: 640, color: c.ink, ls: -1),
                            ),
                          ),
                          IconButton(
                            tooltip: 'Bulan sebelumnya',
                            onPressed: () => go(-1),
                            icon: Icon(Icons.chevron_left_rounded, color: c.ink, size: 30),
                          ),
                          IconButton(
                            tooltip: 'Bulan berikutnya',
                            onPressed: next.isAfter(now) ? null : () => go(1),
                            icon: Icon(
                              Icons.chevron_right_rounded,
                              color: next.isAfter(now) ? c.line : c.ink,
                              size: 30,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _Stat('${came.length}', 'hari hadir'),
                          _Stat('$late', 'kali telat'),
                          _Stat(avg == null ? '--' : clockOf(avg), 'jam masuk rata-rata'),
                          _Stat('${(total / 60).round()}', 'jam kerja'),
                        ],
                      ),
                      const SizedBox(height: 24),
                      _Calendar(m, days, o, now, onTap: _open),
                      if (came.length > 1) ...[
                        const SizedBox(height: 32),
                        Text('Jam masuk', style: ui(24, w: 640, color: c.ink, ls: -.5)),
                        const SizedBox(height: 4),
                        ArrivalChart(days: came, office: o, month: m, onTap: _open),
                      ],
                      const SizedBox(height: 28),
                      if (list.isNotEmpty) Text('Tiap hari', style: ui(24, w: 640, color: c.ink, ls: -.5)),
                      const SizedBox(height: 6),
                      if (list.isEmpty)
                        Text('Belum ada absen di bulan ini.', style: ui(17, color: c.soft))
                      else
                        for (final d in list) _Row(d, o, now, () => _open(d)),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _open(WorkDay d) => sheet<void>(context, (_) => _Detail(d));
}

class _Stat extends StatelessWidget {
  const _Stat(this.value, this.label);
  final String value, label;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            value,
            style: ui(27, w: 620, color: context.c.ink, h: 1.15, ls: -.6).copyWith(fontFeatures: tabular),
          ),
        ),
        Text(label, style: ui(14.5, color: context.c.soft, h: 1.25)),
      ],
    ),
  );
}

/// Tiap hari satu cincin: makin penuh jam kerjanya, makin penuh cincinnya.
class _Calendar extends StatelessWidget {
  const _Calendar(this.month, this.days, this.office, this.now, {required this.onTap});
  final DateTime month, now;
  final Map<String, WorkDay> days;
  final Office office;
  final ValueChanged<WorkDay> onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.c, lead = month.weekday - 1, n = DateTime(month.year, month.month + 1, 0).day;
    return LayoutBuilder(
      builder: (_, box) {
        final w = box.maxWidth / 7, h = w.clamp(44.0, 84.0);
        return Column(
          children: [
            Row(
              children: [
                for (final d in dayNames)
                  Expanded(
                    child: Text(
                      d.substring(0, 3),
                      textAlign: TextAlign.center,
                      style: ui(14.5, w: 500, color: c.soft),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            for (var r = 0; r * 7 < lead + n; r++)
              Row(
                children: [
                  for (var i = r * 7 - lead + 1; i <= r * 7 - lead + 7; i++)
                    SizedBox(width: w, height: h, child: i < 1 || i > n ? null : _cell(context, i, h, r)),
                ],
              ),
          ],
        );
      },
    );
  }

  Widget _cell(BuildContext context, int i, double h, int row) {
    final c = context.c, date = DateTime(month.year, month.month, i), d = days[dateKey(date)];
    final today = sameDay(date, now), full = (office.end - office.start).clamp(60, 1440);
    final v = d == null ? 0.0 : (d.minutes(now) / full).clamp(.06, 1.0), late = d != null && d.late(office) > 0;
    final size = h - 8, dark = Theme.of(context).brightness == Brightness.dark;
    final child = Center(
      child: TweenAnimationBuilder<double>(
        key: ValueKey(date),
        tween: Tween(begin: 0, end: v),
        duration: context.ms(700 + row * 120),
        curve: Curves.easeOutCubic,
        builder: (_, t, child) => SizedBox.square(
          dimension: size,
          child: CustomPaint(
            painter: d == null
                ? null
                : TickRing(
                    value: t,
                    ticks: 24,
                    length: .13,
                    track: c.line,
                    colors: late
                        ? [dark ? Brand.peach : const Color(0xFFE2703A)]
                        : (dark ? const [Brand.mint, Brand.aqua] : const [Color(0xFF1FA274), Color(0xFF1C8CA3)]),
                  ),
            child: child,
          ),
        ),
        child: Center(
          child: Container(
            width: size * .54,
            height: size * .54,
            alignment: Alignment.center,
            decoration: BoxDecoration(shape: BoxShape.circle, color: today ? c.accent : null),
            child: Text(
              '$i',
              style: ui(
                (size * .27).clamp(14, 19),
                w: d != null || today ? 600 : 420,
                color: today ? c.onAccent : (d != null ? c.ink : c.soft),
              ),
            ),
          ),
        ),
      ),
    );
    if (d == null) return child;
    return Bouncy(
      label: '${longDate(date)}, ${span(d.minutes(now))}${late ? ', telat' : ''}',
      radius: h / 2,
      onTap: () => onTap(d),
      child: child,
    );
  }
}

class _Row extends StatelessWidget {
  const _Row(this.d, this.office, this.now, this.onTap);
  final WorkDay d;
  final Office office;
  final DateTime now;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.c, late = d.late(office), a = d.clockIn, b = d.clockOut, today = sameDay(d.date, now);
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 4),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(today ? 'Hari ini' : longDate(d.date), style: ui(17, w: 540, color: c.ink)),
                      Text(
                        late > 0 ? 'Telat ${span(late)}' : (b == null && !today ? 'Lupa absen pulang' : 'Tepat waktu'),
                        style: ui(15, color: late > 0 || (b == null && !today) ? c.warn : c.soft),
                      ),
                    ],
                  ),
                ),
                for (final t in [a, b])
                  SizedBox(
                    width: 62,
                    child: Text(
                      t == null ? (t == b && today ? 'belum' : '--') : clock(t.time),
                      textAlign: TextAlign.right,
                      style: ui(17, w: 540, color: t == null ? c.soft : c.ink).copyWith(fontFeatures: tabular),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 9),
            DayLine(day: d, office: office, now: now),
          ],
        ),
      ),
    );
  }
}

class _Detail extends StatelessWidget {
  const _Detail(this.d);
  final WorkDay d;

  @override
  Widget build(BuildContext context) {
    final app = context.app, c = context.c, m = d.minutes(app.now);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(longDate(d.date), style: ui(28, w: 640, color: c.ink, ls: -.6)),
        const SizedBox(height: 4),
        Text(
          [m > 0 ? span(m) : 'Belum ada absen pulang', if (d.clockIn?.sample ?? false) 'data contoh'].join(', '),
          style: ui(17, color: c.soft),
        ),
        const SizedBox(height: 18),
        for (final a in [?d.clockIn, ?d.clockOut])
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Container(
              padding: const EdgeInsets.fromLTRB(18, 14, 10, 14),
              decoration: BoxDecoration(color: c.card, borderRadius: BorderRadius.circular(22)),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('${a.type.label} ${clock(a.time)}', style: ui(19, w: 600, color: c.ink)),
                        Text(
                          '${metres(a.distance)} dari ${app.office?.name ?? 'kantor'}',
                          style: ui(15.5, color: c.soft),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Buka di peta',
                    onPressed: () => launchUrl(
                      Uri.https('www.google.com', '/maps/search/', {'api': '1', 'query': '${a.lat},${a.lng}'}),
                      mode: LaunchMode.externalApplication,
                    ),
                    icon: Icon(Icons.map_rounded, color: c.accent),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
