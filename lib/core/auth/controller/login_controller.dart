import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:jwt_decoder/jwt_decoder.dart';
import 'package:get/get.dart' hide Response;
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:get_storage/get_storage.dart';
import 'package:flutter_network_library/flutter_network_library.dart';
import 'auth_controller.dart';
import 'truecaller_controller.dart';
import '../../global/widgets/global_snackbar.dart';

import 'dart:io';
import 'package:flutter/services.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:merowish/core/notification/service/notification_service.dart';
import 'package:firebase_auth/firebase_auth.dart';

class LoginController extends GetxController {
  final RxMap<String, dynamic> formData = <String, dynamic>{}.obs;
  final RxBool _obscurePassword = true.obs;
  bool get obscurePassword => _obscurePassword.value;

  final GetStorage _storage = GetStorage();

  void updateFormData(String key, dynamic value) {
    formData[key] = value;
  }

  void togglePasswordVisibility() {
    _obscurePassword.value = !_obscurePassword.value;
  }

  final RxBool isLoading = false.obs;

  Future<void> login() async {
    if (isLoading.value) return;
    isLoading.value = true;
    EasyLoading.show(status: 'Logging in...');

    try {
      final email = (formData['email'] as String).trim().toLowerCase();
      final password = formData['password'] as String;

      // Get Device Info
      final deviceInfo = DeviceInfoPlugin();
      String deviceId = 'unknown';
      String deviceName = 'unknown';
      String platform = Platform.isAndroid ? 'android' : 'ios';

      if (Platform.isAndroid) {
        final androidInfo = await deviceInfo.androidInfo;
        deviceId = androidInfo.id;
        deviceName = '${androidInfo.manufacturer} ${androidInfo.model}';
      } else if (Platform.isIOS) {
        final iosInfo = await deviceInfo.iosInfo;
        deviceId = iosInfo.identifierForVendor ?? 'unknown';
        deviceName = iosInfo.name;
      }

      // Get FCM Token
      String fcmToken = 'no_token';
      if (Get.isRegistered<NotificationService>()) {
        fcmToken =
            await Get.find<NotificationService>().getToken() ?? 'no_token';
      }

      // Note: Use your actual login endpoint.
      // Based on leadnest style, it uses manual http post for token sync.
      final response = await http
          .post(
            Uri.https('merowish.com.np', '/api/v1/auth/login'),
            headers: {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
              'User-Agent':
                  'Mozilla/5.0 (Linux; Android 13; SM-G991B) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/112.0.0.0 Mobile Safari/537.36',
            },
            body: json.encode({
              'mobileNumber': email,
              'password': password,
              'device_id': deviceId,
              'device_name': deviceName,
              'fcm_token': fcmToken,
              'platform': platform,
            }),
          )
          .timeout(const Duration(seconds: 30));

      if (response.statusCode >= 200 && response.statusCode < 300) {
        // Safe check for JSON format
        if (!response.body.trim().startsWith('{') &&
            !response.body.trim().startsWith('[')) {
          EasyLoading.dismiss();
          _handleLoginError(
            'The network is intercepting your requests (received HTML instead of JSON). Please check your internet or disable any VPN/Proxy.',
          );
          return;
        }

        final data = json.decode(response.body);
        final innerData = data['data'];
        if (innerData is Map && innerData.containsKey('token')) {
          final token = innerData['token'];
          if (token != null && token.toString().isNotEmpty) {
            await _storage.write(
              'token',
              token,
            ); // Use 'token' consistent with AuthController
            await _storage.write('isLoggedIn', true);

            try {
              final auth = NetworkRequestMaker.authenticator;
              if (auth != null) {
                // Sync with the format expected by the network library
                final syncData = {'access_token': token, 'data': data};

                await auth.cache?.complete(
                  auth.getKey(),
                  success: true,
                  data: syncData,
                  rawData: response.body,
                  statusCode: response.statusCode,
                );
              }
            } catch (e) {
              print('Failed to sync token with network library: $e');
            }

            // Sync AuthController state AFTER network library is ready
            if (Get.isRegistered<AuthController>()) {
              Get.find<AuthController>().checkLoginState();
            }

            EasyLoading.dismiss();
            SnackbarComponent.show(
              'Success',
              'Logged in successfully',
              SnackbarStatusEnum.success,
            );
            if (Get.arguments != null && Get.arguments['redirectBack'] == true) {
              Get.until((route) =>
                  route.settings.name != '/login' &&
                  route.settings.name != '/signup' &&
                  route.settings.name != '/forgot-password' &&
                  route.settings.name != '/reset-password');
            } else {
              Get.offAllNamed('/main');
            }
          } else {
            EasyLoading.dismiss();
            _handleLoginError('Token is empty');
          }
        } else {
          EasyLoading.dismiss();
          _handleLoginError('Invalid response format: Missing token in data');
        }
      } else {
        EasyLoading.dismiss();
        String message = 'Invalid email or password';
        try {
          // Safe check for JSON format in error response too
          if (response.body.trim().startsWith('{') ||
              response.body.trim().startsWith('[')) {
            final errorBody = json.decode(response.body);
            if (errorBody['message'] != null) {
              message = errorBody['message'];
            } else if (errorBody['detail'] != null) {
              if (errorBody['detail'] is String) {
                message = errorBody['detail'];
              } else if (errorBody['detail'] is List) {
                message = (errorBody['detail'] as List).first['msg'] ?? message;
              }
            }
          } else {
            message = 'Server Error: Received unexpected response format.';
          }
        } catch (_) {}
        _handleLoginError(message);
      }
    } catch (e) {
      EasyLoading.dismiss();
      // Only show raw error if it's not a common network issue we want to phrase better
      String err = e.toString();
      if (err.contains('Failed host lookup')) {
        err = 'No internet connection or server unreachable.';
      } else if (err.contains('HandshakeException')) {
        err = 'Security certificate error. Please check your device date/time.';
      }
      _handleLoginError(err);
    } finally {
      isLoading.value = false;
      EasyLoading.dismiss();
    }
  }

  void _handleLoginError(String message) {
    SnackbarComponent.show('Login Failed', message, SnackbarStatusEnum.error);
  }

  /// Safe helper: finds or lazily creates AuthController without crashing.
  AuthController _getOrPutAuthController() {
    if (!Get.isRegistered<AuthController>()) {
      Get.put(AuthController());
    }
    return Get.find<AuthController>();
  }

  Future<void> socialLogin(String provider) async {
    debugPrint('LOGIN_CONTROLLER: socialLogin clicked for $provider');

    // ─── GOOGLE ────────────────────────────────────────────────────────────────
    if (provider == 'google') {
      isLoading.value = true;
      EasyLoading.show(status: 'Connecting to Google...');

      try {
        final authController = _getOrPutAuthController();
        final result = await authController.signInWithGoogle();

        // User cancelled – silently dismiss, no error snackbar
        if (result == null) return;

        final idToken = result['idToken'];

        final deviceInfo = DeviceInfoPlugin();
        String deviceId = 'unknown';
        String deviceName = 'unknown';

        if (Platform.isAndroid) {
          final info = await deviceInfo.androidInfo;
          deviceId = info.id;
          deviceName = '${info.manufacturer} ${info.model}';
        } else if (Platform.isIOS) {
          final info = await deviceInfo.iosInfo;
          deviceId = info.identifierForVendor ?? 'unknown';
          deviceName = info.name;
        }

        String fcmToken = 'no_token';
        if (Get.isRegistered<NotificationService>()) {
          fcmToken =
              await Get.find<NotificationService>().getToken() ?? 'no_token';
        }

        final response = await http
            .post(
              Uri.https('merowish.com.np', '/api/v1/auth/google/login'),
              headers: {
                'Content-Type': 'application/json',
                'Accept': 'application/json',
              },
              body: json.encode({
                'credential': idToken,
                'platform': Platform.isAndroid ? 'android' : 'ios',
                'device_id': deviceId,
                'device_name': deviceName,
                'fcm_token': fcmToken,
                'remember': true,
                'refercode': '',
              }),
            )
            .timeout(const Duration(seconds: 30));

        if (response.statusCode >= 200 && response.statusCode < 300) {
          final Map<String, dynamic> responseData = json.decode(response.body);
          final Map<String, dynamic>? data = responseData['data'];

          if (data != null && data.containsKey('token')) {
            final String token = data['token'];
            await _storage.write('token', token);
            await _storage.write('isLoggedIn', true);

            if (Get.isRegistered<AuthController>()) {
              final ac = Get.find<AuthController>();
              ac.isLoggedIn.value = true;
              await ac.checkLoginState();
            }

            SnackbarComponent.show(
              'Success',
              'Welcome, ${data['user']?['fullName'] ?? 'User'}!',
              SnackbarStatusEnum.success,
            );
            if (Get.arguments != null && Get.arguments['redirectBack'] == true) {
              Get.until((route) =>
                  route.settings.name != '/login' &&
                  route.settings.name != '/signup' &&
                  route.settings.name != '/forgot-password' &&
                  route.settings.name != '/reset-password');
            } else {
              Get.offAllNamed('/main');
            }
          } else {
            _handleLoginError(
              'Could not complete Google sign-in. Please try again.',
            );
          }
        } else {
          String message = 'Google sign-in was declined by the server. Please try again.';
          try {
            if (response.body.trim().startsWith('{') ||
                response.body.trim().startsWith('[')) {
              final errorBody = json.decode(response.body);
              if (errorBody['message'] != null) {
                message = errorBody['message'];
              }
            }
          } catch (_) {}
          _handleLoginError(message);
        }
      } on PlatformException catch (e) {
        // User cancelled or no accounts – don't show error
        final code = e.code.toLowerCase();
        if (code == 'sign_in_cancelled' ||
            code == '12501' ||
            code == 'cancelled' ||
            code == 'cancel' ||
            code == 'network_error' ||
            code == 'sign_in_failed') {
          debugPrint('Google Sign-In cancelled/failed: ${e.code}');
        } else {
          _handleLoginError(
            'Google sign-in is unavailable. Please try another method.',
          );
        }
      } catch (e) {
        final msg = e.toString();
        if (msg.contains('cancel') ||
            msg.contains('Cancel') ||
            msg.contains('dismissed')) {
          debugPrint('Google Sign-In dismissed by user.');
        } else {
          _handleLoginError(
            'Google sign-in is temporarily unavailable. Please try again later.',
          );
        }
      } finally {
        isLoading.value = false;
        EasyLoading.dismiss();
      }

      // ─── APPLE ─────────────────────────────────────────────────────────────────
    } else if (provider == 'apple') {
      isLoading.value = true;
      EasyLoading.show(status: 'Connecting to Apple...');

      try {
        final authController = _getOrPutAuthController();
        final result = await authController.signInWithApple();

        // User cancelled – silently dismiss
        if (result == null) return;

        final deviceInfo = DeviceInfoPlugin();
        String deviceId = 'unknown';
        String deviceName = 'unknown';
        final String platform = Platform.isAndroid ? 'android' : 'ios';

        if (Platform.isAndroid) {
          final info = await deviceInfo.androidInfo;
          deviceId = info.id;
          deviceName = '${info.manufacturer} ${info.model}';
        } else if (Platform.isIOS) {
          final info = await deviceInfo.iosInfo;
          deviceId = info.identifierForVendor ?? 'unknown';
          deviceName = info.name;
        }

        String fcmToken = 'no_token';
        if (Get.isRegistered<NotificationService>()) {
          fcmToken =
              await Get.find<NotificationService>().getToken() ?? 'no_token';
        }

        final userCredential = result['userCredential'];
        final idToken = result['idToken'];
        String? email = result['email'] ?? userCredential?.user?.email;
        final String? givenName = result['givenName'];
        final String? familyName = result['familyName'];
        String? fullName = (givenName != null || familyName != null)
            ? '${givenName ?? ''} ${familyName ?? ''}'.trim()
            : userCredential?.user?.displayName;
        final firebaseToken = await userCredential?.user?.getIdToken();

        // Safe Fallback: Decode Firebase Token and Apple Identity Token using JwtDecoder to capture email & name
        if ((email == null || email.isEmpty) && firebaseToken != null) {
          try {
            final decoded = JwtDecoder.decode(firebaseToken);
            email = decoded['email'];
            fullName ??= decoded['name'];
          } catch (_) {}
        }
        if ((email == null || email.isEmpty) && idToken != null) {
          try {
            final decoded = JwtDecoder.decode(idToken);
            email = decoded['email'];
            fullName ??= decoded['name'];
          } catch (_) {}
        }

        // Parse first and last names from fullName if they are missing
        String? finalFirstName = givenName;
        String? finalLastName = familyName;
        if (fullName != null && (finalFirstName == null || finalLastName == null)) {
          final parts = fullName.split(' ');
          if (parts.isNotEmpty) {
            finalFirstName ??= parts.first;
            if (parts.length > 1) {
              finalLastName ??= parts.sublist(1).join(' ');
            }
          }
        }

        final response = await http
            .post(
              Uri.https('merowish.com.np', '/api/v1/auth/apple/login'),
              headers: {
                'Content-Type': 'application/json',
                'Accept': 'application/json',
              },
              body: json.encode({
                'identity_token': idToken,
                'firebase_token': firebaseToken,
                'email': email,
                'fullName': fullName,
                'first_name': finalFirstName,
                'last_name': finalLastName,
                'device_id': deviceId,
                'device_name': deviceName,
                'fcm_token': fcmToken,
                'platform': platform,
                'refercode': '',
                'full_name': {
                  'familyName': finalLastName,
                  'firstName': finalFirstName,
                  'givenName': finalFirstName,
                  'lastName': finalLastName,
                },
              }),
            )
            .timeout(const Duration(seconds: 30));

        if (response.statusCode >= 200 && response.statusCode < 300) {
          final Map<String, dynamic> responseData = json.decode(response.body);
          final Map<String, dynamic>? data = responseData['data'];

          if (data != null && data.containsKey('token')) {
            final String token = data['token'];
            await _storage.write('token', token);
            await _storage.write('isLoggedIn', true);

            if (Get.isRegistered<AuthController>()) {
              final ac = Get.find<AuthController>();
              ac.isLoggedIn.value = true;
              await ac.checkLoginState();
            }

            SnackbarComponent.show(
              'Success',
              'Welcome, ${data['user']?['fullName'] ?? 'User'}!',
              SnackbarStatusEnum.success,
            );
            if (Get.arguments != null && Get.arguments['redirectBack'] == true) {
              Get.until((route) =>
                  route.settings.name != '/login' &&
                  route.settings.name != '/signup' &&
                  route.settings.name != '/forgot-password' &&
                  route.settings.name != '/reset-password');
            } else {
              Get.offAllNamed('/main');
            }
          } else {
            _handleLoginError(
              'Could not complete Apple sign-in. Please try again.',
            );
          }
        } else {
          String message = 'Apple sign-in was declined by the server. Please try again.';
          try {
            if (response.body.trim().startsWith('{') ||
                response.body.trim().startsWith('[')) {
              final errorBody = json.decode(response.body);
              if (errorBody['message'] != null) {
                message = errorBody['message'];
              }
            }
          } catch (_) {}
          _handleLoginError(message);
        }
      } on PlatformException catch (e) {
        if (e.code == 'cancelled' || e.code == '1001') {
          debugPrint('Apple Sign-In cancelled: ${e.code}');
        } else {
          _handleLoginError(
            'Apple sign-in is unavailable. Please try another method.',
          );
        }
      } catch (e) {
        final msg = e.toString();
        if (msg.contains('cancel') ||
            msg.contains('Cancel') ||
            msg.contains('AuthorizationErrorCode.canceled') ||
            msg.contains('dismissed')) {
          debugPrint('Apple Sign-In dismissed by user.');
        } else {
          _handleLoginError(
            'Apple sign-in is temporarily unavailable. Please try again later.',
          );
        }
      } finally {
        isLoading.value = false;
        EasyLoading.dismiss();
      }

      // ─── FACEBOOK ──────────────────────────────────────────────────────────────
    } else if (provider == 'facebook') {
      isLoading.value = true;
      EasyLoading.show(status: 'Connecting to Facebook...');

      try {
        final authController = _getOrPutAuthController();
        final result = await authController.signInWithFacebook();

        // User cancelled – silently dismiss
        if (result == null) return;

        final accessToken = result['accessToken'];

        final deviceInfo = DeviceInfoPlugin();
        String deviceId = 'unknown';
        String deviceName = 'unknown';
        final String platform = Platform.isAndroid ? 'android' : 'ios';

        if (Platform.isAndroid) {
          final info = await deviceInfo.androidInfo;
          deviceId = info.id;
          deviceName = '${info.manufacturer} ${info.model}';
        } else if (Platform.isIOS) {
          final info = await deviceInfo.iosInfo;
          deviceId = info.identifierForVendor ?? 'unknown';
          deviceName = info.name;
        }

        String fcmToken = 'no_token';
        if (Get.isRegistered<NotificationService>()) {
          fcmToken =
              await Get.find<NotificationService>().getToken() ?? 'no_token';
        }

        final response = await http
            .post(
              Uri.https('merowish.com.np', '/api/v1/auth/facebook/login'),
              headers: {
                'Content-Type': 'application/json',
                'Accept': 'application/json',
              },
              body: json.encode({
                'access_token': accessToken,
                'device_id': deviceId,
                'device_name': deviceName,
                'fcm_token': fcmToken,
                'platform': platform,
                'refercode': '',
              }),
            )
            .timeout(const Duration(seconds: 30));

        if (response.statusCode >= 200 && response.statusCode < 300) {
          final Map<String, dynamic> responseData = json.decode(response.body);
          final Map<String, dynamic>? data = responseData['data'];

          if (data != null && data.containsKey('token')) {
            final String token = data['token'];
            await _storage.write('token', token);
            await _storage.write('isLoggedIn', true);

            if (Get.isRegistered<AuthController>()) {
              final ac = Get.find<AuthController>();
              ac.isLoggedIn.value = true;
              await ac.checkLoginState();
            }

            SnackbarComponent.show(
              'Success',
              'Welcome, ${data['user']?['fullName'] ?? 'User'}!',
              SnackbarStatusEnum.success,
            );
            if (Get.arguments != null && Get.arguments['redirectBack'] == true) {
              Get.until((route) =>
                  route.settings.name != '/login' &&
                  route.settings.name != '/signup' &&
                  route.settings.name != '/forgot-password' &&
                  route.settings.name != '/reset-password');
            } else {
              Get.offAllNamed('/main');
            }
          } else {
            _handleLoginError(
              'Could not complete Facebook sign-in. Please try again.',
            );
          }
        } else {
          String message = 'Facebook sign-in was declined by the server. Please try again.';
          try {
            if (response.body.trim().startsWith('{') ||
                response.body.trim().startsWith('[')) {
              final errorBody = json.decode(response.body);
              if (errorBody['message'] != null) {
                message = errorBody['message'];
              }
            }
          } catch (_) {}
          _handleLoginError(message);
        }
      } on PlatformException catch (e) {
        if (e.code == 'CANCELLED' || e.code == 'cancelled') {
          debugPrint('Facebook Sign-In cancelled: ${e.code}');
        } else {
          _handleLoginError(
            'Facebook sign-in is unavailable. Please try another method.',
          );
        }
      } catch (e) {
        final msg = e.toString();
        if (msg.contains('cancel') ||
            msg.contains('Cancel') ||
            msg.contains('OAuthException') ||
            msg.contains('dismissed')) {
          debugPrint('Facebook Sign-In dismissed by user.');
        } else {
          _handleLoginError(
            'Facebook sign-in is temporarily unavailable. Please try again later.',
          );
        }
      } finally {
        isLoading.value = false;
        EasyLoading.dismiss();
      }

      // ─── TRUECALLER ────────────────────────────────────────────────────────────
    } else if (provider == 'truecaller') {
      try {
        if (!Get.isRegistered<TruecallerController>()) {
          Get.put(TruecallerController());
        }
        final truecallerController = Get.find<TruecallerController>();
        await truecallerController.signIn();
      } catch (e) {
        debugPrint('Truecaller Error: $e');
      }
    }
  }
}
