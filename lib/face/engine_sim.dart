import 'dart:math';

import 'package:flutter/material.dart';

import '../widgets/avatar.dart';

import 'engine.dart';
import 'liveness.dart';

/// Wajah gambar yang mengikuti petunjuk sendiri, untuk mencoba tanpa kamera.
class SimFaceEngine implements FaceEngine {
  SimFaceEngine(this.live, {this.instant = false});

  /// Dibaca untuk tahu arah mana yang sedang diminta.
  final Liveness Function() live;
  final bool instant;

  final turn = ValueNotifier<double>(0);
  DateTime? _began;

  @override
  String get key => 'simulasi';
  @override
  double get threshold => .5;
  @override
  bool get knowsSide => true;

  @override
  Future<void> start() async {
    if (!instant) await Future<void>.delayed(const Duration(milliseconds: 500));
    _began = DateTime.now();
  }

  @override
  Widget preview() => ValueListenableBuilder(
    valueListenable: turn,
    builder: (_, t, _) => TweenAnimationBuilder(
      tween: Tween<double>(end: t),
      duration: const Duration(milliseconds: 420),
      curve: Curves.easeInOutCubic,
      builder: (_, v, _) => Avatar3D(turn: v / .62),
    ),
  );

  @override
  Future<FaceReading?> read() async {
    if (!instant) {
      if (DateTime.now().difference(_began!) < const Duration(milliseconds: 700)) return const FaceReading();
      await Future<void>.delayed(const Duration(milliseconds: 230));
    }
    final to = live().wanted * .62;
    turn.value = instant ? to : turn.value + (to - turn.value).clamp(-.32, .32);
    return FaceReading(count: 1, height: .45, turn: turn.value);
  }

  @override
  Future<List<double>> describe() async => List.generate(128, (i) => sin(i * .7) / 8);

  @override
  Future<void> dispose() async => turn.dispose();
}
