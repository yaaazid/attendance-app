import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hadirin/services/permission_service.dart';

class ReqCameraController extends GetxController with WidgetsBindingObserver {
  final PermissionService _permissionService = Get.find<PermissionService>();

  Rx<PermissionState> cameraPermissionStatus = PermissionState.unknown.obs;
  RxString feedbackMessage = ''.obs;

  @override
  void onInit() async {
    super.onInit();
    WidgetsBinding.instance.addObserver(this);
    await checkCameraPermission();
  }

  @override
  void onClose() {
    super.onClose();
    WidgetsBinding.instance.removeObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      checkCameraPermission();
    }
  }

  Future<void> checkCameraPermission() async {
    final status = await _permissionService.cameraPermissionStatus;
    _changedStatus(status);
  }

  Future<void> requestCameraPermission() async {
    final status = await _permissionService.requestCameraPermission();
    _changedStatus(status);
  }

  void _changedStatus(PermissionState status) {
    cameraPermissionStatus(status);

    if (status == PermissionState.granted) {
      feedbackMessage('Camera permission granted.');
    } else {
      feedbackMessage('You need to grant camera permission.');
    }
  }

  void next(String nextRoute) async {
    if (cameraPermissionStatus.value == PermissionState.granted) {
      Get.toNamed(nextRoute);
    } else if (cameraPermissionStatus.value == 
        PermissionState.permanentlyDenied) {
      await _permissionService.openSettings();
    } else {
      await requestCameraPermission();
    }
  }
}
