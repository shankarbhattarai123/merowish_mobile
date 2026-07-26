import 'dart:io';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:merowish/core/auth/controller/auth_controller.dart';
import 'package:merowish/core/profile/screens/crop_image_screen.dart';

class ImagePickerController extends GetxController {
  final Rx<File?> fileName = Rx<File?>(null);
  final RxBool _isUploading = false.obs;

  bool get isUploading => _isUploading.value;

  void pickImageFromCamera() async {
    try {
      final pickedFile = await ImagePicker().pickImage(
        source: ImageSource.camera,
        imageQuality: 50,
      );
      if (pickedFile != null) {
        cropImage(File(pickedFile.path));
      }
    } catch (e) {
      debugPrint('ImagePickerController: pickImageFromCamera error: $e');
      Get.snackbar(
        'Camera Error',
        'Could not access the camera. Please check your device settings and permissions.',
        snackPosition: SnackPosition.BOTTOM,
      );
    }
  }

  void pickImageFromGallery() async {
    try {
      final pickedFile = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        imageQuality: 50,
      );
      if (pickedFile != null) {
        cropImage(File(pickedFile.path));
      }
    } catch (e) {
      debugPrint('ImagePickerController: pickImageFromGallery error: $e');
      Get.snackbar(
        'Gallery Error',
        'Could not access your photos. Please check your device settings and permissions.',
        snackPosition: SnackPosition.BOTTOM,
      );
    }
  }

  void cropImage(File sourcePath) async {
    _isUploading(true);

    // Navigate to custom cropping screen instead of native ImageCropper
    final File? croppedFile = await Get.to<File?>(
      () => CropImageScreen(imageFile: sourcePath),
      transition: Transition.downToUp,
    );

    if (croppedFile != null) {
      fileName.value = croppedFile;

      // Auto-save the profile picture instantly
      try {
        final AuthController authController = Get.find<AuthController>();
        await authController.updateProfile(profileImage: croppedFile);
        Get.snackbar(
          'Success',
          'Profile picture updated successfully',
          backgroundColor: const Color(0xFFDCFCE7),
          colorText: const Color(0xFF15803D),
          icon: const Icon(Icons.check_circle_rounded, color: Color(0xFF15803D)),
          snackPosition: SnackPosition.BOTTOM,
          margin: const EdgeInsets.all(20),
        );
      } catch (e) {
        debugPrint('ImagePickerController: Auto-save failed: $e');
        fileName.value = null;
        final AuthController authController = Get.find<AuthController>();
        final errorMsg = authController.extractErrorMessage(
          e,
          defaultMsg: 'Failed to update profile picture. Please try again.',
        );
        Get.snackbar(
          'Validation Error',
          errorMsg,
          backgroundColor: const Color(0xFFFEF2F2),
          colorText: const Color(0xFF991B1B),
          icon: const Icon(Icons.error_outline_rounded, color: Color(0xFF991B1B)),
          snackPosition: SnackPosition.BOTTOM,
          margin: const EdgeInsets.all(20),
          duration: const Duration(seconds: 4),
        );
      }
    }
    _isUploading(false);
  }

  void clearPickedImage() {
    fileName(null);
  }
}
