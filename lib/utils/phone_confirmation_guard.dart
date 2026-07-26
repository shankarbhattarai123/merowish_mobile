import 'package:flutter_network_library/persistor.dart' as network;
import 'package:get/get.dart';

/// Checks whether a failed API response is a 409 phone_confirmation_required
/// error. If yes, navigates to /otp-verification with the signup flow and
/// returns true (caller should skip its own error handling).
/// Returns false for all other errors so normal handling continues.
bool handlePhoneConfirmation(network.Response err) {
  if (err.statusCode != 409) return false;

  final status = err.error['status'];
  if (status != 'phone_confirmation_required') return false;

  // Extract mobile number from the nested phone_confirmation object.
  final phoneConfirmation = err.error['phone_confirmation'];
  String mobileNumber = '';
  if (phoneConfirmation is Map) {
    mobileNumber = (phoneConfirmation['mobileNumber'] ??
            phoneConfirmation['pendingMobileNumber'] ??
            '')
        .toString();
  }
  // Fallback: try top-level mobileNumber
  if (mobileNumber.isEmpty) {
    mobileNumber = (err.error['mobileNumber'] ?? '').toString();
  }

  // Navigate to OTP screen. Guard against double-navigation if already there.
  if (Get.currentRoute != '/otp-verification') {
    Get.toNamed('/otp-verification', arguments: {
      'mobileNumber': mobileNumber,
      'flow': 'signup',
    });
  }

  return true;
}
