import 'package:get/get.dart';
import 'package:flutter_network_library/flutter_network_library.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import '../../global/widgets/global_snackbar.dart';

class ResetPasswordController extends GetxController {
  final otp = ''.obs;
  final newPassword = ''.obs;
  final confirmPassword = ''.obs;
  final mobileNumber = ''.obs;
  final isLoading = false.obs;

  @override
  void onInit() {
    super.onInit();
    final dynamic args = Get.arguments;
    if (args is Map) {
      mobileNumber.value = args['mobileNumber'] ?? '';
    } else if (args is String) {
      mobileNumber.value = args;
    }
  }

  void resetPassword() async {
    if (otp.isEmpty || newPassword.isEmpty || confirmPassword.isEmpty) return;
    if (newPassword.value != confirmPassword.value) {
      SnackbarComponent.show(
        'Error',
        'Passwords do not match',
        SnackbarStatusEnum.error,
      );
      return;
    }

    isLoading.value = true;
    EasyLoading.show(status: 'Resetting password...');

    RESTExecutor(
      domain: 'auth',
      label: 'forgot-password-reset',
      method: 'POST',
      successCallback: (res) {
        EasyLoading.dismiss();
        SnackbarComponent.show(
          'Success',
          'Password has been reset.',
          SnackbarStatusEnum.success,
        );
        Get.offAllNamed(
          '/login',
          arguments: {
            'redirectBack': Get.arguments is Map
                ? Get.arguments['redirectBack']
                : null,
          },
        );
      },
      errorCallback: (err) {
        EasyLoading.dismiss();
        String msg = 'Failed to reset password';
        if (err.error['message'] != null) {
          msg = err.error['message'];
        }
        SnackbarComponent.show('Error', msg, SnackbarStatusEnum.error);
      },
    ).execute(
      data: {
        'mobileNumber': mobileNumber.value,
        'otp': otp.value,
        'password': newPassword.value,
        'password_confirmation': confirmPassword.value,
      },
    );

    isLoading.value = false;
  }
}
