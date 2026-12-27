import 'dart:io';
import 'dart:math';

import 'package:camera/camera.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_ml_model_downloader/firebase_ml_model_downloader.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:image/image.dart' as img;
import 'package:tflite_flutter/tflite_flutter.dart';

import '../firebase_options.dart';
import 'engine.dart';
import 'liveness.dart';

/// Android dan iOS: ML Kit untuk mencari wajah, MobileFaceNet untuk cirinya.
class CameraFaceEngine implements FaceEngine {
  CameraController? _cam;
  Interpreter? _net;
  final _detector = FaceDetector(options: FaceDetectorOptions(performanceMode: FaceDetectorMode.fast, minFaceSize: .2));
  CameraImage? _frame;
  bool _busy = false;

  static const _size = 112;

  @override
  String get key => 'ponsel';

  /// Sama dengan versi lama, supaya wajah yang sudah terdaftar tetap dikenali.
  @override
  double get threshold => 1;
  @override
  bool get knowsSide => false;

  @override
  Future<void> start() async {
    try {
      final all = await availableCameras();
      final front = all.firstWhere((c) => c.lensDirection == CameraLensDirection.front, orElse: () => all.first);
      final cam = CameraController(
        front,
        ResolutionPreset.high,
        enableAudio: false,
        imageFormatGroup: Platform.isAndroid ? ImageFormatGroup.nv21 : ImageFormatGroup.bgra8888,
      );
      await cam.initialize();
      _cam = cam;
      await cam.startImageStream((f) => _frame = f);
    } on CameraException catch (e) {
      throw e.code.contains('AccessDenied') || e.code.contains('Restricted')
          ? CameraTrouble.denied
          : CameraTrouble.missing;
    } on StateError {
      throw CameraTrouble.missing;
    }
    try {
      if (Firebase.apps.isEmpty) await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
      final m = await FirebaseModelDownloader.instance.getModel(
        'mobilefacenet',
        FirebaseModelDownloadType.localModelUpdateInBackground,
      );
      _net = Interpreter.fromFile(m.file);
    } catch (_) {
      throw CameraTrouble.engine;
    }
  }

  @override
  Widget preview() {
    final c = _cam;
    if (c == null || !c.value.isInitialized) return const SizedBox.shrink();
    final s = c.value.previewSize!;
    return FittedBox(
      fit: BoxFit.cover,
      child: SizedBox(width: min(s.width, s.height), height: max(s.width, s.height), child: CameraPreview(c)),
    );
  }

  @override
  Future<FaceReading?> read() async {
    final f = _frame, c = _cam;
    if (_busy || f == null || c == null) return null;
    _busy = true;
    try {
      final rotation =
          InputImageRotationValue.fromRawValue(c.description.sensorOrientation) ?? InputImageRotation.rotation270deg;
      final faces = await _detector.processImage(
        InputImage.fromBytes(
          bytes: f.planes.first.bytes,
          metadata: InputImageMetadata(
            size: Size(f.width.toDouble(), f.height.toDouble()),
            rotation: rotation,
            format: Platform.isAndroid ? InputImageFormat.nv21 : InputImageFormat.bgra8888,
            bytesPerRow: f.planes.first.bytesPerRow,
          ),
        ),
      );
      if (faces.isEmpty) return const FaceReading();
      // di iOS bingkainya sudah tegak, di Android masih miring mengikuti sensor
      final flip = Platform.isAndroid && c.description.sensorOrientation % 180 != 0;
      final w = flip ? f.height : f.width, h = flip ? f.width : f.height;
      final big = _biggest(faces), b = big.boundingBox;
      double area(Face x) => x.boundingBox.width * x.boundingBox.height;
      return FaceReading(
        count: faces.where((x) => area(x) > area(big) * .25).length,
        x: b.center.dx / w,
        y: b.center.dy / h,
        height: b.height / h,
        turn: ((big.headEulerAngleY ?? 0) / 40).clamp(-1, 1),
      );
    } finally {
      _busy = false;
    }
  }

  static Face _biggest(List<Face> l) => l.reduce(
    (a, b) => a.boundingBox.height * a.boundingBox.width >= b.boundingBox.height * b.boundingBox.width ? a : b,
  );

  @override
  Future<List<double>> describe() async {
    final c = _cam!, net = _net;
    if (net == null) return const [];
    if (c.value.isStreamingImages) await c.stopImageStream();
    File? file;
    try {
      file = File((await c.takePicture()).path);
      final faces = await _detector.processImage(InputImage.fromFilePath(file.path));
      if (faces.isEmpty) return const [];
      final b = _biggest(faces).boundingBox;
      final input = await compute(_prepare, (await file.readAsBytes(), b.left, b.top, b.width, b.height));
      if (input == null) return const [];
      final out = [List.filled(192, 0.0)];
      net.run(input.reshape([1, _size, _size, 3]), out);
      return out.first;
    } finally {
      // fotonya cuma dipakai sebentar untuk dihitung
      await file?.delete().catchError((_) => file!);
      if (c.value.isInitialized && !c.value.isStreamingImages) await c.startImageStream((f) => _frame = f);
    }
  }

  static Float32List? _prepare((Uint8List, double, double, double, double) a) {
    final raw = img.decodeImage(a.$1);
    if (raw == null) return null;
    final pic = img.bakeOrientation(raw);
    final x = a.$2.floor().clamp(0, pic.width - 2), y = a.$3.floor().clamp(0, pic.height - 2);
    final face = img.copyResize(
      img.copyCrop(
        pic,
        x: x,
        y: y,
        width: a.$4.ceil().clamp(1, pic.width - x),
        height: a.$5.ceil().clamp(1, pic.height - y),
      ),
      width: _size,
      height: _size,
    );
    final out = Float32List(_size * _size * 3);
    var i = 0;
    for (final p in face) {
      for (final v in [p.r, p.g, p.b]) {
        out[i++] = (v - 127.5) / 128;
      }
    }
    return out;
  }

  @override
  Future<void> dispose() async {
    final c = _cam;
    _cam = null;
    if (c != null) {
      if (c.value.isStreamingImages) await c.stopImageStream();
      await c.dispose();
    }
    await _detector.close();
    _net?.close();
  }
}
