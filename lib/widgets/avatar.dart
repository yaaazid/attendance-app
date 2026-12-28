import 'package:flutter/material.dart';

/// Kepala karakter 3D yang dirender dari 17 arah.
class Avatar3D extends StatelessWidget {
  const Avatar3D({super.key, required this.turn, this.background = true});

  /// -1..1, positif berarti menoleh ke kirinya sendiri. Tampil seperti cermin.
  final double turn;
  final bool background;

  static const frames = 17;
  static String asset(int i) => 'assets/3d/kepala_${'$i'.padLeft(2, '0')}.webp';

  static void warm(BuildContext context) {
    for (var i = 0; i < frames; i++) {
      precacheImage(AssetImage(asset(i)), context, onError: (_, _) {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final i = ((1 - turn.clamp(-1.0, 1.0)) / 2 * (frames - 1)).round();
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: background
            ? const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFFAEE3E6), Color(0xFF4FA3B4)],
              )
            : null,
      ),
      child: Image.asset(
        asset(i),
        fit: BoxFit.cover,
        alignment: Alignment.bottomCenter,
        gaplessPlayback: true,
        filterQuality: FilterQuality.medium,
      ),
    );
  }
}
