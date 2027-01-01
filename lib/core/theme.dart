import 'package:flutter/material.dart';

import 'perangkat.dart';

/// Warna dari logo Hadirin.
abstract final class Brand {
  static const deep = Color(0xFF0C2F39), teal = Color(0xFF1B5160), aqua = Color(0xFF6FC3D0);
  static const mint = Color(0xFF7FD6AF), gold = Color(0xFFF8CB6B), peach = Color(0xFFF7A87A);
}

class Palette extends ThemeExtension<Palette> {
  const Palette(
    this.paper,
    this.card,
    this.ink,
    this.soft,
    this.line,
    this.accent,
    this.onAccent,
    this.good,
    this.warn,
  );

  final Color paper, card, ink, soft, line, accent, onAccent, good, warn;

  static const light = Palette(
    Color(0xFFFFFFFF),
    Color(0xFFEFF6F6),
    Color(0xFF0F333E),
    Color(0xFF4D6A73),
    Color(0x1F0F333E), //
    Color(0xFF17596A),
    Color(0xFFFFFFFF),
    Color(0xFF137A52),
    Color(0xFFB0441D),
  );
  static const dark = Palette(
    Color(0xFF0B262E),
    Color(0xFF133640),
    Color(0xFFECF6F6),
    Color(0xFFA3C0C6),
    Color(0x26ECF6F6), //
    Color(0xFF8FDCE6),
    Color(0xFF0B262E),
    Color(0xFF7FD6AF),
    Color(0xFFFFB391),
  );

  @override
  Palette copyWith() => this;

  @override
  Palette lerp(Palette? o, double t) {
    if (o == null) return this;
    Color m(Color a, Color b) => Color.lerp(a, b, t)!;
    return Palette(
      m(paper, o.paper),
      m(card, o.card),
      m(ink, o.ink),
      m(soft, o.soft),
      m(line, o.line), //
      m(accent, o.accent),
      m(onAccent, o.onAccent),
      m(good, o.good),
      m(warn, o.warn),
    );
  }
}

extension PaletteOf on BuildContext {
  Palette get c => Theme.of(this).extension<Palette>()!;
  bool get calm => MediaQuery.of(this).disableAnimations;

  /// Gerakan hiasan yang tidak pernah berhenti: awan, mengambang, kilau.
  bool get hiasan => !calm && !lemah.value;
  Duration ms(int n) => Duration(milliseconds: calm ? 1 : n);
}

TextStyle ui(double size, {double w = 420, Color? color, double? h, double ls = 0}) => TextStyle(
  fontFamily: 'Outfit',
  fontSize: size,
  color: color,
  height: h,
  letterSpacing: ls,
  fontVariations: [FontVariation('wght', w)],
);

const tabular = [FontFeature.tabularFigures()];

ThemeData buildTheme(Brightness b) {
  final p = b == Brightness.dark ? Palette.dark : Palette.light;
  return ThemeData(
    brightness: b,
    fontFamily: 'Outfit',
    scaffoldBackgroundColor: p.paper,
    colorScheme: ColorScheme.fromSeed(
      seedColor: Brand.teal,
      brightness: b,
    ).copyWith(surface: p.paper, primary: p.accent, onPrimary: p.onAccent, onSurface: p.ink),
    splashFactory: InkSparkle.splashFactory,
    extensions: [p],
    tooltipTheme: TooltipThemeData(textStyle: ui(13, color: p.paper, w: 520)),
  );
}
