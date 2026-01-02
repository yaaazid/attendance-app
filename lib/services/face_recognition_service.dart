import 'dart:developer';
import 'dart:io';
import 'dart:math' hide log;
import 'dart:typed_data';

import 'package:firebase_ml_model_downloader/firebase_ml_model_downloader.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:hadirin/core/constant.dart';
import 'package:hadirin/utils/helper.dart';
import 'package:image/image.dart' as img;
import 'package:tflite_flutter/tflite_flutter.dart';

class FaceRecognitionService extends GetxController {
  Interpreter? _interPreter;
  static const int _inputSize = 112;

  @override
  void onInit() {
    super.onInit();
    _loadModel();
  }

  @override
  void onClose() {
    _interPreter?.close();
    super.onClose();
  }

  Future<File?> downloadModel(String modelName) async {
    final model = await FirebaseModelDownloader.instance.getModel(
      modelName,
      FirebaseModelDownloadType.localModelUpdateInBackground,
      FirebaseModelDownloadConditions(
        iosAllowsCellularAccess: true,
        iosAllowsBackgroundDownloading: true,
        androidChargingRequired: false,
        androidWifiRequired: false,
        androidDeviceIdleRequired: false,
      ),
    );

    return model.file;
  }

  Future<void> _loadModel() async {
    try {
      File? modelFile = await downloadModel(Constant.modelName);

      if (modelFile != null) {
        _interPreter = Interpreter.fromFile(modelFile);
        log('Model loaded successfully');
      }
    } catch (e) {
      log('Failed to load model: $e');
      Helper.showError('Failed to load model.');
    }
  }

  Float32List _preprocessImage(File imageFile, Face face) {
    // Read the image file
    final Uint8List bytes = imageFile.readAsBytesSync();
    final img.Image? originalImage = img.decodeImage(bytes);

    if (originalImage == null) {
      throw Exception('Failed to decode image.');
    }

    // bound box
    final Rect boundingBox = face.boundingBox;

    // crop
    final img.Image croppedImage = img.copyCrop(
      originalImage,
      x: boundingBox.left.toInt(),
      y: boundingBox.top.toInt(),
      width: boundingBox.width.toInt(),
      height: boundingBox.height.toInt(),
    );

    // resize
    final img.Image resizedImage = img.copyResize(
      croppedImage,
      width: _inputSize,
      height: _inputSize,
    );

    // normalize to 0-255 -> -1-1
    final Float32List imageAsList = Float32List(
      1 * _inputSize * _inputSize * 3,
    );
    int pixelIndex = 0;

    for (int y = 0; y < _inputSize; y++) {
      for (int x = 0; x < _inputSize; x++) {
        final img.Pixel pixel = resizedImage.getPixel(x, y);
        imageAsList[pixelIndex++] = (pixel.r - 127.5) / 128;
        imageAsList[pixelIndex++] = (pixel.g - 127.5) / 128;
        imageAsList[pixelIndex++] = (pixel.b - 127.5) / 128;
      }
    }

    return imageAsList;
  }

  List<double> getEmbedding(File imageFile, Face face) {
    if (_interPreter == null) {
      log('Interpreter not loaded');
      return [];
    }

    // 1. preprocess image
    final Float32List inputList = _preprocessImage(imageFile, face);

    // reshape
    final input = inputList.reshape([1, 112, 112, 3]);
    // output buffer
    final output = List.filled(1 * 192, 0.0).reshape([1, 192]);

    // 2. run inference
    try {
      _interPreter!.run(input, output);
    } catch (e) {
      log('Failed to run model: $e');
      Helper.showError('Failed to run model.');
      return [];
    }

    // 3. type conversion
    final List<dynamic> outputList = output[0] as List<dynamic>;
    final List<double> embeddingList = [];

    for (var i in outputList) {
      embeddingList.add((i as num).toDouble());
    }

    return embeddingList;
  }

  bool compareFace(List<double> newEmbedding, List<double> existingEmbedding) {
    double threshold = 1.0;

    // euclidean distance
    // sum of the square of the differences
    double sumOfSquares = 0.0;
    for (int i = 0; i < newEmbedding.length; i++) {
      double diff = newEmbedding[i] - existingEmbedding[i];
      sumOfSquares += diff * diff;
    }

    double distance = sqrt(sumOfSquares);
    return distance < threshold;
  }
}
