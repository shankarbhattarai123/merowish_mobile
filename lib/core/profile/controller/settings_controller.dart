import 'package:flutter/material.dart';
import 'package:flutter_network_library/flutter_network_library.dart';
import 'package:get/get.dart';

class SettingsController extends GetxController {
  final RxBool isLoading = false.obs;
  final RxBool isCreatingTicket = false.obs;

  final RxString supportPhone = '9779845925880'.obs;
  final RxString phoneNumber = '9779845925880'.obs;
  final RxString whatsappUrl = 'https://msng.link/wa/9779845925880'.obs;
  final RxString supportEmail = 'Merowish Intl. Logistic'.obs;
  final RxString email = 'support@merowish.com'.obs;
  final RxList<Map<String, String>> faqs = <Map<String, String>>[].obs;

  @override
  void onInit() {
    super.onInit();
    // Initialize default FAQs
    faqs.value = [
      {
        'question': 'Full Cash On Delivery - COD',
        'answer':
            'We Offer Full Cash on Delivery Facilities as well with a Credit Value Threshold along with your Respective Membership Plan',
      },
      {
        'question': '10% Advance For Orders',
        'answer':
            '10% Advance is the Token Amount which will be collected as Order Confirmation Amount as you know this is International Shipment we have to Pay to Online Sellers 100% on Your Behalf. 1st Time in Nepal we had introduced this Partial Payment Facilities.',
      },
      {
        'question': 'Payment Options',
        'answer':
            'We have Integrated payment facilities with Esewa & Khalti Payment Gateways',
      },
      {
        'question': 'Home Delivery',
        'answer':
            'Yes, We Provide Free Door Step Home Delivery All Over Nepal in Major Cities',
      },
      {
        'question': 'Delivery Timeline',
        'answer': 'Amazon Delivery In Nepal within 5-7 Working Days',
      },
      {
        'question': 'How to Order?',
        'answer':
            'Just, share the product link which you wish to Buy. Rest of all our team will handle it',
      },
      {
        'question': 'Cost Calculator',
        'answer':
            'We Have Totally Transparent Cost Calculator System without any hidden charges.',
      },
    ];
    fetchSettings();
  }

  Future<void> fetchSettings() async {
    isLoading.value = true;
    try {
      await RESTExecutor(
        domain: 'settings',
        label: 'show',
        method: 'GET',
        successCallback: (res) {
          final Map raw = res.data is Map ? res.data as Map : {};
          final Map data = raw.containsKey('data') && raw['data'] is Map
              ? raw['data'] as Map
              : raw;

          if (data.containsKey('support_phone')) {
            supportPhone.value = data['support_phone']?.toString() ?? '';
          }
          if (data.containsKey('phone_number')) {
            phoneNumber.value = data['phone_number']?.toString() ?? '';
          }
          if (data.containsKey('whatsapp_url')) {
            whatsappUrl.value = data['whatsapp_url']?.toString() ?? '';
          }
          if (data.containsKey('support_email')) {
            supportEmail.value = data['support_email']?.toString() ?? '';
          }
          if (data.containsKey('email')) {
            email.value = data['email']?.toString() ?? '';
          }

          if (data.containsKey('faqs') && data['faqs'] is List) {
            final List rawFaqs = data['faqs'] as List;
            final List<Map<String, String>> parsedFaqs = [];
            for (var f in rawFaqs) {
              if (f is Map) {
                parsedFaqs.add({
                  'question': f['question']?.toString() ?? '',
                  'answer': f['answer']?.toString() ?? '',
                });
              }
            }
            if (parsedFaqs.isNotEmpty) {
              faqs.value = parsedFaqs;
            }
          }
        },
        errorCallback: (err) {
          debugPrint('Failed to fetch app settings: ${err.error}');
        },
      ).execute();
    } catch (e) {
      debugPrint('Failed to fetch settings: $e');
    } finally {
      isLoading.value = false;
    }
  }

  Future<bool> createSupportTicket({
    required String email,
    required String fullName,
    required String message,
    String? orderNumber,
  }) async {
    isCreatingTicket.value = true;
    bool success = false;
    try {
      final Map<String, dynamic> body = {
        'email': email,
        'full_name': fullName,
        'message': message,
      };
      if (orderNumber != null && orderNumber.trim().isNotEmpty) {
        body['order_number'] = orderNumber;
      } else {
        body['order_number'] = null;
      }

      await RESTExecutor(
        domain: 'support',
        label: 'tickets-store',
        method: 'POST',
        successCallback: (res) {
          success = true;
        },
        errorCallback: (err) {
          final msg = err.error['message'] ?? 'Failed to submit ticket';
          Get.snackbar(
            'Error',
            msg.toString(),
            snackPosition: SnackPosition.BOTTOM,
            backgroundColor: const Color(0xFFFFEBEE),
            colorText: const Color(0xFFC62828),
          );
        },
      ).execute(data: body);
    } catch (e) {
      debugPrint('Failed to submit ticket: $e');
      Get.snackbar(
        'Error',
        'Failed to submit ticket: $e',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFFFFEBEE),
        colorText: const Color(0xFFC62828),
      );
    } finally {
      isCreatingTicket.value = false;
    }
    return success;
  }
}
