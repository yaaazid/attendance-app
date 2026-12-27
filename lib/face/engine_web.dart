import 'dart:async';
import 'dart:js_interop';

import 'package:flutter/widgets.dart';
import 'package:web/web.dart' as web;

import 'engine.dart';
import 'liveness.dart';

@JS('Wajah')
external _Wajah? get _wajah;

extension type _Wajah._(JSObject _) implements JSObject {
  external JSPromise<JSAny?> mulai(web.HTMLVideoElement v);
  external JSPromise<JSArray<JSNumber>?> baca();
  external JSPromise<JSArray<JSNumber>> sidik();
  external void berhenti();
}

class CameraFaceEngine implements FaceEngine {
  final _video = Completer<web.HTMLVideoElement>();

  @override
  String get key => 'web';
  @override
  double get threshold => .5;
  @override
  bool get knowsSide => true;

  static Future<void> _load() async {
    if (_wajah != null) return;
    final done = Completer<void>(), s = web.HTMLScriptElement()..src = 'wajah/wajah.js';
    s.onload = ((web.Event _) => done.complete()).toJS;
    s.onerror = ((JSAny? _) => done.completeError(CameraTrouble.engine)).toJS;
    web.document.head!.append(s);
    await done.future;
  }

  @override
  Future<void> start() async {
    await _load();
    try {
      await _wajah!.mulai(await _video.future).toDart;
    } catch (e) {
      final m = '$e';
      throw m.contains('ditolak')
          ? CameraTrouble.denied
          : m.contains('tanpa-kamera')
          ? CameraTrouble.missing
          : CameraTrouble.engine;
    }
  }

  @override
  Widget preview() => HtmlElementView.fromTagName(
    tagName: 'video',
    onElementCreated: (e) {
      final v = e as web.HTMLVideoElement;
      v.style
        ..width = '100%'
        ..height = '100%'
        ..objectFit = 'cover'
        ..transform = 'scaleX(-1)'
        ..pointerEvents = 'none';
      v.setAttribute('playsinline', '');
      if (!_video.isCompleted) _video.complete(v);
    },
  );

  @override
  Future<FaceReading?> read() async {
    final a = (await _wajah!.baca().toDart)?.toDart;
    if (a == null) return null;
    double n(int i) => a[i].toDartDouble;
    return FaceReading(count: n(0).toInt(), x: n(1), y: n(2), height: n(3), turn: n(4));
  }

  @override
  Future<List<double>> describe() async => [for (final n in (await _wajah!.sidik().toDart).toDart) n.toDartDouble];

  @override
  Future<void> dispose() async => _wajah?.berhenti();
}
