import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/perangkat.dart';
import '../core/theme.dart';

/// Geser gagangnya sampai ujung untuk menjalankan. Mengetuknya juga bisa.
class SlideAction extends StatefulWidget {
  const SlideAction({
    super.key,
    required this.label,
    required this.onDone,
    this.icon = Icons.face_rounded,
    this.dark = false,
  });
  final String label;
  final VoidCallback onDone;
  final IconData icon;
  final bool dark;

  @override
  State<SlideAction> createState() => _SlideActionState();
}

class _SlideActionState extends State<SlideAction> with TickerProviderStateMixin {
  late final _x = AnimationController(vsync: this, duration: const Duration(milliseconds: 420));
  late final _hint = AnimationController(vsync: this, duration: const Duration(milliseconds: 2600));
  static const _h = 72.0, _knob = 60.0;
  bool _far = false;

  void _atur() {
    if (!mounted) return;
    if (!context.hiasan) {
      _hint.value = 0;
    } else if (!_hint.isAnimating) {
      _hint.repeat();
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
  }

  @override
  void dispose() {
    lemah.removeListener(_atur);
    _x.dispose();
    _hint.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    if (context.calm) return widget.onDone();
    await _x.animateTo(1, curve: Curves.easeOutCubic);
    HapticFeedback.mediumImpact();
    if (!mounted) return;
    widget.onDone();
    await Future<void>.delayed(const Duration(milliseconds: 500));
    if (mounted) _x.animateBack(0, curve: Curves.easeOutCubic);
  }

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: widget.label,
    onTap: widget.onDone,
    excludeSemantics: true,
    child: LayoutBuilder(
      builder: (_, box) {
        final run = box.maxWidth - _knob - 12;
        void drag(DragUpdateDetails e) {
          _x.value += e.delta.dx / run;
          final far = _x.value > .82;
          if (far != _far) HapticFeedback.selectionClick();
          _far = far;
        }

        void drop([DragEndDetails? _]) => _x.value > .82 ? _finish() : _x.animateBack(0, curve: Curves.elasticOut);
        return GestureDetector(
          onTap: _finish,
          onHorizontalDragUpdate: drag,
          onHorizontalDragEnd: drop,
          onHorizontalDragCancel: drop,
          child: MouseRegion(
            cursor: SystemMouseCursors.click,
            child: AnimatedBuilder(
              animation: Listenable.merge([_x, _hint]),
              builder: (_, _) {
                final v = _x.value.clamp(0.0, 1.0), g = _hint.value;
                return Container(
                  height: _h,
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    color: widget.dark ? Brand.gold : Brand.deep,
                    borderRadius: BorderRadius.circular(99),
                    boxShadow: const [BoxShadow(color: Color(0x40052028), blurRadius: 30, offset: Offset(0, 14))],
                  ),
                  child: Stack(
                    children: [
                      Positioned(
                        left: 0,
                        top: 0,
                        bottom: 0,
                        width: _knob + 12 + run * v,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(99),
                            color: (widget.dark ? Colors.white : Brand.mint).withValues(alpha: .28 + .5 * v),
                          ),
                        ),
                      ),
                      Center(
                        child: Padding(
                          padding: const EdgeInsets.only(left: _knob),
                          child: Opacity(
                            opacity: 1 - v,
                            child: ShaderMask(
                              blendMode: BlendMode.srcIn,
                              shaderCallback: (r) {
                                final base = widget.dark ? Brand.deep : Colors.white;
                                return LinearGradient(
                                  begin: Alignment(-2.4 + g * 4.8, 0),
                                  end: Alignment(-1.2 + g * 4.8, 0),
                                  colors: [base, base.withValues(alpha: .5), base],
                                ).createShader(r);
                              },
                              child: Text(widget.label, maxLines: 1, style: ui(18.5, w: 600, color: Colors.white)),
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        left: 6 + run * v,
                        top: 6,
                        child: Container(
                          width: _knob,
                          height: _knob,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: widget.dark ? Brand.deep : Brand.gold,
                            boxShadow: const [
                              BoxShadow(color: Color(0x55000000), blurRadius: 14, offset: Offset(0, 5)),
                            ],
                          ),
                          child: Icon(
                            v > .82 ? Icons.check_rounded : widget.icon,
                            size: 32,
                            color: widget.dark ? Brand.gold : Brand.deep,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        );
      },
    ),
  );
}
