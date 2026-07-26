import 'package:get/get.dart';
import 'package:flutter_network_library/flutter_network_library.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import '../../global/widgets/global_snackbar.dart';

class ForgotPasswordController extends GetxController {
  final mobileNumber = ''.obs;
  final otp = ''.obs;
  final isLoading = false.obs;

  void sendOtp() async {
    if (mobileNumber.isEmpty) return;
    isLoading.value = true;
    EasyLoading.show(status: 'Sending OTP...');
    
    RESTExecutor(
      domain: 'auth',
      label: 'forgot-password-request',
      method: 'POST',
      successCallback: (res) {
        EasyLoading.dismiss();
        final Map? responseData = res.data is Map ? res.data['data'] : null;
        final int? expiresIn = responseData != null
            ? int.tryParse(responseData['expires_in']?.toString() ?? '')
            : null;

        SnackbarComponent.show('OTP Sent', 'Please check your mobile messages.', SnackbarStatusEnum.success);
        Get.toNamed('/otp-verification', arguments: {
          'mobileNumber': mobileNumber.value,
          'flow': 'forgotPassword',
          'expiresIn': expiresIn,
          'redirectBack': Get.arguments is Map ? Get.arguments['redirectBack'] : null,
        });
      },
      errorCallback: (err) {
        EasyLoading.dismiss();
        String msg = 'Failed to send OTP';
        if (err.error['message'] != null) {
          msg = err.error['message'];
        }
        SnackbarComponent.show('Error', msg, SnackbarStatusEnum.error);
      },
    ).execute(data: {'mobileNumber': mobileNumber.value});
    
    isLoading.value = false;
  }
}
