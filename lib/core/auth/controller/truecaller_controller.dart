import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:flutter_network_library/flutter_network_library.dart';
import 'package:get/get.dart';
import 'package:truecaller_sdk/truecaller_sdk.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:get_storage/get_storage.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../notification/service/notification_service.dart';
import 'auth_controller.dart';

class TruecallerController extends GetxController {
  final _storage = GetStorage();
  String? _requestNonce;
  String? _deepLink;
  String? _statusEndpoint;
  bool _isTruecallerFlowActive = false;

  @override
  void onInit() {
    super.onInit();
    if (Platform.isAndroid) {
      _initTruecaller();
    }
  }

  Future<void> _initTruecaller() async {
    try {
      await TcSdk.initializeSDK(
        sdkOption: TcSdkOptions.OPTION_VERIFY_ALL_USERS,
      );
      debugPrint('TruecallerController: SDK Initialized');
    } catch (e) {
      debugPrint('TruecallerController: Init error: $e');
    }
  }

  Future<void> signIn() async {
    if (!Platform.isAndroid) {
      Get.snackbar('Not Supported', 'Truecaller is Android-only.');
      return;
    }

    if (_isTruecallerFlowActive) return;

    _isTruecallerFlowActive = true;
    EasyLoading.show(status: 'Connecting to Truecaller...');

    try {
      final deviceData = await _getDeviceData();
      String fcmToken = 'no_token';
      if (Get.isRegistered<NotificationService>()) {
        fcmToken =
            await Get.find<NotificationService>().getToken() ?? 'no_token';
      }

      // 1. Initiate with backend
      final initiateCompleter = Completer<void>();

      RESTExecutor(
        domain: 'auth',
        label: 'truecaller-initiate',
        method: 'POST',
        successCallback: (res) {
          final d = res.data?['data'] ?? res.data;
          _requestNonce = d?['request_nonce'] ?? d?['requestNonce'];
          _deepLink = d?['deep_link'];
          _statusEndpoint = d?['status_endpoint'];

          debugPrint(
            'Truecaller: Initiate success. Nonce: $_requestNonce, deepLink: $_deepLink',
          );
          initiateCompleter.complete();
        },
        errorCallback: (err) {
          debugPrint('Truecaller: Initiate failed: $err');
          initiateCompleter.complete();
        },
      ).execute(
        data: {
          'context': 'signin',
          'device_id': deviceData['device_id'],
          'device_name': deviceData['device_name'],
          'fcm_token': fcmToken,
          'platform': 'android',
        },
      );

      await initiateCompleter.future;

      if (_deepLink == null || _requestNonce == null) {
        _resetFlow();
        Get.snackbar(
          'Error',
          'Failed to initialize Truecaller. Please try again.',
          backgroundColor: const Color(0xFFFEF2F2),
          colorText: const Color(0xFF991B1B),
          snackPosition: SnackPosition.BOTTOM,
        );
        return;
      }

      // 2. Open deep link using url_launcher
      final Uri uri = Uri.parse(_deepLink!);
      bool launched = false;
      try {
        launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
      } catch (e) {
        debugPrint('Truecaller: launchUrl exception: $e');
      }

      if (!launched) {
        _resetFlow();
        Get.snackbar(
          'Truecaller Not Installed',
          'Could not open Truecaller. Please make sure Truecaller is installed or use normal login.',
          backgroundColor: const Color(0xFFFEE2E2),
          colorText: const Color(0xFF991B1B),
          snackPosition: SnackPosition.BOTTOM,
        );
        return;
      }

      // 3. Dismiss EasyLoading and start polling status
      EasyLoading.dismiss();
      _checkStatus(_requestNonce!, deviceData, fcmToken);
    } catch (e) {
      debugPrint('Truecaller Exception: $e');
      _resetFlow();
    }
  }

  void _checkStatus(
    String nonce,
    Map deviceData,
    String fcmToken, {
    int retryCount = 0,
  }) {
    if (retryCount >= 8) {
      _resetFlow();
      Get.snackbar(
        'Login Timeout',
        'Verification is taking longer than expected. Please try again.',
        backgroundColor: const Color(0xFFFEF2F2),
        colorText: const Color(0xFF991B1B),
        snackPosition: SnackPosition.BOTTOM,
      );
      return;
    }

    if (retryCount == 0) {
      EasyLoading.show(status: 'Finalizing login...\nPlease wait a moment.');
    }
    debugPrint('Truecaller: Checking status (attempt ${retryCount + 1})...');

    Future.delayed(const Duration(seconds: 2), () {
      RESTExecutor(
        domain: 'auth',
        label: 'truecaller-status',
        identifiers: [nonce],
        method: 'POST',
        successCallback: (res) async {
          debugPrint('Truecaller: Status check FULL response: ${res.data}');
          final token = res.data?['token'] ?? res.data?['data']?['token'];
          final status = (res.data?['status'] ?? res.data?['data']?['status'])
              ?.toString()
              .toLowerCase();
          final message = res.data?['message'] ?? res.data?['data']?['message'];

          final isAccountNotFound =
              status == 'profile_required' ||
              status == 'account_not_found' ||
              status == 'not_found' ||
              (message != null &&
                  (message.toString().toLowerCase().contains(
                        'account not found',
                      ) ||
                      message.toString().toLowerCase().contains(
                        'user not found',
                      ) ||
                      message.toString().toLowerCase().contains('not found')));

          if (token != null && token.toString().isNotEmpty) {
            _storage.write('token', token);
            _storage.write('isLoggedIn', true);
            _resetFlow();
            if (Get.isRegistered<AuthController>()) {
              await Get.find<AuthController>().checkLoginState();
            }
            if (Get.arguments != null &&
                Get.arguments['redirectBack'] == true) {
              Get.until(
                (route) =>
                    route.settings.name != '/login' &&
                    route.settings.name != '/signup' &&
                    route.settings.name != '/forgot-password' &&
                    route.settings.name != '/reset-password',
              );
            } else {
              Get.offAllNamed('/main');
            }
          } else if (isAccountNotFound) {
            _resetFlow();
            _showCompleteProfileDialog(nonce, deviceData, fcmToken);
          } else if (status == 'pending' ||
              status == 'processing' ||
              status == 'waiting') {
            debugPrint('Truecaller: Status is pending, retrying in 2s...');
            _checkStatus(
              nonce,
              deviceData,
              fcmToken,
              retryCount: retryCount + 1,
            );
          } else {
            _resetFlow();
            final errMsg = _extractApiErrorMessage(res.data, message);
            Get.snackbar(
              'Login Failed',
              errMsg,
              backgroundColor: const Color(0xFFFEF2F2),
              colorText: const Color(0xFF991B1B),
              snackPosition: SnackPosition.BOTTOM,
            );
          }
        },
        errorCallback: (err) {
          final errData = err.error ?? {};
          final statusCode = err.statusCode ?? errData['statusCode'];
          final status = (errData['status'] ?? errData['data']?['status'])
              ?.toString()
              .toLowerCase();
          final message =
              errData['message'] ??
              errData['error'] ??
              errData['data']?['message'];

          debugPrint('Truecaller: Status check ERROR: $statusCode - $errData');

          final isAccountNotFound =
              statusCode == 404 ||
              statusCode == 409 ||
              status == 'profile_required' ||
              status == 'account_not_found' ||
              status == 'not_found' ||
              (message != null &&
                  (message.toString().toLowerCase().contains(
                        'account not found',
                      ) ||
                      message.toString().toLowerCase().contains(
                        'user not found',
                      ) ||
                      message.toString().toLowerCase().contains('not found')));

          if (isAccountNotFound) {
            _resetFlow();
            _showCompleteProfileDialog(nonce, deviceData, fcmToken);
          } else if ((statusCode == 422 && status == 'rejected') ||
              status == 'rejected') {
            _resetFlow();
            final errMsg = _extractApiErrorMessage(
              errData,
              'Verification was canceled or rejected by user.',
            );
            Get.snackbar(
              'Login Canceled',
              errMsg,
              backgroundColor: const Color(0xFFFEF2F2),
              colorText: const Color(0xFF991B1B),
              snackPosition: SnackPosition.BOTTOM,
            );
          } else if ((statusCode == 422 && status == 'expired') ||
              status == 'expired') {
            _resetFlow();
            final errMsg = _extractApiErrorMessage(
              errData,
              'Verification link expired. Please try again.',
            );
            Get.snackbar(
              'Login Expired',
              errMsg,
              backgroundColor: const Color(0xFFFEF2F2),
              colorText: const Color(0xFF991B1B),
              snackPosition: SnackPosition.BOTTOM,
            );
          } else if (statusCode == 403) {
            _resetFlow();
            final errMsg = _extractApiErrorMessage(
              errData,
              'This account has been blocked.',
            );
            Get.snackbar(
              'Account Blocked',
              errMsg,
              backgroundColor: const Color(0xFFFEF2F2),
              colorText: const Color(0xFF991B1B),
              snackPosition: SnackPosition.BOTTOM,
            );
          } else if (retryCount < 2) {
            debugPrint(
              'Truecaller: Retrying due to network/transient error...',
            );
            _checkStatus(
              nonce,
              deviceData,
              fcmToken,
              retryCount: retryCount + 1,
            );
          } else {
            _resetFlow();
            final errMsg = _extractApiErrorMessage(errData, message);
            Get.snackbar(
              'Login Failed',
              errMsg,
              backgroundColor: const Color(0xFFFEF2F2),
              colorText: const Color(0xFF991B1B),
              snackPosition: SnackPosition.BOTTOM,
            );
          }
        },
      ).execute(
        data: {
          'device_id': deviceData['device_id'],
          'device_name': deviceData['device_name'],
          'fcm_token': fcmToken,
          'platform': 'android',
        },
      );
    });
  }

  void _showCompleteProfileDialog(
    String nonce,
    Map deviceData,
    String fcmToken,
  ) {
    final nameController = TextEditingController();
    final emailController = TextEditingController();
    final formKey = GlobalKey<FormState>();

    Get.dialog(
      Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Complete Profile',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Please provide your name and email to finish setting up your account.',
                  style: TextStyle(color: Colors.grey),
                ),
                const SizedBox(height: 20),
                TextFormField(
                  controller: nameController,
                  decoration: InputDecoration(
                    labelText: 'Full Name',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    prefixIcon: const Icon(Icons.person),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Please enter your full name';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: emailController,
                  decoration: InputDecoration(
                    labelText: 'Email Address',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    prefixIcon: const Icon(Icons.email),
                  ),
                  keyboardType: TextInputType.emailAddress,
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Please enter your email';
                    }
                    if (!GetUtils.isEmail(value.trim())) {
                      return 'Please enter a valid email';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () => Get.back(),
                      child: const Text('Cancel'),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton(
                      onPressed: () {
                        if (formKey.currentState?.validate() == true) {
                          Get.back();
                          _completeProfile(
                            nonce,
                            nameController.text.trim(),
                            emailController.text.trim(),
                            deviceData,
                            fcmToken,
                          );
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 12,
                        ),
                      ),
                      child: const Text('Submit'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
      barrierDismissible: false,
    );
  }

  void _completeProfile(
    String nonce,
    String fullName,
    String email,
    Map deviceData,
    String fcmToken,
  ) {
    EasyLoading.show(status: 'Completing profile...');

    RESTExecutor(
      domain: 'auth',
      label: 'truecaller-complete-profile',
      method: 'POST',
      successCallback: (res) async {
        EasyLoading.dismiss();
        final token = res.data?['token'] ?? res.data?['data']?['token'];

        if (token != null) {
          _storage.write('token', token);
          _storage.write('isLoggedIn', true);
          if (Get.isRegistered<AuthController>()) {
            await Get.find<AuthController>().checkLoginState();
          }
          if (Get.arguments != null && Get.arguments['redirectBack'] == true) {
            Get.until(
              (route) =>
                  route.settings.name != '/login' &&
                  route.settings.name != '/signup' &&
                  route.settings.name != '/forgot-password' &&
                  route.settings.name != '/reset-password',
            );
          } else {
            Get.offAllNamed('/main');
          }
        } else {
          Get.snackbar(
            'Success',
            'Profile completed. Please log in.',
            backgroundColor: const Color(0xFFDCFCE7),
            colorText: const Color(0xFF15803D),
            snackPosition: SnackPosition.BOTTOM,
          );
          Get.offAllNamed('/login');
        }
      },
      errorCallback: (err) {
        EasyLoading.dismiss();
        final errData = err.error ?? {};
        final message = errData['message'] ?? errData['error'];
        final errMsg = _extractApiErrorMessage(errData, message);
        Get.snackbar(
          'Complete Profile Failed',
          errMsg,
          backgroundColor: const Color(0xFFFEF2F2),
          colorText: const Color(0xFF991B1B),
          snackPosition: SnackPosition.BOTTOM,
        );
      },
    ).execute(
      data: {
        'request_nonce': nonce,
        'email': email,
        'fullName': fullName,
        'device_id': deviceData['device_id'],
        'device_name': deviceData['device_name'],
        'fcm_token': fcmToken,
        'platform': 'android',
      },
    );
  }

  void _resetFlow() {
    _isTruecallerFlowActive = false;
    EasyLoading.dismiss();
  }

  Future<Map<String, String>> _getDeviceData() async {
    final deviceInfo = DeviceInfoPlugin();
    final androidInfo = await deviceInfo.androidInfo;
    return {
      'device_id': androidInfo.id,
      'device_name': "${androidInfo.manufacturer} ${androidInfo.model}",
      'platform': 'android',
    };
  }

  String _extractApiErrorMessage(dynamic errData, dynamic fallbackMsg) {
    if (fallbackMsg != null && fallbackMsg.toString().trim().isNotEmpty) {
      return fallbackMsg.toString().trim();
    }
    if (errData is Map) {
      final msg =
          errData['message'] ??
          errData['error'] ??
          errData['detail'] ??
          errData['data']?['message'];
      if (msg != null && msg.toString().trim().isNotEmpty) {
        return msg.toString().trim();
      }
    }
    if (errData != null &&
        errData.toString().trim().isNotEmpty &&
        errData.toString() != '{}') {
      return errData.toString().trim();
    }
    return 'Truecaller login failed. Please try again.';
  }

  String _generateRandomString(int length) {
    const chars = 'abcdefghijklmnopqrstuvwxyz0123456789';
    final rnd = Random();
    return String.fromCharCodes(
      Iterable.generate(
        length,
        (_) => chars.codeUnitAt(rnd.nextInt(chars.length)),
      ),
    );
  }
}
