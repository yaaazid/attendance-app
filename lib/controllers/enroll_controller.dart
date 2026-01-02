import 'dart:developer';
import 'dart:io';

import 'package:camera/camera.dart';
import 'package:get/get.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:hadirin/services/cloudinary_service.dart';
import 'package:hadirin/services/face_recognition_service.dart';
import 'package:hadirin/services/user_service.dart';
import 'package:hadirin/utils/helper.dart';

class EnrollController extends GetxController {
  // camera
  late final CameraController cameraController;
  late List<CameraDescription> _cameras;
  CameraDescription? _frontCamera;

  // ML kit face detector
  final FaceDetector _faceDetector = FaceDetector(
    options: FaceDetectorOptions(performanceMode: FaceDetectorMode.accurate),
  );

  // observer
  RxBool isCameraInitialized = false.obs;
  RxString feedbackMessage = 'loading...'.obs;
  RxBool isProcessing = false.obs;

  // service
  final FaceRecognitionService _faceRecognitionService =
      Get.find<FaceRecognitionService>();
  final CloudinaryService _cloudinaryService = Get.find<CloudinaryService>();
  final UserService _userService = Get.find<UserService>();

  @override
  void onInit() {
    super.onInit();
    _initCamera();
  }

  @override
  void onClose() {
    super.onClose();
    cameraController.dispose();
  }

  void _initCamera() async {
    try {
      _cameras = await availableCameras();
      _frontCamera = _cameras.firstWhere(
        (camera) => camera.lensDirection == CameraLensDirection.front,
        orElse: () => _cameras.first,
      );

      cameraController = CameraController(
        _frontCamera!,
        ResolutionPreset.high,
        enableAudio: false,
      );

      await cameraController.initialize();
      isCameraInitialized(true);
      feedbackMessage('Please place your face in the camera.');
    } catch (e) {
      log('Error initializing camera $e');
      feedbackMessage('Error initializing camera.');
    }
  }

  Future<void> captureAndEnrollFace() async {
    // 1. check camera initialized
    if (!isCameraInitialized.value) return;

    isProcessing(true);
    feedbackMessage('Processing...');
    try {
      // 2. capture image
      final XFile imageXFile = await cameraController.takePicture();
      final File imageFile = File(imageXFile.path);

      // 3. detect face - make sure there is only one face
      feedbackMessage('Detecting face...');
      final InputImage inputImage = InputImage.fromFilePath(imageFile.path);
      final List<Face> faces = await _faceDetector.processImage(inputImage);

      if (faces.isEmpty) {
        throw Exception('No face detected. Please try again.');
      }

      if (faces.length > 1) {
        throw Exception('Multiple faces detected. Please try again.');
      }

      final Face face = faces.first;

      // 4. get embedding
      feedbackMessage('Getting embedding...');
      final List<double> embedding = _faceRecognitionService.getEmbedding(
        imageFile,
        face,
      );

      if (embedding.isEmpty) {
        throw Exception('Failed to get embedding. Please try again.');
      }
      // 5. upload image to cloudinary
      final String imageUrl = await _cloudinaryService.uploadImage(imageFile);

      // 6. save embedding and image url to user document
      feedbackMessage('Saving Face Data...');
      await _userService.saveEmbedding(embedding, imageUrl);
    } catch (e) {
      log(e.toString());
      Helper.showError(e.toString().replaceAll('Expection: ', ''));
    } finally {
      isProcessing(false);
      feedbackMessage('Please place your face in the camera.');
    }
  }
}
