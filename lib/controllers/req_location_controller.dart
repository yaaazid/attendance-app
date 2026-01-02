import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hadirin/pages/request_location_page.dart';
import 'package:hadirin/services/permission_service.dart';

class ReqLocationController extends GetxController with WidgetsBindingObserver {
  final PermissionService _permissionService = Get.find<PermissionService>();

  Rx<PermissionState> locationPermissionStatus = PermissionState.unknown.obs;
  RxString feedbackMessage = ''.obs;

  @override
  void onInit() async {
    super.onInit();
    WidgetsBinding.instance.addObserver(this);
    await checkLocationPermission();
  }

  @override
  void onClose() {
    super.onClose();
    WidgetsBinding.instance.removeObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      checkLocationPermission();
    }
  }

  Future<void> checkLocationPermission() async {
    final status = await _permissionService.locationPermissionStatus;
    _changedStatus(status);
  }

  Future<void> requestLocationPermission() async {
    final status = await _permissionService.requestLocationPermission();
    _changedStatus(status);
  }

  void _changedStatus(PermissionState status) {
    locationPermissionStatus(status);

    if (status == PermissionState.granted) {
      feedbackMessage('Location permission granted.');
    } else {
      feedbackMessage('You need to grant location permission.');
    }
  }

  void next(ReqLocationProps data) async {
    if (locationPermissionStatus.value == PermissionState.granted) {
      if (await _permissionService.cameraPermissionStatus ==
          PermissionState.granted) {
        Get.offNamed(data.targetRoute!);
        return;
      }
      Get.offNamed(data.nextRoute, arguments: data.targetRoute);
    } else if (locationPermissionStatus.value ==
        PermissionState.permanentlyDenied) {
      await _permissionService.openSettings();
    } else {
      await requestLocationPermission();
    }
  }
}
