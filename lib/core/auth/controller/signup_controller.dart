import 'package:flutter/material.dart';
import 'package:merowish/core/notification/service/notification_service.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:get/get.dart';
import 'package:flutter_network_library/flutter_network_library.dart';
import 'dart:io';
import 'package:device_info_plus/device_info_plus.dart';
import '../../global/widgets/global_snackbar.dart';
import 'login_controller.dart';

class SignupController extends GetxController {
  final RxMap<String, dynamic> formData = <String, dynamic>{}.obs;

  final RxBool _obscurePassword = true.obs;
  bool get obscurePassword => _obscurePassword.value;

  final RxBool _obscureConfirmPassword = true.obs;
  bool get obscureConfirmPassword => _obscureConfirmPassword.value;

  final RxBool isLoading = false.obs;

  void updateFormData(String keyName, dynamic value) {
    formData[keyName] = value;
  }

  void togglePasswordVisibility() {
    _obscurePassword.value = !_obscurePassword.value;
  }

  void toggleConfirmPasswordVisibility() {
    _obscureConfirmPassword.value = !_obscureConfirmPassword.value;
  }

  /// Get device metadata
  Future<Map<String, String>> _getDeviceData() async {
    final deviceInfo = DeviceInfoPlugin();
    String deviceId = '';
    String deviceName = '';
    String platform = Platform.isAndroid ? 'android' : 'ios';

    try {
      if (Platform.isAndroid) {
        AndroidDeviceInfo androidInfo = await deviceInfo.androidInfo;
        deviceId = androidInfo.id;
        deviceName = "${androidInfo.manufacturer} ${androidInfo.model}";
      } else if (Platform.isIOS) {
        IosDeviceInfo iosInfo = await deviceInfo.iosInfo;
        deviceId = iosInfo.identifierForVendor ?? '';
        deviceName = iosInfo.name;
      }
    } catch (e) {
      deviceId = 'unknown';
      deviceName = 'unknown';
    }

    return {
      'device_id': deviceId,
      'device_name': deviceName,
      'platform': platform,
    };
  }

  /// Submit form (Register)
  Future<void> submitForm() async {
    if (isLoading.value) return;
    
    final email = (formData['email'] ?? '').toString().trim();
    final fullName = (formData['fullName'] ?? '').toString().trim();
    
    var mobileNumber = (formData['mobileNumber'] ?? '').toString().replaceAll(RegExp(r'[^0-9]'), '');
    if (mobileNumber.startsWith('977') && mobileNumber.length == 13) {
      mobileNumber = mobileNumber.substring(3);
    } else if (mobileNumber.startsWith('1') && mobileNumber.length == 11) {
      mobileNumber = mobileNumber.substring(1);
    }

    final password = (formData['password'] ?? '').toString();
    final confirmPassword = (formData['password_confirmation'] ?? '').toString();
    final referCode = (formData['refercode'] ?? '').toString().trim();
    final terms = formData['terms'] == true;

    // 1. Validation
    if (fullName.isEmpty || fullName.length > 100) {
      _showError('Full name is required and must be under 100 characters');
      return;
    }

    if (!GetUtils.isEmail(email) && !RegExp(r'^[0-9]{10}$').hasMatch(email)) {
      _showError('Please enter a valid email address or 10-digit mobile number');
      return;
    }

    if (mobileNumber.length != 10) {
      _showError('Mobile number must be exactly 10 digits');
      return;
    }

    if (password.length < 8) {
      _showError('Password must be at least 8 characters long');
      return;
    }

    if (password != confirmPassword) {
      _showError('Passwords do not match');
      return;
    }

    if (!terms) {
      _showError('Please agree to the Terms and Conditions');
      return;
    }

    isLoading.value = true;
    EasyLoading.show(status: 'Creating account...');

    try {
      final deviceData = await _getDeviceData();
      
      String fcmToken = 'no_token';
      if (Get.isRegistered<NotificationService>()) {
        try {
          fcmToken = await Get.find<NotificationService>().getToken() ?? 'no_token';
        } catch (e) {
          debugPrint('Error getting FCM token: $e');
        }
      }

      final data = {
        'email': email,
        'fullName': fullName,
        'mobileNumber': mobileNumber,
        'password': password,
        'password_confirmation': confirmPassword,
        'terms': '1', // Sending "1" as per common API standards for accepted terms
        'refercode': referCode,
        'device_id': deviceData['device_id'],
        'device_name': deviceData['device_name'],
        'platform': deviceData['platform'],
        'fcm_token': fcmToken,
      };

      RESTExecutor(
        domain: 'auth',
        label: 'register',
        method: 'POST',
        successCallback: (res) {
          isLoading.value = false;
          EasyLoading.dismiss();
          final Map? responseData = res.data is Map ? res.data['data'] : null;
          final String? registrationToken = responseData != null
              ? responseData['registration_token']?.toString()
              : null;
          final int sendsRemaining = responseData != null
              ? (int.tryParse(responseData['sends_remaining']?.toString() ?? '1') ?? 1)
              : 1;
          final int? resendAvailableIn = responseData != null
              ? int.tryParse(responseData['resend_available_in']?.toString() ?? '')
              : null;
          final int? expiresIn = responseData != null
              ? int.tryParse(responseData['expires_in']?.toString() ?? '')
              : null;

          if (registrationToken != null && registrationToken.isNotEmpty) {
            SnackbarComponent.show(
              'OTP Sent',
              'Please verify your phone number.',
              SnackbarStatusEnum.success,
            );
            Get.offAllNamed('/otp-verification', arguments: {
              'mobileNumber': mobileNumber,
              'flow': 'signup',
              'registrationToken': registrationToken,
              'sendsRemaining': sendsRemaining,
              'resendAvailableIn': resendAvailableIn,
              'expiresIn': expiresIn,
            });
          } else {
            SnackbarComponent.show(
              'Error',
              'Failed to retrieve registration token.',
              SnackbarStatusEnum.error,
            );
          }
        },
        errorCallback: (err) {
          isLoading.value = false;
          EasyLoading.dismiss();
          String errorMessage = 'Registration failed. Please try again.';
          try {
            final errMap = err.error;
            if (errMap['message'] != null) {
              errorMessage = errMap['message'].toString();
            } else if (errMap['errors'] != null) {
              // Handle Laravel-style validation errors
              final errors = errMap['errors'] as Map;
              errorMessage = errors.values.first[0].toString();
            }
          } catch (_) {}
          SnackbarComponent.show(
            'Signup Failed',
            errorMessage,
            SnackbarStatusEnum.error,
          );
        },
      ).execute(data: data);
    } catch (e) {
      EasyLoading.dismiss();
      isLoading.value = false;
      _showError('Something went wrong. Please try again.');
    }
  }


  void _showError(String message) {
    SnackbarComponent.show(
      'Validation Error',
      message,
      SnackbarStatusEnum.error,
    );
  }


  void socialLogin(String provider) {
    if (!Get.isRegistered<LoginController>()) {
      Get.put(LoginController());
    }
    Get.find<LoginController>().socialLogin(provider);
  }
}
