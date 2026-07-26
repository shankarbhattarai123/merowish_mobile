import 'dart:io';
import 'package:flutter/foundation.dart';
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
      } catch (e) {
        debugPrint('ImagePickerController: Auto-save failed: $e');
      }
    }
    _isUploading(false);
  }

  void clearPickedImage() {
    fileName(null);
  }
}
