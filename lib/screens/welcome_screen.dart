import 'dart:math';

import 'package:flutter/material.dart';

import '../core/perangkat.dart';
import '../core/scope.dart';
import '../core/sky.dart';
import '../core/theme.dart';
import '../data/backend.dart';
import '../widgets/avatar.dart';
import '../widgets/backdrop.dart';
import '../widgets/controls.dart';
import '../widgets/glass.dart';
import '../widgets/office_globe.dart';
import '../widgets/ring.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final part = DayPart.of(context.app.now);
    final buttons = Wrap(
      spacing: 10,
      runSpacing: 10,
      alignment: WrapAlignment.center,
      children: [
        PillButton(
          'Coba tanpa akun',
          () => sheet<void>(context, (_) => const _DemoForm()),
          color: part.dark ? Brand.gold : Brand.deep,
          ink: part.dark ? Brand.deep : Colors.white,
          height: 60,
        ),
        PillButton(
          'Masuk',
          () => sheet<void>(context, (_) => const _AuthForm()),
          color: part.dark ? const Color(0x33FFFFFF) : const Color(0x80FFFFFF),
          ink: part.ink,
          height: 60,
        ),
      ],
    );
    return Scaffold(
      body: Backdrop(
        part: part,
        child: SafeArea(
          child: LayoutBuilder(
            builder: (_, box) {
              final w = box.maxWidth, h = box.maxHeight, side = w > h * 1.15;
              Widget copy(double size, bool left) => Column(
                crossAxisAlignment: left ? CrossAxisAlignment.start : CrossAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  // gambar logonya punya ruang kosong di kiri
                  Transform.translate(
                    offset: Offset(left ? -size * .45 : 0, 0),
                    child: Image.asset(
                      part.dark ? 'assets/icon/brand-dark.png' : 'assets/icon/brand.png',
                      height: size * .95,
                      semanticLabel: 'Hadirin',
                    ),
                  ),
                  SizedBox(height: size * .1),
                  Text(
                    'Absen cukup\npakai wajah',
                    textAlign: left ? TextAlign.left : TextAlign.center,
                    style: ui(size, w: 660, color: part.ink, h: 1, ls: -size * .035),
                  ),
                  SizedBox(height: size * .24),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 420),
                    child: Text(
                      'Lihat ke kamera, toleh sebentar, selesai. Wajahmu dibaca di perangkat ini dan fotonya tidak pernah dikirim.',
                      textAlign: left ? TextAlign.left : TextAlign.center,
                      style: ui(17, w: 440, color: part.soft, h: 1.45),
                    ),
                  ),
                ],
              );
              if (side) {
                final d = min(h * .96, w * .54);
                return Padding(
                  padding: EdgeInsets.only(left: w * .06),
                  child: Row(
                    children: [
                      Expanded(
                        child: SingleChildScrollView(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              copy(min(w * .058, h * .15).clamp(30.0, 96.0), true),
                              SizedBox(height: h * .04),
                              buttons,
                            ],
                          ),
                        ),
                      ),
                      SizedBox(
                        width: d,
                        height: h,
                        child: _Hero(size: d, part: part),
                      ),
                    ],
                  ),
                );
              }
              final size = (w * .125).clamp(40.0, 84.0), d = min(w * 1.04, h * .5);
              return SingleChildScrollView(
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: h),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 14, 20, 22),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        copy(size, false),
                        SizedBox(
                          height: d,
                          child: OverflowBox(
                            maxWidth: w,
                            child: _Hero(size: d, part: part),
                          ),
                        ),
                        buttons,
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

/// Kantor mini dengan wajah yang sedang dipindai di depannya.
class _Hero extends StatefulWidget {
  const _Hero({required this.size, required this.part});
  final double size;
  final DayPart part;

  @override
  State<_Hero> createState() => _HeroState();
}

class _HeroState extends State<_Hero> with SingleTickerProviderStateMixin {
  late final _t = AnimationController(vsync: this, duration: const Duration(milliseconds: 8400));
  static final _turn = TweenSequence<double>([
    for (final (a, b, w) in const [
      (0.0, 0.0, 12.0),
      (0.0, .95, 14.0),
      (.95, .95, 6.0),
      (.95, -.95, 20.0),
      (-.95, -.95, 6.0),
      (-.95, 0.0, 14.0),
      (0.0, 0.0, 28.0),
    ])
      TweenSequenceItem(
        tween: Tween(begin: a, end: b).chain(CurveTween(curve: Curves.easeInOutCubic)),
        weight: w,
      ),
  ]);

  void _atur() {
    if (!mounted) return;
    if (!context.hiasan) {
      _t.value = .86;
    } else if (!_t.isAnimating) {
      _t.repeat();
    }
  }

  @override
  void initState() {
    super.initState();
    lemah.addListener(_atur);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    Avatar3D.warm(context);
    _atur();
  }

  @override
  void dispose() {
    lemah.removeListener(_atur);
    _t.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.size, part = widget.part, face = d * .42;
    return ExcludeSemantics(
      child: AnimatedBuilder(
        animation: _t,
        builder: (_, _) {
          final done = Curves.easeInOut.transform((_t.value / .74).clamp(0, 1)), ok = _t.value > .74;
          return Center(
            child: SizedBox.square(
              dimension: d,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned.fill(
                    child: OfficeGlobe(scene: ok ? OfficeScene.kerja : OfficeScene.datang, part: part, size: d),
                  ),
                  Positioned(
                    left: d * .02,
                    bottom: d * .0,
                    width: face * .84,
                    height: face,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.all(Radius.elliptical(face * .42, face * .5)),
                        color: part.dark ? const Color(0xE60C2F39) : const Color(0xF2FFFFFF),
                        boxShadow: const [BoxShadow(color: Color(0x40052028), blurRadius: 36, offset: Offset(0, 16))],
                      ),
                      child: CustomPaint(
                        foregroundPainter: TickRing(
                          value: done,
                          length: .075,
                          star: done < 1,
                          track: part.track,
                          colors: part.glow,
                        ),
                        child: Padding(
                          padding: EdgeInsets.all(face * .092),
                          child: ClipOval(child: Avatar3D(turn: _turn.transform(_t.value))),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    left: d * .4,
                    bottom: d * .03,
                    child: AnimatedScale(
                      scale: ok ? 1 : 0,
                      alignment: Alignment.centerLeft,
                      duration: context.ms(520),
                      curve: ok ? Curves.elasticOut : Curves.easeIn,
                      child: Glass(
                        radius: 99,
                        tint: const Color(0xB312404C),
                        padding: const EdgeInsets.fromLTRB(9, 8, 18, 8),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const CircleAvatar(
                              radius: 14,
                              backgroundColor: Brand.mint,
                              child: Icon(Icons.check_rounded, size: 20, color: Brand.deep),
                            ),
                            const SizedBox(width: 9),
                            Text('Masuk 07.56', style: ui(17, w: 580, color: Colors.white)),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _DemoForm extends StatefulWidget {
  const _DemoForm();

  @override
  State<_DemoForm> createState() => _DemoFormState();
}

class _DemoFormState extends State<_DemoForm> {
  final _name = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _go() async {
    final app = context.readApp, n = _name.text.trim(), nav = Navigator.of(context);
    nav.pop();
    await app.tryDemo(n.isEmpty ? 'Tamu' : n);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Coba dulu', style: ui(28, w: 640, color: c.ink, ls: -.6)),
        const SizedBox(height: 8),
        Text(
          'Semuanya disimpan di perangkat ini saja. Riwayatnya diisi contoh, dan lokasinya bisa kamu geser sendiri.',
          style: ui(16.5, color: c.soft, h: 1.5),
        ),
        const SizedBox(height: 18),
        TextField(
          controller: _name,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.go,
          onSubmitted: (_) => _go(),
          style: ui(17, w: 480, color: c.ink),
          decoration: field(context, 'Nama panggilanmu'),
        ),
        const SizedBox(height: 14),
        PillButton('Mulai', _go, expand: true),
      ],
    );
  }
}

class _AuthForm extends StatefulWidget {
  const _AuthForm();

  @override
  State<_AuthForm> createState() => _AuthFormState();
}

class _AuthFormState extends State<_AuthForm> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController(), _email = TextEditingController(), _pass = TextEditingController();
  bool _new = false, _busy = false, _show = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _pass.dispose();
    super.dispose();
  }

  Future<void> _go() async {
    if (_busy || !_form.currentState!.validate()) return;
    final app = context.readApp, nav = Navigator.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await (_new ? app.signUp(_name.text, _email.text, _pass.text) : app.signIn(_email.text, _pass.text));
      nav.pop();
    } on Failure catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c, style = ui(17, w: 480, color: c.ink);
    return Form(
      key: _form,
      child: AutofillGroup(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(_new ? 'Buat akun' : 'Masuk', style: ui(28, w: 640, color: c.ink, ls: -.6)),
            const SizedBox(height: 18),
            if (_new) ...[
              TextFormField(
                controller: _name,
                style: style,
                textCapitalization: TextCapitalization.words,
                autofillHints: const [AutofillHints.name],
                decoration: field(context, 'Nama lengkap'),
                validator: (v) => v!.trim().isEmpty ? 'Tulis namamu dulu' : null,
              ),
              const SizedBox(height: 12),
            ],
            TextFormField(
              controller: _email,
              style: style,
              keyboardType: TextInputType.emailAddress,
              autofillHints: const [AutofillHints.email],
              decoration: field(context, 'Email'),
              validator: (v) => RegExp(r'^\S+@\S+\.\S+$').hasMatch(v!.trim()) ? null : 'Tulisan emailnya belum benar',
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _pass,
              style: style,
              obscureText: !_show,
              autofillHints: [_new ? AutofillHints.newPassword : AutofillHints.password],
              onFieldSubmitted: (_) => _go(),
              decoration: field(
                context,
                'Kata sandi',
                suffix: IconButton(
                  tooltip: _show ? 'Sembunyikan' : 'Tampilkan',
                  onPressed: () => setState(() => _show = !_show),
                  icon: Icon(_show ? Icons.visibility_off_rounded : Icons.visibility_rounded, color: c.soft),
                ),
              ),
              validator: (v) => v!.length < 6 ? 'Minimal 6 huruf atau angka' : null,
            ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(top: 14),
                child: Text(_error!, style: ui(16, w: 480, color: c.warn, h: 1.4)),
              ),
            const SizedBox(height: 18),
            PillButton(_new ? 'Buat akun' : 'Masuk', _go, expand: true, busy: _busy),
            const SizedBox(height: 6),
            TextButton(
              onPressed: () => setState(() {
                _new = !_new;
                _error = null;
              }),
              child: Text(
                _new ? 'Sudah punya akun? Masuk' : 'Belum punya akun? Buat dulu',
                style: ui(16, w: 540, color: c.accent),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
