import 'dart:async';

import 'package:flutter/material.dart';

import '../core/format.dart';
import '../core/scope.dart';
import '../core/theme.dart';
import '../models/attendance.dart';
import '../widgets/backdrop.dart';
import '../widgets/controls.dart';
import '../widgets/glass.dart';
import '../widgets/ring.dart';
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
    if (s.width >= 980) {
      return Scaffold(
        body: Row(
          children: [
            SizedBox(
              width: (s.width * .4).clamp(420, 640),
              child: Backdrop(
                child: SafeArea(right: false, child: TodayView(room: s.height)),
              ),
            ),
            Expanded(
              child: SafeArea(
                left: false,
                child: Column(
                  children: [
                    Padding(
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
              child: Padding(
                padding: EdgeInsets.only(top: pad.top, bottom: pad.bottom + 92),
                child: TodayView(room: s.height - pad.vertical - 92),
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
                  tint: _tab == 0 ? const Color(0x59103540) : const Color(0xCC12404C),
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

/// Jam hari ini: cincin menyala dari jam masuk sampai sekarang.
class TodayView extends StatelessWidget {
  const TodayView({super.key, required this.room});
  final double room;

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
    final app = context.app, t = app.today, o = app.office, now = app.now, next = app.next;
    final start = o?.start ?? 480, end = o?.end ?? 1020, whole = (end - start).clamp(60, 1440);
    double at(DateTime d) => ((minuteOf(d) - start) / whole).clamp(0, 1);
    final a = t.clockIn?.time, b = t.clockOut?.time, short = room < 560;
    final late = o == null ? 0 : t.late(o);
    final status = switch (next) {
      ClockType.masuk =>
        minuteOf(now) > start + 5 ? 'Belum absen, lewat ${span(minuteOf(now) - start)}' : 'Mulai jam ${clockOf(start)}',
      ClockType.pulang => t.minutes(now) < 1 ? 'Baru saja masuk' : 'Sudah ${span(t.minutes(now))}',
      null => 'Total ${span(t.minutes())}',
    };
    return LayoutBuilder(
      builder: (_, box) {
        final side = box.maxWidth > box.maxHeight * 1.35,
            d = side
                ? (box.maxHeight * .86).clamp(170.0, 420.0)
                : [box.maxWidth - 56, box.maxHeight * (short ? .5 : .54), 460.0].reduce((x, y) => x < y ? x : y);
        final ring = TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: a == null ? 0 : at(b ?? now)),
          duration: context.ms(1400),
          curve: Curves.easeOutCubic,
          builder: (_, v, child) => SizedBox.square(
            dimension: d,
            child: CustomPaint(
              painter: TickRing(
                value: v,
                from: a == null ? 0 : at(a).clamp(0, v),
                ticks: 61,
                sweep: .84,
                star: a != null && b == null,
              ),
              child: child,
            ),
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(longDate(now), style: ui(d * .044 + 3, w: 460, color: const Color(0xFFD5E9EC))),
                  Text(
                    clock(now),
                    style: ui(
                      d * .235,
                      w: 600,
                      color: Colors.white,
                      h: 1.12,
                      ls: -d * .008,
                    ).copyWith(fontFeatures: tabular),
                  ),
                  Text(status, style: ui(d * .044 + 3, w: 540, color: Brand.gold)),
                ],
              ),
              Positioned(
                bottom: d * .035,
                left: d * .19,
                right: d * .19,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    for (final m in [start, end])
                      Text(clockOf(m), style: ui(15, w: 480, color: const Color(0xFFB9D5DA))),
                  ],
                ),
              ),
            ],
          ),
        );
        final head = Column(
          crossAxisAlignment: side ? CrossAxisAlignment.start : CrossAxisAlignment.center,
          children: [
            Text(
              '${switch (now.hour) {
                < 11 => 'Pagi',
                < 15 => 'Siang',
                < 18 => 'Sore',
                _ => 'Malam',
              }}, ${app.profile!.name.split(' ').first}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: ui(short ? 26 : 34, w: 640, color: Colors.white, ls: -.8),
            ),
            if (app.isDemo) Text('Mode coba', style: ui(15.5, w: 500, color: Brand.gold)),
          ],
        );
        final foot = Column(
          crossAxisAlignment: side ? CrossAxisAlignment.start : CrossAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _Mark('Masuk', a, note: late > 0 ? 'telat ${span(late)}' : null),
                const SizedBox(width: 34),
                _Mark('Pulang', b),
              ],
            ),
            SizedBox(height: short ? 14 : 22),
            PillButton(
              next == null ? 'Sudah lengkap hari ini' : 'Absen ${next.label.toLowerCase()}',
              next == null ? null : () => _open(context),
              icon: next == null ? Icons.check_rounded : Icons.face_rounded,
              color: Brand.gold,
              ink: Brand.deep,
              height: short ? 54 : 64,
            ),
          ],
        );
        return side
            ? Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  ring,
                  const SizedBox(width: 44),
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      head,
                      SizedBox(height: short ? 14 : 28),
                      foot,
                    ],
                  ),
                ],
              )
            : Padding(
                padding: EdgeInsets.symmetric(vertical: short ? 10 : 20),
                child: Column(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [head, ring, foot]),
              );
      },
    );
  }
}

class _Mark extends StatelessWidget {
  const _Mark(this.label, this.at, {this.note});
  final String label;
  final DateTime? at;
  final String? note;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Text(label, style: ui(15.5, color: const Color(0xFFD5E9EC))),
      Text(
        at == null ? 'belum' : clock(at!),
        style: ui(
          24,
          w: 600,
          color: at == null ? const Color(0xFF9CC3CA) : Colors.white,
          h: 1.25,
        ).copyWith(fontFeatures: tabular),
      ),
      if (note != null) Text(note!, style: ui(14.5, w: 520, color: Brand.peach)),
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
