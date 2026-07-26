import 'dart:async';
import 'dart:math';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:flutter_network_library/flutter_network_library.dart';
import 'package:merowish/models/user_model.dart';
import 'package:merowish/core/profile/controller/address_controller.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart' as g_sign_in;
import 'package:flutter_facebook_auth/flutter_facebook_auth.dart';
import 'package:merowish/core/notification/service/notification_service.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';
import 'package:crypto/crypto.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:mime/mime.dart';
import 'package:merowish/utils/network_config.dart';
import 'package:dio/dio.dart' as dio;
import 'package:merowish/utils/styles.dart';
import 'package:merowish/utils/theme_colors.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';

class AuthController extends GetxController {
  final _auth = FirebaseAuth.instance;
  final _googleSignIn = g_sign_in.GoogleSignIn.instance;
  final _storage = GetStorage();
  var isLoggedIn = false.obs;
  var user = Rxn<UserModel>();

  @override
  void onInit() {
    super.onInit();
    checkLoginState();
  }

  Future<void> checkLoginState() async {
    final token = _storage.read('token');
    debugPrint(
      'AuthController: Checking login state. Token exists: ${token != null}',
    );
    if (token != null) {
      isLoggedIn.value = true;

      final authenticator = NetworkRequestMaker.authenticator;
      if (authenticator != null) {
        await authenticator.cache?.complete(
          authenticator.getKey(),
          data: {'access_token': token},
          success: true,
          statusCode: 200,
        );
      }

      await fetchUserData();
      _syncFcmToken();
    } else {
      isLoggedIn.value = false;
      debugPrint('AuthController: User not logged in.');
    }
  }

  @override
  Future<void> refresh() async {
    debugPrint('AuthController: Refreshing user data and stats...');
    await Future.wait([
      fetchUserData(),
      if (Get.isRegistered<AddressController>())
        Get.find<AddressController>().fetchAddresses(),
    ]);
  }

  Future<void> fetchUserData() async {
    final completer = Completer<void>();
    debugPrint('AuthController: Fetching user data from API...');
    RESTExecutor(
      domain: 'user',
      label: 'me',
      method: 'GET',
      successCallback: (res) {
        if (res.data != null) {
          try {
            final Map<String, dynamic> raw = res.data is Map
                ? res.data as Map<String, dynamic>
                : {};
            final Map<String, dynamic> dataMap =
                raw.containsKey('data') && raw['data'] is Map
                ? Map<String, dynamic>.from(raw['data'])
                : Map<String, dynamic>.from(raw);

            if (raw.containsKey('statistics') &&
                !dataMap.containsKey('statistics')) {
              dataMap['statistics'] = raw['statistics'];
            }
            if (raw.containsKey('stats') && !dataMap.containsKey('stats')) {
              dataMap['stats'] = raw['stats'];
            }

            user.value = UserModel.fromJson(dataMap);
            debugPrint(
              'AuthController: User data updated for ${user.value?.fullName}',
            );
          } catch (e) {
            debugPrint('AuthController: Error parsing user data: $e');
          }
        }
        completer.complete();
      },
      errorCallback: (err) {
        debugPrint(
          'AuthController: Error fetching user data: ${err.toString()}',
        );
        if (err.statusCode == 401) {
          debugPrint('AuthController: 401 Unauthorized - logging out.');
          logout();
        }
        completer.complete();
      },
    ).execute();
    return completer.future;
  }

  Future<void> updateProfile({
    String? fullName,
    String? mobileNumber,
    String? email,
    String? dateOfBirth,
    String? gender,
    File? profileImage,
  }) async {
    final url = 'https://${config.host}/api/v1/me/profile';
    final token = _storage.read('token');
    final currentUser = user.value;

    final String finalName = fullName ?? currentUser?.fullName ?? '';
    final String finalMobile = mobileNumber ?? currentUser?.mobileNumber ?? '';
    final String? finalEmail = email ?? currentUser?.email;
    final String? finalDob = dateOfBirth ?? currentUser?.dateOfBirth;
    final String? finalGender = gender ?? currentUser?.gender;

    String sanitizedMobile = finalMobile.replaceAll(RegExp(r'\D'), '');
    if (sanitizedMobile.length > 10) {
      sanitizedMobile = sanitizedMobile.substring(sanitizedMobile.length - 10);
    }

    final Map<String, dynamic> dataMap = {
      'fullName': finalName,
      'mobileNumber': sanitizedMobile,
    };

    if (finalEmail != null && finalEmail.isNotEmpty) {
      dataMap['email'] = finalEmail;
    }
    if (finalDob != null && finalDob.isNotEmpty) {
      dataMap['dateOfBirth'] = finalDob;
    }
    if (finalGender != null && finalGender.isNotEmpty) {
      dataMap['gender'] = finalGender;
    }

    if (profileImage != null) {
      final mimeType = lookupMimeType(profileImage.path) ?? 'image/jpeg';
      final mimeParts = mimeType.split('/');
      final fileName = profileImage.path.split('/').last;

      dataMap['profilePicture'] = await dio.MultipartFile.fromFile(
        profileImage.path,
        filename: fileName,
        contentType: dio.DioMediaType(mimeParts[0], mimeParts[1]),
      );
    }

    final formData = dio.FormData.fromMap(dataMap);

    debugPrint('--- PROFILE UPDATE REQUEST (DIO PATCH) ---');
    debugPrint('URL: $url');
    debugPrint('Fields: $dataMap');
    debugPrint('------------------------------------------');

    try {
      final dioClient = dio.Dio();
      final response = await dioClient.patch(
        url,
        data: formData,
        options: dio.Options(
          headers: {
            'Authorization': 'Bearer $token',
            'Accept': 'application/json',
            'X-Requested-With': 'XMLHttpRequest',
          },
        ),
      );

      debugPrint('--- PROFILE UPDATE RESPONSE (DIO) ---');
      debugPrint('Status: ${response.statusCode}');
      debugPrint('Body: ${jsonEncode(response.data)}');

      if (response.data != null && response.data['data'] != null) {
        debugPrint(
          'Returned Profile Pic URL: ${response.data['data']['profilePictureUrl']}',
        );
      }
      debugPrint('--------------------------------------');

      if (response.statusCode! >= 200 && response.statusCode! < 300) {
        debugPrint('AuthController: Profile updated successfully');
        await fetchUserData();
      } else {
        throw Exception('Failed to update profile: ${response.statusCode}');
      }
    } catch (e) {
      debugPrint('AuthController: Profile update error: $e');
      if (e is dio.DioException) {
        debugPrint('Dio Error Status: ${e.response?.statusCode}');
        debugPrint('Dio Error Body: ${e.response?.data}');
      }
      rethrow;
    }
  }

  String extractErrorMessage(
    dynamic e, {
    String defaultMsg = 'Failed to update profile',
  }) {
    if (e is dio.DioException) {
      final responseData = e.response?.data;
      if (responseData is Map) {
        if (responseData['errors'] is Map) {
          final errorsMap = responseData['errors'] as Map;
          final messages = <String>[];
          errorsMap.forEach((key, val) {
            if (val is List && val.isNotEmpty) {
              messages.add(val.map((item) => item.toString()).join('\n'));
            } else if (val is String && val.trim().isNotEmpty) {
              messages.add(val.trim());
            }
          });
          if (messages.isNotEmpty) {
            return messages.join('\n');
          }
        }

        if (responseData['message'] != null &&
            responseData['message'].toString().trim().isNotEmpty) {
          return responseData['message'].toString().trim();
        }

        if (responseData['error'] != null &&
            responseData['error'].toString().trim().isNotEmpty) {
          return responseData['error'].toString().trim();
        }
      } else if (responseData is String && responseData.trim().isNotEmpty) {
        return responseData.trim();
      } else if (e.message != null && e.message!.trim().isNotEmpty) {
        return e.message!.trim();
      }
    }

    if (e != null) {
      final str = e.toString().trim();
      if (str.startsWith('Exception: ')) {
        return str.substring(11);
      }
      if (str.isNotEmpty && str != 'null') {
        return str;
      }
    }
    return defaultMsg;
  }

  Future<String> changePassword({
    required String currentPassword,
    required String newPassword,
    required String confirmPassword,
  }) async {
    final completer = Completer<String>();
    RESTExecutor(
      domain: 'user',
      label: 'change-password',
      method: 'PATCH',
      successCallback: (res) {
        completer.complete(
          res.data?['message'] ?? 'Password updated successfully',
        );
      },
      errorCallback: (err) {
        completer.completeError(err);
      },
    ).execute(
      data: {
        'previous_password': currentPassword,
        'password': newPassword,
        'password_confirmation': confirmPassword,
      },
    );
    return completer.future;
  }

  Future<void> logout() async {
    _storage.erase();
    Get.offAllNamed('/login');
  }

  Future<void> deleteAccount() async {
    final context = Get.context;
    if (context == null) return;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    Get.dialog(
      Dialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(28),
        ),
        backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: ThemeColor.error.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.delete_forever_rounded,
                  color: ThemeColor.error,
                  size: 40,
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'Delete Account?',
                style: header2.copyWith(
                  color: theme.colorScheme.onSurface,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Are you sure you want to delete your account? This action is permanent and all your saved addresses, orders, and personal data will be forever deleted.',
                textAlign: TextAlign.center,
                style: header5.copyWith(
                  color: ThemeColor.slate500,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        side: BorderSide(
                          color: isDark ? Colors.white10 : ThemeColor.slate200,
                        ),
                      ),
                      onPressed: () => Get.back(),
                      child: Text(
                        'Cancel',
                        style: header4.copyWith(
                          color: isDark ? Colors.white70 : ThemeColor.slate600,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: ThemeColor.error,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      onPressed: () {
                        Get.back();
                        _processDeleteAccount();
                      },
                      child: Text(
                        'Delete',
                        style: header4.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _processDeleteAccount() async {
    EasyLoading.show(status: 'Deleting account...');
    RESTExecutor(
      domain: 'auth',
      label: 'delete-account',
      method: 'DELETE',
      successCallback: (res) {
        EasyLoading.dismiss();
        _storage.erase();
        Get.snackbar('Success', 'Account deleted successfully.');
        Get.offAllNamed('/login');
      },
      errorCallback: (err) {
        EasyLoading.dismiss();
        Get.snackbar('Error', 'Failed to delete account. Please try again.');
      },
    ).execute();
  }

  Future<Map<String, dynamic>?> signInWithFacebook() async {
    try {
      final LoginResult result = await FacebookAuth.instance.login(
        permissions: ['public_profile', 'email'],
      );

      if (result.status == LoginStatus.success) {
        final AccessToken accessToken = result.accessToken!;

        final OAuthCredential credential = FacebookAuthProvider.credential(
          accessToken.tokenString,
        );

        final UserCredential userCredential = await _auth.signInWithCredential(
          credential,
        );

        return {
          'userCredential': userCredential,
          'accessToken': accessToken.tokenString,
        };
      } else {
        debugPrint('AuthController: Facebook Login Status: ${result.status}');
        debugPrint('AuthController: Facebook Login Message: ${result.message}');
        return null;
      }
    } catch (e) {
      debugPrint('AuthController: Facebook Login Error: $e');
      rethrow;
    }
  }

  Future<Map<String, dynamic>?> signInWithGoogle() async {
    try {
      final googleUser = await _googleSignIn.authenticate();

      final googleAuth = googleUser.authentication;

      final authorizedUser = await googleUser.authorizationClient
          .authorizeScopes([
            'https://www.googleapis.com/auth/userinfo.email',
            'https://www.googleapis.com/auth/userinfo.profile',
            'openid',
          ]);

      final AuthCredential credential = GoogleAuthProvider.credential(
        idToken: googleAuth.idToken,
      );

      final UserCredential userCredential = await _auth.signInWithCredential(
        credential,
      );

      return {
        'userCredential': userCredential,
        'idToken': googleAuth.idToken, // aud = Web Client ID ✅
        'accessToken': authorizedUser.accessToken,
        'email': googleUser.email.isNotEmpty ? googleUser.email : userCredential.user?.email,
        'fullName': (googleUser.displayName != null && googleUser.displayName!.isNotEmpty) ? googleUser.displayName : userCredential.user?.displayName,
      };
    } catch (e) {
      debugPrint('AuthController: Google Sign In Error: $e');
      rethrow;
    }
  }

  Future<Map<String, dynamic>?> signInWithApple() async {
    try {
      final rawNonce = _generateRandomString(32);
      final nonce = sha256.convert(utf8.encode(rawNonce)).toString();

      final appleCredential = await SignInWithApple.getAppleIDCredential(
        scopes: [
          AppleIDAuthorizationScopes.email,
          AppleIDAuthorizationScopes.fullName,
        ],
        nonce: nonce,
      );

      final AuthCredential firebaseCredential = OAuthProvider('apple.com')
          .credential(
            idToken: appleCredential.identityToken,
            accessToken: appleCredential.authorizationCode,
            rawNonce: rawNonce,
          );

      final UserCredential userCredential = await _auth.signInWithCredential(
        firebaseCredential,
      );

      return {
        'userCredential': userCredential,
        'idToken': appleCredential.identityToken,
        'email': appleCredential.email,
        'givenName': appleCredential.givenName,
        'familyName': appleCredential.familyName,
      };
    } catch (e) {
      debugPrint('AuthController: Apple Sign In Error: $e');
      rethrow;
    }
  }

  Future<void> updateFcmToken(String fcmToken) async {
    if (!isLoggedIn.value) return;

    debugPrint('AuthController: Updating FCM Token...');

    final deviceInfo = DeviceInfoPlugin();
    String deviceId = 'unknown';
    String deviceName = 'unknown';
    String platform = Platform.isAndroid ? 'android' : 'ios';

    try {
      if (Platform.isAndroid) {
        final androidInfo = await deviceInfo.androidInfo;
        deviceId = androidInfo.id;
        deviceName = '${androidInfo.manufacturer} ${androidInfo.model}';
      } else if (Platform.isIOS) {
        final iosInfo = await deviceInfo.iosInfo;
        deviceId = iosInfo.identifierForVendor ?? 'unknown';
        deviceName = iosInfo.name;
      }
    } catch (e) {
      debugPrint('Error getting device info for FCM update: $e');
    }

    RESTExecutor(
      domain: 'device',
      label: 'fcm-register',
      method: 'POST',
      successCallback: (res) {
        debugPrint('AuthController: FCM Token updated successfully');
      },
      errorCallback: (err) {
        debugPrint('AuthController: Error updating FCM Token: $err');
      },
    ).execute(
      data: {
        'device_id': deviceId,
        'device_name': deviceName,
        'fcm_token': fcmToken,
        'platform': platform,
      },
    );
  }

  void _syncFcmToken() async {
    try {
      if (Get.isRegistered<NotificationService>()) {
        final token = await Get.find<NotificationService>().getToken();
        if (token != null) {
          updateFcmToken(token);
        }
      }
    } catch (e) {
      debugPrint('AuthController: FCM Sync Error: $e');
    }
  }

  String _generateRandomString(int length) {
    const chars =
        'abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
    final rand = Random();
    return List.generate(
      length,
      (index) => chars[rand.nextInt(chars.length)],
    ).join();
  }
}
