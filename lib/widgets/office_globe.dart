import 'package:flutter/material.dart';

import '../core/perangkat.dart';
import '../core/sky.dart';
import '../core/theme.dart';

/// Kantor mini 3D. Mengambang pelan, miring mengikuti jari atau tetikus,
/// dan berganti gambar saat keadaannya berubah.
class OfficeGlobe extends StatefulWidget {
  const OfficeGlobe({super.key, required this.scene, required this.part, required this.size});
  final OfficeScene scene;
  final DayPart part;
  final double size;

  @override
  State<OfficeGlobe> createState() => _OfficeGlobeState();
}

class _OfficeGlobeState extends State<OfficeGlobe> with SingleTickerProviderStateMixin {
  late final _t = AnimationController(vsync: this, duration: const Duration(milliseconds: 5200));
  Offset _tilt = Offset.zero;

  void _atur() {
    if (!mounted) return;
    if (!context.hiasan) {
      _t.value = .5;
    } else if (!_t.isAnimating) {
      _t.repeat(reverse: true);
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
    _atur();
    // keadaan berikutnya disiapkan supaya pergantiannya tidak berkedip
    for (final s in OfficeScene.values) {
      precacheImage(AssetImage(officeImage(s, widget.part)), context, onError: (_, _) {});
    }
  }

  @override
  void dispose() {
    lemah.removeListener(_atur);
    _t.dispose();
    super.dispose();
  }

  void _lean(Offset p) => setState(
    () => _tilt = Offset(((p.dx / widget.size - .5) * 2).clamp(-1, 1), ((p.dy / widget.size - .5) * 2).clamp(-1, 1)),
  );

  @override
  Widget build(BuildContext context) => MouseRegion(
    onHover: (e) => _lean(e.localPosition),
    onExit: (_) => setState(() => _tilt = Offset.zero),
    child: Listener(
      onPointerMove: (e) => _lean(e.localPosition),
      onPointerUp: (_) => setState(() => _tilt = Offset.zero),
      child: TweenAnimationBuilder<Offset>(
        tween: Tween(end: context.calm ? Offset.zero : _tilt),
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeOutCubic,
        builder: (_, v, child) => Transform(
          alignment: Alignment.center,
          transform: Matrix4.identity()
            ..setEntry(3, 2, .0011)
            ..rotateY(v.dx * .2)
            ..rotateX(-v.dy * .13),
          child: child,
        ),
        child: AnimatedBuilder(
          animation: _t,
          builder: (_, child) => Transform.translate(
            offset: Offset(0, (Curves.easeInOut.transform(_t.value) - .5) * widget.size * .034),
            child: child,
          ),
          child: SizedBox.square(
            dimension: widget.size,
            child: AnimatedSwitcher(
              duration: context.ms(900),
              switchInCurve: Curves.easeOutCubic,
              transitionBuilder: (c, a) => FadeTransition(
                opacity: a,
                child: ScaleTransition(scale: Tween(begin: .93, end: 1.0).animate(a), child: c),
              ),
              child: Image.asset(
                officeImage(widget.scene, widget.part),
                key: ValueKey((widget.scene, widget.part)),
                width: widget.size,
                height: widget.size,
                filterQuality: FilterQuality.medium,
                semanticLabel: switch (widget.scene) {
                  OfficeScene.datang => 'Kantor kecil, karyawannya sedang berjalan masuk',
                  OfficeScene.kerja => 'Kantor kecil dengan lampu menyala, karyawannya bekerja di meja',
                  OfficeScene.pulang => 'Kantor kecil, karyawannya melambai pulang',
                },
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
