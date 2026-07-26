import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../utils/theme_colors.dart';

enum SnackbarStatusEnum { error, success }

class SnackbarComponent {
  static void show(String title, String message, SnackbarStatusEnum status) {
    Color backgroundColor =
        status == SnackbarStatusEnum.success
            ? ThemeColor.success
            : ThemeColor.error;
    Color borderColor =
        status == SnackbarStatusEnum.success
            ? ThemeColor.success
            : ThemeColor.error;

    Get.snackbar(
      title,
      message,
      duration: const Duration(milliseconds: 2000),
      isDismissible: true,
      snackPosition: SnackPosition.TOP,
      colorText: ThemeColor.white,
      backgroundColor: backgroundColor,
      borderRadius: 5,
      borderColor: borderColor,
      borderWidth: 1,
      margin: const EdgeInsets.only(top: 20, left: 10, right: 10),
    );
  }
}
