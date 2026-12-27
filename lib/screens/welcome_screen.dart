import 'package:flutter/material.dart';

import '../core/scope.dart';
import '../core/theme.dart';
import '../data/backend.dart';
import '../widgets/backdrop.dart';
import '../widgets/controls.dart';
import '../widgets/ring.dart';
import '../face/engine_sim.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = MediaQuery.sizeOf(context), side = s.width > s.height && (s.width >= 900 || s.height < 520);
    final face = _HeroFace(size: side ? (s.height * .66).clamp(170, 520) : (s.height * .4).clamp(180, 420));
    final copy = Column(
      crossAxisAlignment: side ? CrossAxisAlignment.start : CrossAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        Image.asset('assets/icon/brand-dark.png', height: side ? 62 : 66, semanticLabel: 'Hadirin'),
        SizedBox(height: side ? 18 : 12),
        Text(
          'Absen cukup\npakai wajah',
          textAlign: side ? TextAlign.left : TextAlign.center,
          style: ui((s.shortestSide * .115).clamp(36, 84), w: 640, color: Colors.white, h: 1.02, ls: -1.4),
        ),
        const SizedBox(height: 14),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 400),
          child: Text(
            'Lihat ke kamera, toleh sebentar, selesai. Wajahmu dibaca di perangkat ini dan fotonya tidak pernah dikirim.',
            textAlign: side ? TextAlign.left : TextAlign.center,
            style: ui(17, color: const Color(0xFFD5E9EC), h: 1.5),
          ),
        ),
        const SizedBox(height: 24),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          alignment: side ? WrapAlignment.start : WrapAlignment.center,
          children: [
            PillButton(
              'Coba tanpa akun',
              () => sheet<void>(context, (_) => const _DemoForm()),
              color: Brand.gold,
              ink: Brand.deep,
            ),
            PillButton(
              'Masuk',
              () => sheet<void>(context, (_) => const _AuthForm()),
              color: const Color(0x33FFFFFF),
              ink: Colors.white,
            ),
          ],
        ),
      ],
    );
    return Scaffold(
      body: Backdrop(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
              child: side
                  ? Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Flexible(child: copy),
                        SizedBox(width: s.width * .07),
                        face,
                      ],
                    )
                  : Column(children: [face, const SizedBox(height: 18), copy]),
            ),
          ),
        ),
      ),
    );
  }
}

/// Wajah di dalam cincin, menoleh pelan ke kiri dan kanan.
class _HeroFace extends StatefulWidget {
  const _HeroFace({required this.size});
  final double size;

  @override
  State<_HeroFace> createState() => _HeroFaceState();
}

class _HeroFaceState extends State<_HeroFace> with SingleTickerProviderStateMixin {
  late final _t = AnimationController(vsync: this, duration: const Duration(milliseconds: 7200));
  static final _turn = TweenSequence<double>([
    TweenSequenceItem(tween: ConstantTween(0), weight: 14),
    TweenSequenceItem(tween: Tween(begin: 0.0, end: .7).chain(CurveTween(curve: Curves.easeInOutCubic)), weight: 14),
    TweenSequenceItem(tween: ConstantTween(.7), weight: 8),
    TweenSequenceItem(tween: Tween(begin: .7, end: -.7).chain(CurveTween(curve: Curves.easeInOutCubic)), weight: 20),
    TweenSequenceItem(tween: ConstantTween(-.7), weight: 8),
    TweenSequenceItem(tween: Tween(begin: -.7, end: 0.0).chain(CurveTween(curve: Curves.easeInOutCubic)), weight: 14),
    TweenSequenceItem(tween: ConstantTween(0), weight: 22),
  ]);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (context.calm) {
      _t.value = .9;
    } else if (!_t.isAnimating) {
      _t.repeat();
    }
  }

  @override
  void dispose() {
    _t.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SizedBox(
      width: widget.size * .82,
      height: widget.size,
      child: AnimatedBuilder(
        animation: _t,
        builder: (_, _) {
          final done = Curves.easeInOut.transform((_t.value / .8).clamp(0, 1));
          return CustomPaint(
            foregroundPainter: TickRing(value: done, length: .07, star: done < 1),
            child: Padding(
              padding: EdgeInsets.all(widget.size * .085),
              child: ClipOval(child: CustomPaint(painter: FacePainter(_turn.transform(_t.value)))),
            ),
          );
        },
      ),
    ),
  );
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
