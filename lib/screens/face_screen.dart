import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

import '../core/format.dart';
import '../core/scope.dart';
import '../core/sky.dart';
import '../core/theme.dart';
import '../data/backend.dart';
import '../face/engine.dart';
import '../face/engine_sim.dart';
import '../face/liveness.dart';
import '../models/attendance.dart';
import '../state/app_state.dart';
import '../widgets/backdrop.dart';
import '../widgets/controls.dart';
import '../widgets/glass.dart';
import '../widgets/office_globe.dart';
import '../widgets/radar.dart';
import '../widgets/ring.dart';
import '../widgets/scan_mesh.dart';

enum _Stage { loading, looking, matching, placing, done, failed }

/// Mendaftarkan wajah, atau absen. Keduanya lewat pemeriksaan yang sama.
class FaceScreen extends StatefulWidget {
  const FaceScreen({super.key, required this.simulate, this.testEngine});
  final bool simulate;
  final FaceEngine? testEngine;

  static Route<void> route({required bool simulate}) => PageRouteBuilder(
    transitionDuration: const Duration(milliseconds: 620),
    reverseTransitionDuration: const Duration(milliseconds: 420),
    pageBuilder: (_, _, _) => FaceScreen(simulate: simulate),
    transitionsBuilder: (_, a, _, child) {
      final t = CurvedAnimation(parent: a, curve: Curves.easeOutCubic, reverseCurve: Curves.easeInCubic);
      return FadeTransition(
        opacity: t,
        child: ScaleTransition(scale: Tween(begin: 1.08, end: 1.0).animate(t), child: child),
      );
    },
  );

  @override
  State<FaceScreen> createState() => _FaceScreenState();
}

class _FaceScreenState extends State<FaceScreen> with TickerProviderStateMixin {
  late FaceEngine _engine;
  Liveness _live = Liveness();
  _Stage _stage = _Stage.loading;
  String _error = '';
  bool _needSettings = false, _enrolling = false, _justEnrolled = false;
  int _run = 0;
  PlaceCheck? _place;
  Attendance? _result;

  late final _burst = AnimationController(vsync: this, duration: const Duration(milliseconds: 1500));
  late final _shake = AnimationController(vsync: this, duration: const Duration(milliseconds: 460));

  AppState get _app => context.readApp;
  Color get _strong => _part.dark ? Brand.gold : Brand.deep;
  Color get _onStrong => _part.dark ? Brand.deep : Colors.white;
  Color get _quiet => _part.dark ? const Color(0x33FFFFFF) : const Color(0x80FFFFFF);
  DayPart get _part => DayPart.of(_app.now);

  @override
  void initState() {
    super.initState();
    _engine = _make();
    WidgetsBinding.instance.addPostFrameCallback((_) => _begin());
  }

  FaceEngine _make() => widget.testEngine ?? (widget.simulate ? SimFaceEngine(() => _live) : FaceEngine.camera());

  @override
  void dispose() {
    _run++;
    unawaited(_engine.dispose());
    _burst.dispose();
    _shake.dispose();
    super.dispose();
  }

  final _clock = Stopwatch()..start();

  bool _gone(int run) => !mounted || run != _run;

  Future<void> _begin() async {
    final run = ++_run;
    _enrolling = !_app.hasFace(_engine.key);
    setState(() => _stage = _Stage.loading);
    try {
      await _engine.start();
    } on CameraTrouble catch (e) {
      if (!_gone(run)) _fail(e.message, settings: e == CameraTrouble.denied);
      return;
    }
    if (!_gone(run)) await _look(run);
  }

  Future<void> _look(int run) async {
    _live = Liveness(knowsSide: _engine.knowsSide);
    setState(() => _stage = _Stage.looking);
    var moved = _clock.elapsed, step = _live.step;
    while (_live.step != LiveStep.selesai) {
      final r = await _engine.read();
      if (_gone(run)) return;
      if (r == null) {
        await Future<void>.delayed(const Duration(milliseconds: 40));
        continue;
      }
      setState(() => _live.feed(r));
      if (_live.step != step || r.count != 1) {
        step = _live.step;
        moved = _clock.elapsed;
      } else if (_live.wanted != 0 && _clock.elapsed - moved > const Duration(seconds: 25)) {
        _fail(
          'Tolehannya belum terlihat. Foto memang tidak bisa dipakai absen. Kalau ini kamu, coba lagi sambil menoleh pelan.',
        );
        return;
      }
      await Future<void>.delayed(const Duration(milliseconds: 60));
      if (_gone(run)) return;
    }
    try {
      setState(() => _stage = _Stage.matching);
      final face = await _engine.describe();
      if (_gone(run)) return;
      if (_enrolling) {
        await _app.enroll(_engine.key, face);
        if (_gone(run)) return;
        _justEnrolled = true;
        _finish();
        return;
      }
      setState(() => _stage = _Stage.placing);
      final place = await _app.checkPlace();
      if (!mounted || _gone(run)) return;
      setState(() => _place = place);
      await Future<void>.delayed(context.ms(1100));
      if (_gone(run)) return;
      _result = await _app.clockNow(_engine.key, _engine.threshold, face, place);
      if (!_gone(run)) _finish();
    } on Failure catch (e) {
      if (!_gone(run)) _fail(e.message);
    }
  }

  void _finish() {
    setState(() => _stage = _Stage.done);
    if (!context.calm) _burst.forward(from: 0);
  }

  void _fail(String m, {bool settings = false}) {
    setState(() {
      _stage = _Stage.failed;
      _error = m;
      _needSettings = settings;
    });
    if (!context.calm) _shake.forward(from: 0);
  }

  void _again() {
    _place = null;
    if (_live.step == LiveStep.cari && _error.isNotEmpty && _stage == _Stage.failed) {
      // kameranya belum pernah menyala, jadi mulai dengan mesin baru
      unawaited(_engine.dispose());
      setState(() => _engine = _make());
      WidgetsBinding.instance.addPostFrameCallback((_) => _begin());
    } else {
      _look(++_run);
    }
  }

  /// Setelah wajahnya terdaftar, bisa langsung absen tanpa menutup layar.
  void _continue() {
    _justEnrolled = false;
    _enrolling = false;
    _look(++_run);
  }

  String get _title => switch (_stage) {
    _Stage.loading => 'Menyiapkan kamera',
    _Stage.looking => _live.hint,
    _Stage.matching => _enrolling ? 'Menyimpan ciri wajahmu' : 'Mencocokkan wajahmu',
    _Stage.placing =>
      _place == null
          ? 'Mencari lokasimu'
          : (_place!.inside ? '${metres(_place!.distance)} dari ${_place!.office.name}' : 'Kamu di luar area'),
    _Stage.done =>
      _justEnrolled
          ? 'Wajahmu terdaftar'
          : '${_result!.type == ClockType.masuk ? 'Masuk' : 'Pulang'} jam ${clock(_result!.time)}',
    _Stage.failed => 'Belum berhasil',
  };

  String get _sub => switch (_stage) {
    _Stage.loading => 'Pertama kali agak lama, karena pembaca wajahnya diambil dulu.',
    _Stage.looking =>
      _enrolling
          ? 'Mendaftarkan wajah. Hanya angka cirinya yang disimpan, bukan fotonya.'
          : 'Supaya foto tidak bisa dipakai absen.',
    _Stage.matching => 'Tetap lihat ke depan',
    _Stage.placing => 'Memastikan kamu di tempat kerja',
    _Stage.done =>
      _justEnrolled
          ? 'Mulai sekarang absen cukup dengan melihat kamera.'
          : (_result!.type == ClockType.masuk
                ? 'Selamat bekerja, ${_app.profile!.name}.'
                : 'Selamat istirahat, ${_app.profile!.name}.'),
    _Stage.failed => _error,
  };

  double get _progress => switch (_stage) {
    _Stage.loading || _Stage.failed => 0,
    _Stage.looking => _live.progress * .86 + .02,
    _Stage.matching => .92,
    _ => 1,
  };

  @override
  Widget build(BuildContext context) {
    final s = MediaQuery.sizeOf(context), side = s.width > s.height * 1.25;
    final h = side ? min(s.height * .8, 560.0) : min(s.height * .54, s.width * 1.12);
    final oval = _oval(h.clamp(190, 620));
    final text = _text(side);
    return Scaffold(
      body: Backdrop(
        part: _part,
        still: true,
        child: SafeArea(
          child: Stack(
            children: [
              Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                  child: side
                      ? Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            oval,
                            SizedBox(width: s.width * .06),
                            Flexible(
                              child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 420), child: text),
                            ),
                          ],
                        )
                      : Column(children: [oval, const SizedBox(height: 26), text]),
                ),
              ),
              Positioned(
                left: 12,
                top: 8,
                child: IconButton(
                  tooltip: 'Tutup',
                  onPressed: () => Navigator.maybePop(context),
                  icon: Icon(Icons.close_rounded, color: _part.ink, size: 30),
                ),
              ),
              if (widget.simulate)
                Positioned(
                  right: 20,
                  top: 20,
                  child: Text('Simulasi', style: ui(15.5, w: 600, color: _part.soft)),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _oval(double h) {
    final w = h * .82, bad = _stage == _Stage.failed, place = _stage == _Stage.placing;
    return AnimatedBuilder(
      animation: Listenable.merge([_shake, _burst]),
      builder: (_, child) => Transform.translate(
        offset: Offset(sin(_shake.value * pi * 5) * 13 * (1 - _shake.value), 0),
        child: CustomPaint(foregroundPainter: Burst(_burst.value), child: child),
      ),
      child: AnimatedSwitcher(
        duration: context.ms(700),
        switchInCurve: Curves.easeOutCubic,
        transitionBuilder: (c, a) => FadeTransition(
          opacity: a,
          child: ScaleTransition(scale: Tween(begin: .6, end: 1.0).animate(a), child: c),
        ),
        child: _stage == _Stage.done && !_justEnrolled
            ? SizedBox(
                key: const ValueKey('kantor'),
                width: h,
                height: h,
                child: OfficeGlobe(
                  scene: _result!.type == ClockType.masuk ? OfficeScene.kerja : OfficeScene.pulang,
                  part: _part,
                  size: h,
                ),
              )
            : _frame(w, h, bad, place),
      ),
    );
  }

  Widget _frame(double w, double h, bool bad, bool place) => SizedBox(
    key: const ValueKey('bingkai'),
    width: w,
    height: h,
    child: TweenAnimationBuilder<double>(
      tween: Tween(end: _progress),
      duration: context.ms(560),
      curve: Curves.easeOutCubic,
      builder: (_, v, child) => CustomPaint(
        foregroundPainter: TickRing(
          value: v,
          length: .075,
          track: bad ? (_part.dark ? Brand.peach : const Color(0xFFC2410C)) : _part.track,
          colors: _part.glow,
          star: v > .02 && v < 1,
        ),
        child: child,
      ),
      child: Padding(
        padding: EdgeInsets.all(w * .1),
        child: ClipOval(
          child: Stack(
            fit: StackFit.expand,
            children: [
              const ColoredBox(color: Color(0xFF0A2730)),
              _engine.preview(),
              if (_stage == _Stage.looking || _stage == _Stage.matching)
                IgnorePointer(child: ScanMesh(fast: _stage == _Stage.matching)),
              // arah tolehan
              for (final d in [1, -1])
                Align(
                  alignment: Alignment(-d * .86, 0),
                  child: IgnorePointer(
                    child: AnimatedOpacity(
                      opacity: _stage == _Stage.looking && _live.knowsSide && _live.wanted == d ? 1 : 0,
                      duration: context.ms(260),
                      child: _Arrow(left: d == 1),
                    ),
                  ),
                ),
              IgnorePointer(
                ignoring: !place && _stage != _Stage.done,
                child: AnimatedOpacity(
                  opacity: place || _stage == _Stage.done || _stage == _Stage.loading ? 1 : 0,
                  duration: context.ms(420),
                  child: ColoredBox(
                    color: Brand.deep,
                    child: _stage == _Stage.loading
                        ? const Center(child: CircularProgressIndicator(color: Brand.gold))
                        : _stage == _Stage.done
                        ? _Check(key: ValueKey(_justEnrolled))
                        : _app.office == null
                        ? null
                        : Radar(office: _app.office!, dark: true, at: _place == null ? null : _offset(_place!)),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );

  static (double, double) _offset(PlaceCheck p) =>
      ((p.fix.lng - p.office.lng) * 111320 * cos(p.office.lat * pi / 180), (p.fix.lat - p.office.lat) * 111320);

  Widget _text(bool side) {
    final al = side ? CrossAxisAlignment.start : CrossAxisAlignment.center,
        ta = side ? TextAlign.left : TextAlign.center;
    return Column(
      crossAxisAlignment: al,
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          liveRegion: true,
          child: AnimatedSwitcher(
            duration: context.ms(300),
            transitionBuilder: (c, a) => FadeTransition(
              opacity: a,
              child: SlideTransition(
                position: Tween(begin: const Offset(0, .25), end: Offset.zero).animate(a),
                child: c,
              ),
            ),
            child: Text(
              _title,
              key: ValueKey(_title),
              textAlign: ta,
              style: ui(side ? 40 : 32, w: 640, color: _part.ink, h: 1.1, ls: -.8),
            ),
          ),
        ),
        const SizedBox(height: 10),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 380, minHeight: 52),
          child: Text(
            _sub,
            textAlign: ta,
            style: ui(17, w: 460, color: _part.soft, h: 1.45),
          ),
        ),
        const SizedBox(height: 14),
        AnimatedSwitcher(
          duration: context.ms(300),
          child: Wrap(
            key: ValueKey((_stage, _justEnrolled)),
            spacing: 10,
            runSpacing: 10,
            alignment: side ? WrapAlignment.start : WrapAlignment.center,
            children: [
              if (_stage == _Stage.failed) ...[
                PillButton('Coba lagi', _again, color: _strong, ink: _onStrong),
                if (_needSettings)
                  PillButton('Buka izin', () => Geolocator.openAppSettings(), color: _quiet, ink: _part.ink),
                if (_app.isDemo && !widget.simulate)
                  PillButton(
                    'Pakai simulasi',
                    () => Navigator.of(context).pushReplacement(FaceScreen.route(simulate: true)),
                    color: _quiet,
                    ink: _part.ink,
                  ),
              ],
              if (_stage == _Stage.done) ...[
                if (_justEnrolled && _app.next != null)
                  PillButton(
                    'Absen ${_app.next!.label.toLowerCase()} sekarang',
                    _continue,
                    color: _strong,
                    ink: _onStrong,
                  ),
                PillButton(
                  'Selesai',
                  () => Navigator.maybePop(context),
                  color: _justEnrolled && _app.next != null ? _quiet : _strong,
                  ink: _justEnrolled && _app.next != null ? _part.ink : _onStrong,
                ),
              ],
              if (_stage != _Stage.failed && _stage != _Stage.done) const SizedBox(height: 54),
            ],
          ),
        ),
      ],
    );
  }
}

class _Arrow extends StatefulWidget {
  const _Arrow({required this.left});
  final bool left;

  @override
  State<_Arrow> createState() => _ArrowState();
}

class _ArrowState extends State<_Arrow> with SingleTickerProviderStateMixin {
  late final _t = AnimationController(vsync: this, duration: const Duration(milliseconds: 780));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!context.calm && !_t.isAnimating) _t.repeat(reverse: true);
  }

  @override
  void dispose() {
    _t.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _t,
    builder: (_, child) => Transform.translate(
      offset: Offset((widget.left ? -9 : 9) * Curves.easeInOut.transform(_t.value), 0),
      child: child,
    ),
    child: Glass(
      radius: 40,
      child: SizedBox.square(
        dimension: 62,
        child: Icon(
          widget.left ? Icons.arrow_back_rounded : Icons.arrow_forward_rounded,
          color: Colors.white,
          size: 34,
        ),
      ),
    ),
  );
}

class _Check extends StatelessWidget {
  const _Check({super.key});

  @override
  Widget build(BuildContext context) => Center(
    child: TweenAnimationBuilder<double>(
      tween: Tween(begin: context.calm ? 1 : 0, end: 1),
      duration: context.ms(760),
      curve: Curves.easeOutCubic,
      builder: (_, t, _) => CustomPaint(size: const Size.square(132), painter: _CheckPainter(t)),
    ),
  );
}

class _CheckPainter extends CustomPainter {
  const _CheckPainter(this.t);
  final double t;

  @override
  void paint(Canvas canvas, Size s) {
    canvas.drawPath(
      sparkle(s.center(Offset.zero), s.width * .72 * Curves.easeOutBack.transform(t), .42),
      Paint()..color = Brand.mint,
    );
    final p = Path()
      ..moveTo(s.width * .3, s.height * .52)
      ..lineTo(s.width * .45, s.height * .66)
      ..lineTo(s.width * .71, s.height * .37);
    final m = p.computeMetrics().first;
    canvas.drawPath(
      m.extractPath(0, m.length * ((t - .3) / .7).clamp(0, 1)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = s.width * .085
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = Brand.deep,
    );
  }

  @override
  bool shouldRepaint(_CheckPainter old) => old.t != t;
}
