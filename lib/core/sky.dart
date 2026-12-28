import 'package:flutter/material.dart';

import 'theme.dart';

/// Empat suasana hari. Tiap suasana punya langit, warna tulisan, dan gambar kantornya sendiri.
enum DayPart {
  pagi([Color(0xFF86C5E6), Color(0xFFCBE4F3), Color(0xFFFFD8C2)], Color(0xFF0C2F39), Color(0xFF2F5662)),
  siang([Color(0xFF6CC5DC), Color(0xFFB2E4EA), Color(0xFFE6F8F1)], Color(0xFF0A2C37), Color(0xFF26505D)),
  sore([Color(0xFFF08A5D), Color(0xFFF9B787), Color(0xFFFFE3B5)], Color(0xFF3A1B12), Color(0xFF5C2F20)),
  malam([Color(0xFF07202A), Color(0xFF12404C), Color(0xFF2B6E78)], Color(0xFFFFFFFF), Color(0xFFCDE4E8));

  const DayPart(this.sky, this.ink, this.soft);
  final List<Color> sky;
  final Color ink, soft;

  bool get dark => this == malam;

  /// Garis cincin yang belum menyala, dan warna yang menyala.
  Color get track => ink.withValues(alpha: dark ? .22 : .2);
  List<Color> get glow => dark
      ? const [Brand.gold, Brand.mint, Brand.aqua]
      : switch (this) {
          sore => const [Color(0xFF8A2E14), Color(0xFFA8431C), Color(0xFF6E2A3A)],
          _ => const [Color(0xFF0F6B7E), Color(0xFF12806B), Color(0xFF175A86)],
        };

  static DayPart of(DateTime t) => switch (t.hour) {
    >= 4 && < 10 => pagi,
    >= 10 && < 15 => siang,
    >= 15 && < 18 => sore,
    _ => malam,
  };
}

/// Gambar 3D kantor mini sesuai keadaan dan jamnya.
enum OfficeScene { datang, kerja, pulang }

String officeImage(OfficeScene s, DayPart p) => 'assets/3d/${s.name}_${p.name}.webp';
