import 'package:get/get.dart';
import 'package:merowish/core/auth/controller/auth_controller.dart';

class MainController extends GetxController {
  final currentIndex = 0.obs;
  final isMenuOpen = false.obs;

  @override
  void onInit() {
    super.onInit();
    if (Get.arguments is Map && Get.arguments['index'] != null) {
      try {
        final int targetIndex = int.parse(Get.arguments['index'].toString());
        currentIndex.value = targetIndex;
      } catch (_) {}
    }
  }

  void changeIndex(int index) {
    if (index >= 2) {
      final auth = Get.find<AuthController>();
      if (!auth.isLoggedIn.value) {
        Get.toNamed('/login');
        return;
      }
    }

    if (index != 4) {
      isMenuOpen.value = false;
    }
    currentIndex.value = index;
  }

  void toggleMenu() {
    isMenuOpen.value = !isMenuOpen.value;
  }
}
