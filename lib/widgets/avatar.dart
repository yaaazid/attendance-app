import 'package:flutter/material.dart';

import '../core/sky.dart';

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
        // selalu memenuhi bingkainya, berapa pun ukurannya
        width: double.infinity,
        height: double.infinity,
        fit: BoxFit.cover,
        alignment: Alignment.bottomCenter,
        gaplessPlayback: true,
        filterQuality: FilterQuality.medium,
      ),
    );
  }
}

/// Foto profil bulat: wajahnya didekatkan, latarnya mengikuti suasana hari.
class ProfilePhoto extends StatelessWidget {
  const ProfilePhoto({super.key, required this.part, this.size = 56});
  final DayPart part;
  final double size;

  @override
  Widget build(BuildContext context) {
    final back = switch (part) {
      DayPart.pagi => const [Color(0xFFFFE3B8), Color(0xFFF7A98A)],
      DayPart.siang => const [Color(0xFFFFE9A9), Color(0xFFF8BE5C)],
      DayPart.sore => const [Color(0xFFFFF0CC), Color(0xFFF6C46A)],
      DayPart.malam => const [Color(0xFF7CC9D4), Color(0xFF2B6E80)],
    };
    return Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(size * .055),
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white,
        boxShadow: [BoxShadow(color: Color(0x33052028), blurRadius: 16, offset: Offset(0, 6))],
      ),
      child: ClipOval(
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: back),
          ),
          child: Transform.scale(
            scale: 1.13,
            alignment: const Alignment(0, -.5),
            child: Image.asset(
              Avatar3D.asset(7),
              fit: BoxFit.cover,
              alignment: const Alignment(0, -.15),
              filterQuality: FilterQuality.medium,
              excludeFromSemantics: true,
            ),
          ),
        ),
      ),
    );
  }
}
