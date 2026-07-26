import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_network_library/flutter_network_library.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import '../../global/widgets/global_snackbar.dart';
import 'auth_controller.dart';

/// Identifies which flow triggered OTP verification.
enum OtpFlow { forgotPassword, signup, changePhone }

class OtpVerificationController extends GetxController {
  late final String mobileNumber;
  late final OtpFlow flow;
  String? registrationToken;
  Map<String, dynamic>? pendingProfileData;
  final RxInt sendsRemaining = 1.obs;
  int? initialResendSeconds;
  int? initialExpirySeconds;

  final List<String> otpDigits = List.filled(4, '');
  final RxString errorMessage = ''.obs;
  final RxBool isLoading = false.obs;

  // Resend timer: 120 seconds
  final RxInt resendSeconds = 120.obs;
  Timer? _resendTimer;

  // Expiry timer: 300 seconds
  final RxInt expirySeconds = 300.obs;
  Timer? _expiryTimer;

  final RxBool isExpired = false.obs;
  final RxBool canResend = false.obs;

  @override
  void onInit() {
    super.onInit();
    // Only synchronous, non-reactive-mutating setup here.
    final args = Get.arguments;
    if (args is Map) {
      mobileNumber = args['mobileNumber'] ?? '';
      final flowStr = args['flow'] ?? 'forgotPassword';
      if (flowStr == 'signup') {
        flow = OtpFlow.signup;
      } else if (flowStr == 'changePhone') {
        flow = OtpFlow.changePhone;
        if (args['pendingProfileData'] is Map) {
          pendingProfileData =
              Map<String, dynamic>.from(args['pendingProfileData']);
        }
      } else {
        flow = OtpFlow.forgotPassword;
      }
      registrationToken = args['registrationToken'];
      sendsRemaining.value = args['sendsRemaining'] ?? 1;
      initialResendSeconds = args['resendAvailableIn'];
      initialExpirySeconds = args['expiresIn'];
    } else {
      mobileNumber = '';
      flow = OtpFlow.forgotPassword;
      registrationToken = null;
    }
  }

  @override
  void onReady() {
    super.onReady();
    // Safe to mutate .obs values now — the first frame has already built,
    // so every Obx in the widget tree is mounted and listening.
    _startTimers(initialResendSeconds, initialExpirySeconds);
  }

  @override
  void onClose() {
    _resendTimer?.cancel();
    _expiryTimer?.cancel();
    super.onClose();
  }

  void _startTimers([int? customResendSeconds, int? customExpirySeconds]) {
    resendSeconds.value = customResendSeconds ?? 120;
    expirySeconds.value = customExpirySeconds ?? 300;
    canResend.value = resendSeconds.value <= 0;
    isExpired.value = expirySeconds.value <= 0;

    _resendTimer?.cancel();
    // If sendsRemaining is 0, we don't start the resend timer because resend is permanently disabled
    if (sendsRemaining.value > 0) {
      _resendTimer = Timer.periodic(const Duration(seconds: 1), (t) {
        if (resendSeconds.value > 0) {
          resendSeconds.value--;
        } else {
          canResend.value = true;
          t.cancel();
        }
      });
    }

    _expiryTimer?.cancel();
    _expiryTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (expirySeconds.value > 0) {
        expirySeconds.value--;
      } else {
        isExpired.value = true;
        t.cancel();
      }
    });
  }

  String get maskedNumber {
    if (mobileNumber.length < 3) return mobileNumber;
    final start = mobileNumber.substring(0, 3);
    final end = mobileNumber.length >= 2
        ? mobileNumber.substring(mobileNumber.length - 2)
        : '';
    final starCount = (mobileNumber.length - 5).clamp(3, 7);
    final stars = '*' * starCount;
    return '$start$stars$end';
  }

  String get formattedResend {
    final m = (resendSeconds.value ~/ 60).toString().padLeft(2, '0');
    final s = (resendSeconds.value % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  String get formattedExpiry {
    final m = (expirySeconds.value ~/ 60).toString().padLeft(2, '0');
    final s = (expirySeconds.value % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  String get otpValue => otpDigits.join();

  void setDigit(int index, String value) {
    otpDigits[index] = value;
    errorMessage.value = '';
  }

  void resendOtp() {
    if (!canResend.value || sendsRemaining.value <= 0) return;

    EasyLoading.show(status: 'Resending OTP...');

    if (flow == OtpFlow.signup) {
      RESTExecutor(
        domain: 'auth',
        label: 'register-resend-otp',
        method: 'POST',
        successCallback: (res) {
          EasyLoading.dismiss();

          final Map? responseData = res.data is Map ? res.data['data'] : null;
          int? resendAvailableIn;
          int? expiresIn;

          if (responseData != null) {
            if (responseData['sends_remaining'] != null) {
              sendsRemaining.value =
                  int.tryParse(responseData['sends_remaining'].toString()) ?? 1;
            }
            if (responseData['resend_available_in'] != null) {
              resendAvailableIn =
                  int.tryParse(responseData['resend_available_in'].toString());
            }
            if (responseData['expires_in'] != null) {
              expiresIn = int.tryParse(responseData['expires_in'].toString());
            }
          }

          SnackbarComponent.show(
            'OTP Sent',
            'A new OTP has been sent to your mobile.',
            SnackbarStatusEnum.success,
          );
          _startTimers(resendAvailableIn, expiresIn);
        },
        errorCallback: (err) {
          EasyLoading.dismiss();
          final msg = err.error['message'] ?? 'Failed to resend OTP';
          SnackbarComponent.show(
            'Error',
            msg.toString(),
            SnackbarStatusEnum.error,
          );
        },
      ).execute(data: {'registration_token': registrationToken});
    } else if (flow == OtpFlow.changePhone) {
      RESTExecutor(
        domain: 'auth',
        label: 'phone-confirmation-request',
        method: 'POST',
        successCallback: (res) {
          EasyLoading.dismiss();
          SnackbarComponent.show(
            'OTP Sent',
            'A new OTP has been sent to your mobile.',
            SnackbarStatusEnum.success,
          );
          _startTimers();
        },
        errorCallback: (err) {
          EasyLoading.dismiss();
          final msg = err.error['message'] ?? 'Failed to resend OTP';
          SnackbarComponent.show(
            'Error',
            msg.toString(),
            SnackbarStatusEnum.error,
          );
        },
      ).execute(data: {'mobileNumber': mobileNumber});
    } else {
      RESTExecutor(
        domain: 'auth',
        label: 'forgot-password-request',
        method: 'POST',
        successCallback: (res) {
          EasyLoading.dismiss();
          SnackbarComponent.show(
            'OTP Sent',
            'A new OTP has been sent to your mobile.',
            SnackbarStatusEnum.success,
          );
          _startTimers();
        },
        errorCallback: (err) {
          EasyLoading.dismiss();
          final msg = err.error['message'] ?? 'Failed to resend OTP';
          SnackbarComponent.show(
            'Error',
            msg.toString(),
            SnackbarStatusEnum.error,
          );
        },
      ).execute(data: {'mobileNumber': mobileNumber});
    }
  }

  void verifyOtp() {
    final otp = otpValue;
    if (otp.length < 4) {
      errorMessage.value = 'Please enter the 4-digit OTP.';
      return;
    }
    if (isExpired.value) {
      errorMessage.value = 'OTP has expired. Please request a new one.';
      return;
    }

    isLoading.value = true;
    EasyLoading.show(status: 'Verifying...');

    if (flow == OtpFlow.forgotPassword) {
      _verifyForgotPassword(otp);
    } else if (flow == OtpFlow.changePhone) {
      _verifyChangePhone(otp);
    } else {
      _verifySignup(otp);
    }
  }

  void _verifyChangePhone(String otp) {
    RESTExecutor(
      domain: 'auth',
      label: 'phone-confirmation-verify',
      method: 'POST',
      successCallback: (res) async {
        isLoading.value = false;
        EasyLoading.dismiss();

        if (pendingProfileData != null && Get.isRegistered<AuthController>()) {
          try {
            await Get.find<AuthController>().updateProfile(
              fullName: pendingProfileData!['fullName'],
              mobileNumber: pendingProfileData!['mobileNumber'],
              email: pendingProfileData!['email'],
              dateOfBirth: pendingProfileData!['dateOfBirth'],
              gender: pendingProfileData!['gender'],
              profileImage: pendingProfileData!['profileImage'],
            );
            await Get.find<AuthController>().fetchUserData();
          } catch (e) {
            debugPrint('Error updating profile post OTP: $e');
          }
        }

        SnackbarComponent.show(
          'Success',
          'Phone number updated successfully!',
          SnackbarStatusEnum.success,
        );
        Get.until((route) => route.settings.name == '/main' || route.isFirst);
      },
      errorCallback: (err) {
        isLoading.value = false;
        EasyLoading.dismiss();
        final msg = err.error?['message'] ?? 'Invalid OTP. Please try again.';
        errorMessage.value = msg.toString();
      },
    ).execute(data: {
      'mobileNumber': mobileNumber,
      'otp': otp,
      if (registrationToken != null) 'registration_token': registrationToken,
    });
  }

  void _verifyForgotPassword(String otp) {
    RESTExecutor(
      domain: 'auth',
      label: 'forgot-password-verify',
      method: 'POST',
      successCallback: (res) {
        isLoading.value = false;
        EasyLoading.dismiss();
        Get.toNamed(
          '/reset-password',
          arguments: {
            'mobileNumber': mobileNumber,
            'otp': otp,
            'redirectBack': Get.arguments is Map
                ? Get.arguments['redirectBack']
                : null,
          },
        );
      },
      errorCallback: (err) {
        isLoading.value = false;
        EasyLoading.dismiss();
        final msg = err.error['message'] ?? 'Invalid OTP. Please try again.';
        errorMessage.value = msg.toString();
      },
    ).execute(data: {'mobileNumber': mobileNumber, 'otp': otp});
  }

  void _verifySignup(String otp) {
    RESTExecutor(
      domain: 'auth',
      label: 'register-verify-otp',
      method: 'POST',
      successCallback: (res) async {
        isLoading.value = false;
        final responseData = res.data is Map ? res.data['data'] : null;
        final token = responseData != null ? responseData['token']?.toString() : null;

        if (token != null && token.isNotEmpty) {
          final storage = GetStorage();
          await storage.write('token', token);
          await storage.write('isLoggedIn', true);

          try {
            final auth = NetworkRequestMaker.authenticator;
            if (auth != null) {
              final syncData = {'access_token': token, 'data': res.data};
              await auth.cache?.complete(
                auth.getKey(),
                success: true,
                data: syncData,
                rawData: jsonEncode(res.data),
                statusCode: 200,
              );
            }
          } catch (e) {
            debugPrint('Failed to sync token with network library: $e');
          }

          if (Get.isRegistered<AuthController>()) {
            Get.find<AuthController>().checkLoginState();
          }

          EasyLoading.dismiss();
          SnackbarComponent.show(
            'Success',
            'Registration and Login Successful!',
            SnackbarStatusEnum.success,
          );
          Get.offAllNamed('/main');
        } else {
          EasyLoading.dismiss();
          SnackbarComponent.show(
            'Success',
            'Registration Successful! Please login.',
            SnackbarStatusEnum.success,
          );
          Get.offAllNamed('/login');
        }
      },
      errorCallback: (err) {
        isLoading.value = false;
        EasyLoading.dismiss();
        final msg = err.error['message'] ?? 'Invalid OTP. Please try again.';
        errorMessage.value = msg.toString();
      },
    ).execute(data: {'otp': otp, 'registration_token': registrationToken});
  }
}
