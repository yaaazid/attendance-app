import 'dart:developer';

import 'package:get/get.dart';
import 'package:hadirin/models/attendance_model.dart';
import 'package:hadirin/services/user_service.dart';

class HistoryController extends GetxController
    with StateMixin<List<AttendanceModel>> {
  final UserService userService = Get.find<UserService>();

  @override
  void onInit() {
    super.onInit();
    loadData();
  }

  Future<void> loadData() async {
    try {
      change(null, status: RxStatus.loading());
      final List<AttendanceModel> data = await userService.loadAttendance();
      log('Attendance data: $data');
      if (data.isEmpty) {
        change(null, status: RxStatus.empty());
      } else {
        change(data, status: RxStatus.success());
      }
    } catch (e) {
      change(null, status: RxStatus.error(e.toString()));
    }
  }
}
