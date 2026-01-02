import 'dart:developer';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';
import 'package:geolocator/geolocator.dart';
import 'package:get/get.dart';
import 'package:hadirin/core/constant.dart';
import 'package:hadirin/core/routes.dart';
import 'package:hadirin/models/attendance_model.dart';
import 'package:hadirin/models/user_model.dart';
import 'package:hadirin/services/permission_service.dart';
import 'package:hadirin/utils/helper.dart';

class UserService extends GetxService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  final PermissionService _permissionService = Get.find<PermissionService>();

  Rxn<User> firebaseUser = Rxn<User>();
  Rxn<UserModel> firestoreUser = Rxn<UserModel>();

  List<double> get getFaceEmbedding {
    final List<dynamic>? embedding = firestoreUser.value?.faceEmbedding;

    if (embedding == null) {
      return [];
    }

    return embedding.map((e) => e as double).toList();
  }

  @override
  void onReady() {
    super.onReady();
    firebaseUser.bindStream(_auth.authStateChanges());
    ever(firebaseUser, _onAuthChanged);
  }

  Future<void> _onAuthChanged(User? user) async {
    if (user == null) {
      Get.offAllNamed(AppRouter.login);
    } else {
      await _loadUserDocument(user.uid);

      if (firestoreUser.value == null) {
        Get.offAllNamed(AppRouter.login);
      } else {
        if (firestoreUser.value!.faceEmbedding == null) {
          if (await _permissionService.cameraPermissionStatus ==
              PermissionState.granted) {
            Get.offAllNamed(AppRouter.enroll);
          } else {
            Get.offAllNamed(
              AppRouter.requestCamera,
              arguments: AppRouter.enroll,
            );
          }
        } else {
          Get.offAllNamed(AppRouter.home);
        }
      }
    }

    FlutterNativeSplash.remove();
  }

  Future<void> _loadUserDocument(String uid) async {
    try {
      final doc = await _firestore
          .collection(Constant.userCollection)
          .doc(uid)
          .get();

      if (doc.exists) {
        firestoreUser.value = UserModel.fromMap(doc.data()!);
      } else {
        throw 'User document not found. Please contact support.';
      }
    } on FirebaseException catch (e) {
      await logout();
      Helper.showError(
        e.message ?? 'Something went wrong. Error loading user data.',
      );
    }
  }

  Future<void> logout() async {
    await _auth.signOut();
  }

  Future<void> createUserDocument(User user, String displayName) async {
    try {
      final newUser = UserModel(
        uid: user.uid,
        email: user.email ?? '',
        displayName: displayName,
        createdAt: Timestamp.now(),
      );

      await _firestore
          .collection(Constant.userCollection)
          .doc(user.uid)
          .set(newUser.toMap());
    } on FirebaseException catch (e) {
      log(e.message ?? 'Failed to create user document.');
      Helper.showError(e.message ?? 'Something went wrong.');
    }
  }

  Future<void> saveEmbedding(List<double> embedding, String imageUrl) async {
    try {
      if (firebaseUser.value == null) {
        Helper.showError('User not logged in.');
        return;
      }

      await _firestore
          .collection(Constant.userCollection)
          .doc(firebaseUser.value!.uid)
          .update({'faceEmbedding': embedding, 'faceImageUrl': imageUrl});

      _loadUserDocument(firebaseUser.value!.uid);

      Helper.showSuccess('Face Enrollment Complete! Welcome!');
      Get.offAllNamed(AppRouter.home);
    } on Exception catch (e) {
      log('Failed to save embedding: $e');
      throw Exception('Failed to save embedding: $e');
    }
  }

  Future<void> recordAttendance(Position position, double distance) async {
    try {
      final AttendanceModel data = AttendanceModel(
        userId: firebaseUser.value!.uid,
        type: 'clock-in',
        location: GeoPoint(position.latitude, position.longitude),
        distanceToTargetMeters: distance,
        timestamp: Timestamp.now(),
      );
      await _firestore
          .collection(Constant.attendanceCollection)
          .add(data.toMap())
          .then(
            (value) => Helper.showSuccess('Successfully recorded attendance.'),
          );
    } on FirebaseException catch (e) {
      log('Failed to record attendance: $e');
      Helper.showError('Failed to record attendance.');
    }
  }

  Future<List<AttendanceModel>> loadAttendance() async {
    try {
      final querySnapshot = await _firestore
          .collection(Constant.attendanceCollection)
          .where('userId', isEqualTo: firebaseUser.value!.uid)
          .orderBy('timestamp', descending: true)
          .get();

      final List<AttendanceModel> attendanceList = querySnapshot.docs
          .map((doc) => AttendanceModel.fromMap(doc.data()))
          .toList();

      return attendanceList;
    } on FirebaseException catch (e) {
      log('Failed to load attendance: $e');
      Helper.showError('Failed to load attendance.');
      throw Exception('Failed to load attendance. $e');
    }
  }
}
