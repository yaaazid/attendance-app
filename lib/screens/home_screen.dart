import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../core/format.dart';
import '../core/scope.dart';
import '../core/sky.dart';
import '../core/theme.dart';
import '../models/attendance.dart';
import '../widgets/avatar.dart';
import '../widgets/backdrop.dart';
import '../widgets/charts.dart';
import '../widgets/controls.dart';
import '../widgets/glass.dart';
import '../widgets/office_globe.dart';
import '../widgets/ring.dart';
import '../widgets/slide_action.dart';
import 'face_screen.dart';
import 'history_view.dart';
import 'settings_view.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _tab = 0;
  Timer? _tick;

  @override
  void initState() {
    super.initState();
    _tick = Timer.periodic(const Duration(seconds: 20), (_) => context.readApp.tick());
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  Widget _switch(Widget child) => AnimatedSwitcher(
    duration: context.ms(420),
    switchInCurve: Curves.easeOutCubic,
    switchOutCurve: Curves.easeInCubic,
    layoutBuilder: (cur, prev) => Stack(fit: StackFit.expand, children: [...prev, ?cur]),
    child: child,
  );

  @override
  Widget build(BuildContext context) {
    final s = MediaQuery.sizeOf(context), c = context.c, pad = MediaQuery.paddingOf(context);
    final part = DayPart.of(context.app.now);
    if (s.width >= 980) {
      return Scaffold(
        body: Row(
          children: [
            SizedBox(
              width: (s.width * .4).clamp(420, 640),
              child: Backdrop(
                part: part,
                child: SafeArea(right: false, child: const TodayView(bottom: 16, summary: false)),
              ),
            ),
            Expanded(
              child: SafeArea(
                left: false,
                child: Column(
                  children: [
                    Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 760),
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(40, 26, 40, 0),
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: SizedBox(
                              width: 300,
                              child: Segmented(
                                items: const {1: 'Riwayat', 2: 'Pengaturan'},
                                value: _tab == 2 ? 2 : 1,
                                onChanged: (v) => setState(() => _tab = v),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: _switch(
                        _tab == 2
                            ? const SettingsView(key: ValueKey(2), top: 26, bottom: 40)
                            : const HistoryView(key: ValueKey(1), top: 26, bottom: 40),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    }
    final top = pad.top + 22, bottom = pad.bottom + 112;
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          _switch(switch (_tab) {
            0 => Backdrop(
              key: const ValueKey(0),
              part: part,
              child: Padding(
                padding: EdgeInsets.only(top: pad.top),
                child: TodayView(bottom: pad.bottom + 96),
              ),
            ),
            1 => HistoryView(key: const ValueKey(1), top: top, bottom: bottom),
            _ => SettingsView(key: const ValueKey(2), top: top, bottom: bottom),
          }),
          Positioned(
            left: 16,
            right: 16,
            bottom: pad.bottom + 14,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 400),
                child: Glass(
                  radius: 99,
                  tint: const Color(0xCC12404C),
                  padding: const EdgeInsets.all(7),
                  child: Row(
                    children: [
                      for (final (i, icon, text) in const [
                        (0, Icons.face_rounded, 'Hari ini'),
                        (1, Icons.calendar_month_rounded, 'Riwayat'),
                        (2, Icons.tune_rounded, 'Pengaturan'),
                      ])
                        Expanded(
                          child: Semantics(
                            selected: _tab == i,
                            child: Bouncy(
                              onTap: () => setState(() => _tab = i),
                              child: AnimatedContainer(
                                duration: context.ms(260),
                                padding: const EdgeInsets.symmetric(vertical: 8),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: _tab == i ? .22 : 0),
                                  borderRadius: BorderRadius.circular(99),
                                ),
                                child: Column(
                                  children: [
                                    Icon(icon, color: Colors.white, size: 25),
                                    Text(text, style: ui(13.5, w: 540, color: Colors.white, h: 1.3)),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (_tab != 0)
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: pad.top,
              child: ColoredBox(color: c.paper),
            ),
        ],
      ),
    );
  }
}

/// Hari ini: kantor mini di dalam cincin waktu, jam, dan tombol geser untuk absen.
class TodayView extends StatelessWidget {
  const TodayView({super.key, required this.bottom, this.summary = true});

  /// Ruang untuk menu bawah.
  final double bottom;
  final bool summary;

  Future<void> _open(BuildContext context) async {
    final app = context.readApp, nav = Navigator.of(context), next = app.next;
    if (next == null) return;
    if (next == ClockType.pulang && app.office != null && minuteOf(app.now) < app.office!.end) {
      final ok = await sheet<bool>(context, (_) => _Early(app.office!.end - minuteOf(app.now)));
      if (ok != true || !context.mounted) return;
    }
    var sim = false;
    if (app.isDemo) {
      final v = await sheet<bool>(context, (_) => const _Choose());
      if (v == null) return;
      sim = v;
    }
    await nav.push(FaceScreen.route(simulate: sim));
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app, t = app.today, o = app.office, now = app.now, next = app.next, part = DayPart.of(now);
    final start = o?.start ?? 480, end = o?.end ?? 1020, whole = (end - start).clamp(60, 1440);
    double at(DateTime d) => ((minuteOf(d) - start) / whole).clamp(0, 1);
    final a = t.clockIn?.time, b = t.clockOut?.time, late = o == null ? 0 : t.late(o);
    final status = switch (next) {
      ClockType.masuk => minuteOf(now) > start + 5 ? 'Belum absen masuk' : 'Kerja mulai jam ${clockOf(start)}',
      ClockType.pulang => t.minutes(now) < 1 ? 'Baru saja masuk' : 'Sudah kerja ${span(t.minutes(now))}',
      null => 'Selesai, total ${span(t.minutes())}',
    };
    final scene = switch (next) {
      ClockType.masuk => OfficeScene.datang,
      ClockType.pulang => OfficeScene.kerja,
      null => OfficeScene.pulang,
    };
    return LayoutBuilder(
      builder: (_, box) {
        final H = box.maxHeight - bottom, side = box.maxWidth > H * 1.3;
        final short = H < 600;
        Widget globe(double d) => TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: a == null ? 0 : at(b ?? now)),
          duration: context.ms(1500),
          curve: Curves.easeOutCubic,
          builder: (_, v, child) => CustomPaint(
            painter: TickRing(
              value: v,
              from: a == null ? 0 : at(a).clamp(0, v),
              ticks: 73,
              sweep: .86,
              length: .06,
              star: a != null && b == null,
              track: part.track,
              colors: part.glow,
            ),
            child: child,
          ),
          child: SizedBox.square(
            dimension: d,
            child: Stack(
              alignment: Alignment.center,
              children: [
                OfficeGlobe(scene: scene, part: part, size: d * .9),
                Positioned(
                  bottom: 0,
                  left: d * .2,
                  right: d * .2,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      for (final m in [start, end]) Text(clockOf(m), style: ui(15, w: 540, color: part.soft)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
        final head = Row(
          children: [
            Container(
              width: 50,
              height: 50,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 2.5),
              ),
              child: const Avatar3D(turn: 0),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${switch (part) {
                      DayPart.pagi => 'Pagi',
                      DayPart.siang => 'Siang',
                      DayPart.sore => 'Sore',
                      DayPart.malam => 'Malam',
                    }}, ${app.profile!.name.split(' ').first}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ui(22, w: 640, color: part.ink, ls: -.4, h: 1.15),
                  ),
                  Text(
                    app.isDemo ? '${longDate(now)}, mode coba' : longDate(now),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ui(15, w: 480, color: part.soft),
                  ),
                ],
              ),
            ),
          ],
        );
        Widget time(double size, CrossAxisAlignment x) => Column(
          crossAxisAlignment: x,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              clock(now),
              style: ui(size, w: 640, color: part.ink, h: 1, ls: -size * .045).copyWith(fontFeatures: tabular),
            ),
            const SizedBox(height: 4),
            Text(status, style: ui(18, w: 560, color: part.soft)),
          ],
        );
        final marks = Row(
          mainAxisAlignment: side ? MainAxisAlignment.start : MainAxisAlignment.spaceEvenly,
          children: [
            _Mark('Masuk', a, part, note: late > 0 ? 'telat ${span(late)}' : null),
            if (side) const SizedBox(width: 40),
            _Mark('Pulang', b, part),
          ],
        );
        final action = ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: AnimatedSwitcher(
            duration: context.ms(500),
            child: next == null
                ? PillButton(
                    key: const ValueKey('usai'),
                    'Sudah lengkap hari ini',
                    null,
                    icon: Icons.check_rounded,
                    color: part.dark ? Brand.mint : Brand.deep,
                    ink: part.dark ? Brand.deep : Colors.white,
                    height: 64,
                    expand: true,
                  )
                : SlideAction(
                    key: ValueKey(next),
                    label: 'Absen ${next.label.toLowerCase()}',
                    dark: part.dark,
                    onDone: () => _open(context),
                  ),
          ),
        );
        if (side) {
          final d = min(H * .92, box.maxWidth * .46);
          return Align(
            alignment: Alignment.topCenter,
            child: SizedBox(
              height: H,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 28),
                child: Row(
                  children: [
                    Expanded(child: Center(child: globe(d))),
                    const SizedBox(width: 26),
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [head, if (H > 250) time(max(44, H * .17), CrossAxisAlignment.start), marks, action],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }
        final d = min(box.maxWidth - 24, H - (short ? 330 : 390)).clamp(190.0, 620.0);
        final first = SizedBox(
          height: H,
          child: Padding(
            padding: EdgeInsets.fromLTRB(20, short ? 10 : 16, 20, short ? 8 : 14),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                head,
                time((H * .125).clamp(58, 128), CrossAxisAlignment.center),
                SizedBox(
                  height: d,
                  child: OverflowBox(maxWidth: box.maxWidth, child: globe(d)),
                ),
                marks,
                action,
              ],
            ),
          ),
        );
        if (!summary || o == null) return first;
        return SingleChildScrollView(
          child: Column(
            children: [
              first,
              SizedBox(height: max(0, bottom - 76)),
              Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: context.c.paper,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(38)),
                ),
                padding: EdgeInsets.fromLTRB(22, 26, 22, bottom + 14),
                child: Center(
                  child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 640), child: const WeekPanel()),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Ringkasan tujuh hari terakhir.
class WeekPanel extends StatelessWidget {
  const WeekPanel({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.app, c = context.c, o = app.office!, now = app.now, days = app.days;
    final from = DateTime(now.year, now.month, now.day - 6);
    final total = [
      for (final d in days.values)
        if (!d.date.isBefore(from)) d.minutes(now),
    ].fold(0, (a, b) => a + b);
    // berapa hari kerja terakhir berturut-turut tidak telat
    final past = days.values.where((d) => d.clockIn != null).toList()..sort((a, b) => b.date.compareTo(a.date));
    final streak = past.takeWhile((d) => d.late(o) == 0).length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('7 hari terakhir', style: ui(28, w: 640, color: c.ink, ls: -.6)),
        Text(total == 0 ? 'Belum ada jam kerja' : '${span(total)} kerja', style: ui(17, color: c.soft)),
        const SizedBox(height: 14),
        WeekBars(days: days, office: o, now: now),
        if (streak > 1) ...[
          const SizedBox(height: 22),
          Row(
            children: [
              SizedBox.square(dimension: 46, child: CustomPaint(painter: _Star(c.accent))),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  '$streak hari kerja berturut-turut tepat waktu',
                  style: ui(19, w: 580, color: c.ink, h: 1.25),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

class _Star extends CustomPainter {
  const _Star(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size s) {
    canvas
      ..drawPath(sparkle(s.center(Offset.zero), s.width * .5, .3), Paint()..color = Brand.gold)
      ..drawPath(sparkle(Offset(s.width * .92, s.height * .14), s.width * .17), Paint()..color = Brand.peach);
  }

  @override
  bool shouldRepaint(_Star old) => old.color != color;
}

class _Mark extends StatelessWidget {
  const _Mark(this.label, this.at, this.part, {this.note});
  final String label;
  final DateTime? at;
  final DayPart part;
  final String? note;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(label, style: ui(15, w: 480, color: part.soft, h: 1.2)),
      AnimatedSwitcher(
        duration: context.ms(500),
        transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
        child: Text(
          at == null ? 'belum' : clock(at!),
          key: ValueKey(at),
          style: ui(
            24,
            w: 620,
            color: at == null ? part.ink.withValues(alpha: .62) : part.ink,
            h: 1.2,
          ).copyWith(fontFeatures: tabular),
        ),
      ),
      if (note != null)
        Text(note!, style: ui(14.5, w: 580, color: part.dark ? Brand.peach : const Color(0xFF8E2F0C), h: 1.2)),
    ],
  );
}

class _Early extends StatelessWidget {
  const _Early(this.left);
  final int left;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Pulang lebih awal?', style: ui(28, w: 640, color: c.ink, ls: -.6)),
        const SizedBox(height: 8),
        Text(
          'Jam kerjamu masih ${span(left)} lagi. Setelah absen pulang, hari ini tidak bisa diubah.',
          style: ui(16.5, color: c.soft, h: 1.5),
        ),
        const SizedBox(height: 20),
        PillButton('Ya, pulang sekarang', () => Navigator.pop(context, true), expand: true),
        const SizedBox(height: 10),
        PillButton('Nanti saja', () => Navigator.pop(context, false), color: c.card, expand: true),
      ],
    );
  }
}

/// Mode coba: kamera sungguhan atau simulasi.
class _Choose extends StatelessWidget {
  const _Choose();

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Mau pakai apa?', style: ui(28, w: 640, color: c.ink, ls: -.6)),
        const SizedBox(height: 8),
        Text(
          'Dengan kamera, wajahmu dibaca langsung di perangkat ini dan tidak dikirim ke mana pun. Simulasi memakai wajah gambar.',
          style: ui(16.5, color: c.soft, h: 1.5),
        ),
        const SizedBox(height: 20),
        PillButton('Pakai kamera', () => Navigator.pop(context, false), icon: Icons.photo_camera_rounded, expand: true),
        const SizedBox(height: 10),
        PillButton(
          'Pakai simulasi',
          () => Navigator.pop(context, true),
          icon: Icons.face_rounded,
          color: c.card,
          expand: true,
        ),
      ],
    );
  }
}
