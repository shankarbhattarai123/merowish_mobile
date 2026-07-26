import 'package:get/get.dart';
import 'package:merowish/core/profile/controller/settings_controller.dart';

class OrderUtils {
  static const List<String> quickOrderStores = [
    'amazon',
    'amzn.to', // Amazon short links
    'flipkart',
    'myntra',
    'ajio',
    'nykaa',
  ];

  static bool isQuickOrder(String urlOrName) {
    final lower = urlOrName.toLowerCase().trim();

    // Explicitly exclude variants that are not Quick Order
    if (lower.contains('nykaa fashion')) return false;

    return quickOrderStores.any((store) {
      // Match exact name or domain-style (e.g., nykaa.com)
      return lower == store ||
          lower == '$store.com' ||
          lower == '$store.in' ||
          lower.contains('$store.com') ||
          lower.contains('$store.in');
    });
  }

  static String getWhatsAppNumber() {
    if (Get.isRegistered<SettingsController>()) {
      final settings = Get.find<SettingsController>();
      final phone = settings.supportPhone.value.trim();
      if (phone.isNotEmpty) return phone;
      final num = settings.phoneNumber.value.trim();
      if (num.isNotEmpty) return num;
    }
    return '9779845925880';
  }
}
