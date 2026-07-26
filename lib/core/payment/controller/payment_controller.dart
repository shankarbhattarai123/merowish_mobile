import 'package:flutter/material.dart';
import 'package:flutter_network_library/flutter_network_library.dart';
import 'package:get/get.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:merowish/core/auth/controller/auth_controller.dart';
import 'package:merowish/core/payment/screens/esewa_payment_screen.dart';
import 'package:merowish/core/payment/screens/khalti_payment_screen.dart';
import 'package:merowish/core/payment/screens/fonepay_payment_screen.dart';
import 'package:merowish/core/profile/controller/membership_controller.dart';
import 'package:merowish/core/cart/controller/cart_controller.dart';

class PaymentController extends GetxController {
  final RxBool isInitializing = false.obs;
  final RxBool isVerifying = false.obs;

  // ── Step 1: Initialize Payment (Generic) ──────────────────────────────────
  Future<void> initializePayment({
    required String paymentMethod,
    required double amount,
    String? checkoutId,
    String? orderId,
    String? planId,
  }) async {
    if (isInitializing.value) return;
    isInitializing.value = true;

    final bool isMembership = planId != null;

    final String label = isMembership
        ? (paymentMethod == 'eSewa'
              ? 'v1.me.membership.plans.payments.esewa.store'
              : paymentMethod == 'Fonepay'
              ? 'v1.me.membership.plans.payments.fonepay.store'
              : 'v1.me.membership.plans.payments.khalti.store')
        : (paymentMethod == 'eSewa'
              ? 'v1.me.checkout.payments.esewa.store'
              : paymentMethod == 'Fonepay'
              ? 'v1.me.checkout.payments.fonepay.store'
              : 'v1.me.checkout.payments.khalti.store');

    final List<String> identifiers = isMembership ? [planId] : [];
    final Map<String, dynamic> reqData = {};
    if (checkoutId != null && checkoutId.isNotEmpty) {
      reqData['checkout_id'] = checkoutId;
    }
    if (orderId != null && orderId.isNotEmpty) {
      reqData['order_id'] = orderId;
    }

    try {
      await RESTExecutor(
        domain: 'payment',
        label: label,
        method: 'POST',
        identifiers: identifiers,
        successCallback: (res) {
          final Map raw = res.data is Map ? res.data as Map : {};
          final Map data = raw.containsKey('data') && raw['data'] is Map
              ? raw['data'] as Map
              : raw;

          final completeEndpoint = data['complete_endpoint']?.toString() ?? '';

          // eSewa uses payment['endpoint'], Khalti uses payment_url
          final String? paymentUrl =
              data['payment_url']?.toString() ??
              (data['payment'] as Map?)?['endpoint']?.toString();

          // Fonepay generates QR messages instead of direct URLs
          if (paymentMethod != 'Fonepay' &&
              (paymentUrl == null || paymentUrl.isEmpty)) {
            Get.snackbar(
              'Payment Error',
              'Could not retrieve payment URL. Response: ${res.data}',
              backgroundColor: Colors.red.withOpacity(0.1),
              colorText: Colors.red,
              duration: const Duration(seconds: 5),
            );
            return;
          }

          if (paymentMethod == 'eSewa') {
            final paymentMap = Map<String, dynamic>.from(
              data['payment'] as Map? ?? {},
            );
            Get.to(
              () => EsewaPaymentScreen(
                paymentData: {
                  ...paymentMap,
                  'payment_url': paymentUrl,
                  'complete_endpoint': completeEndpoint,
                },
                checkoutId: checkoutId,
                orderId: orderId,
                planId: planId,
                amount: amount,
              ),
            );
          } else if (paymentMethod == 'Khalti') {
            Get.to(
              () => KhaltiPaymentScreen(
                paymentData: {
                  'payment_url': paymentUrl,
                  // Try to extract success/failure URLs if they exist, else use defaults
                  'success_url': data['success_url'] ?? '',
                  'failure_url': data['failure_url'] ?? '',
                  'complete_endpoint': completeEndpoint,
                  ...data,
                },
                checkoutId: checkoutId,
                orderId: orderId,
                planId: planId,
                amount: amount,
              ),
            );
          } else if (paymentMethod == 'Fonepay') {
            Get.to(
              () => FonepayPaymentScreen(
                paymentData: Map<String, dynamic>.from(data),
                checkoutId: checkoutId,
                orderId: orderId,
                planId: planId,
                amount: amount,
              ),
            );
          }
        },
        errorCallback: (err) {
          final errData = err.error;
          final msg = (errData['message']?.toString() ?? errData.toString());
          Get.snackbar('Payment Error', msg);
        },
      ).execute(data: reqData);
    } finally {
      isInitializing.value = false;
    }
  }

  // ── Step 2 (eSewa): Complete/verify eSewa payment ──────────────────────────
  Future<void> completeEsewaPayment({
    required String completeEndpoint,
    String? checkoutId,
    String? orderId,
    String? planId,
    required String refId,
    required String transactionUuid,
  }) async {
    if (isVerifying.value) return;
    isVerifying.value = true;

    final bool isMembership = planId != null;
    final String label = isMembership
        ? 'v1.me.membership.plans.payments.esewa.complete'
        : 'v1.me.checkout.payments.esewa.complete';
    final List<String> identifiers = isMembership ? [planId] : [];

    final Map<String, dynamic> reqData = {
      'ref_id': refId,
      'transaction_uuid': transactionUuid,
    };
    if (checkoutId != null && checkoutId.isNotEmpty) {
      reqData['checkout_id'] = checkoutId;
    }
    if (orderId != null && orderId.isNotEmpty) {
      reqData['order_id'] = orderId;
    }

    try {
      await RESTExecutor(
        domain: 'payment',
        label: label,
        method: 'POST',
        identifiers: identifiers,
        successCallback: (res) {
          if (isMembership) {
            // Close the WebView and the Membership Selection Screen
            Get.close(2);

            if (Get.isRegistered<MembershipController>()) {
              Get.find<MembershipController>().fetchMembershipInfo();
            }
            if (Get.isRegistered<AuthController>()) {
              Get.find<AuthController>().fetchUserData();
            }
          } else {
            if (Get.isRegistered<CartController>()) {
              Get.find<CartController>().fetchCart(showLoading: false);
            }
            Get.offAllNamed('/main');
          }

          Get.snackbar(
            'Payment Successful! 🎉',
            isMembership
                ? 'Your premium membership is now active.'
                : 'Your order has been verified and placed successfully.',
            snackPosition: SnackPosition.TOP,
            backgroundColor: const Color(0xFF10B981),
            colorText: Colors.white,
            margin: const EdgeInsets.all(16),
            borderRadius: 16,
            icon: const Icon(
              Icons.check_circle_outline,
              color: Colors.white,
              size: 28,
            ),
            shouldIconPulse: true,
            boxShadows: [
              BoxShadow(
                color: const Color(0xFF10B981).withOpacity(0.4),
                blurRadius: 16,
                offset: const Offset(0, 8),
              ),
            ],
            duration: const Duration(seconds: 4),
          );
        },
        errorCallback: (err) =>
            Get.snackbar('Verification Failed', 'Could not confirm payment.'),
      ).execute(data: reqData);
    } finally {
      isVerifying.value = false;
    }
  }

  // ── Step 2 (Khalti): Complete/verify Khalti payment ────────────────────────
  Future<void> completeKhaltiPayment({
    required String completeEndpoint,
    String? checkoutId,
    String? orderId,
    String? planId,
    required String pidx,
  }) async {
    if (isVerifying.value) return;
    isVerifying.value = true;

    final bool isMembership = planId != null;
    final String label = isMembership
        ? 'v1.me.membership.plans.payments.khalti.verify'
        : 'v1.me.checkout.payments.khalti.verify';
    final List<String> identifiers = isMembership ? [planId] : [];

    final Map<String, dynamic> reqData = {'pidx': pidx};
    if (checkoutId != null && checkoutId.isNotEmpty) {
      reqData['checkout_id'] = checkoutId;
    }
    if (orderId != null && orderId.isNotEmpty) {
      reqData['order_id'] = orderId;
    }

    try {
      await RESTExecutor(
        domain: 'payment',
        label: label,
        method: 'POST',
        identifiers: identifiers,
        successCallback: (res) {
          if (isMembership) {
            // Close the WebView and the Membership Selection Screen
            Get.close(2);

            if (Get.isRegistered<MembershipController>()) {
              Get.find<MembershipController>().fetchMembershipInfo();
            }
            if (Get.isRegistered<AuthController>()) {
              Get.find<AuthController>().fetchUserData();
            }
          } else {
            if (Get.isRegistered<CartController>()) {
              Get.find<CartController>().fetchCart(showLoading: false);
            }
            Get.offAllNamed('/main');
          }

          Get.snackbar(
            'Payment Successful! 🎉',
            isMembership
                ? 'Your premium membership is now active.'
                : 'Your order has been verified and placed successfully.',
            snackPosition: SnackPosition.TOP,
            backgroundColor: const Color(0xFF10B981),
            colorText: Colors.white,
            margin: const EdgeInsets.all(16),
            borderRadius: 16,
            icon: const Icon(
              Icons.check_circle_outline,
              color: Colors.white,
              size: 28,
            ),
            shouldIconPulse: true,
            boxShadows: [
              BoxShadow(
                color: const Color(0xFF10B981).withOpacity(0.4),
                blurRadius: 16,
                offset: const Offset(0, 8),
              ),
            ],
            duration: const Duration(seconds: 4),
          );
        },
        errorCallback: (err) =>
            Get.snackbar('Verification Failed', 'Could not confirm payment.'),
      ).execute(data: reqData);
    } finally {
      isVerifying.value = false;
    }
  }

  // ── Step 3 (Fonepay): Complete/verify Fonepay payment ────────────────────────
  Future<void> completeFonepayPayment({
    required String prn,
    String? checkoutId,
    String? orderId,
    String? planId,
  }) async {
    if (isVerifying.value) return;
    isVerifying.value = true;

    final bool isMembership = planId != null;
    final String label = isMembership
        ? 'v1.me.membership.plans.payments.fonepay.confirm'
        : 'v1.me.checkout.payments.fonepay.confirm';

    final List<String> identifiers = isMembership ? [planId] : [];
    final Map<String, dynamic> reqData = {'prn': prn};
    if (checkoutId != null && checkoutId.isNotEmpty) {
      reqData['checkout_id'] = checkoutId;
    }
    if (orderId != null && orderId.isNotEmpty) {
      reqData['order_id'] = orderId;
    }

    EasyLoading.show(
      status: 'Verifying Payment...',
      maskType: EasyLoadingMaskType.black,
    );

    try {
      await RESTExecutor(
        domain: 'payment',
        label: label,
        method: 'POST',
        identifiers: identifiers,
        successCallback: (res) {
          EasyLoading.dismiss();

          // The API returns HTTP 202 even for pending/failed payments.
          // We MUST check the body fields before treating this as a success.
          final Map<String, dynamic> raw = res.data is Map
              ? Map<String, dynamic>.from(res.data as Map)
              : {};
          final Map<String, dynamic> data =
              raw.containsKey('data') && raw['data'] is Map
              ? Map<String, dynamic>.from(raw['data'] as Map)
              : {};

          final bool completed = data['completed'] == true;
          final String paymentStatus =
              data['payment_status']?.toString().toLowerCase() ?? '';
          final String providerStatus =
              data['provider_status']?.toString().toLowerCase() ?? '';
          final String serverMessage =
              raw['message']?.toString() ?? data['message']?.toString() ?? '';

          // Only proceed as success if backend confirms payment is complete
          if (!completed ||
              paymentStatus == 'pending' ||
              paymentStatus == 'failed' ||
              providerStatus == 'failed') {
            // Payment still pending or failed — show the server's message
            final displayMsg = serverMessage.isNotEmpty
                ? serverMessage
                : 'Payment is still pending. Please complete payment on your phone and try again.';
            Get.snackbar(
              providerStatus == 'failed' ? 'Payment Failed' : 'Payment Pending',
              displayMsg,
              backgroundColor: providerStatus == 'failed'
                  ? Colors.red
                  : Colors.orange,
              colorText: Colors.white,
              snackPosition: SnackPosition.BOTTOM,
              margin: const EdgeInsets.all(16),
              duration: const Duration(seconds: 5),
            );
            return; // Do NOT navigate away or show success
          }

          // ── Payment truly succeeded ──
          if (isMembership) {
            Get.close(2);

            if (Get.isRegistered<MembershipController>()) {
              Get.find<MembershipController>().fetchMembershipInfo();
            }
            if (Get.isRegistered<AuthController>()) {
              Get.find<AuthController>().fetchUserData();
            }
          } else {
            if (Get.isRegistered<CartController>()) {
              Get.find<CartController>().fetchCart(showLoading: false);
            }
            Get.offAllNamed('/main');
          }

          Get.snackbar(
            'Payment Successful! 🎉',
            isMembership
                ? 'Your premium membership is now active.'
                : 'Your order has been verified and placed successfully.',
            snackPosition: SnackPosition.TOP,
            backgroundColor: const Color(0xFF10B981),
            colorText: Colors.white,
            margin: const EdgeInsets.all(16),
            borderRadius: 16,
            icon: const Icon(
              Icons.check_circle_outline,
              color: Colors.white,
              size: 28,
            ),
            shouldIconPulse: true,
            boxShadows: [
              BoxShadow(
                color: const Color(0xFF10B981).withOpacity(0.4),
                blurRadius: 16,
                offset: const Offset(0, 8),
              ),
            ],
            duration: const Duration(seconds: 4),
          );
        },
        errorCallback: (err) {
          EasyLoading.dismiss();
          final errData = err.error ?? {};
          final msg =
              (errData['message']?.toString() ??
              'Could not confirm payment right now. Please try again or check your transaction.');
          Get.snackbar(
            'Verification Pending',
            msg,
            backgroundColor: Colors.orange.withOpacity(0.1),
            colorText: Colors.orange,
          );
        },
      ).execute(data: reqData);
    } finally {
      isVerifying.value = false;
      EasyLoading.dismiss();
    }
  }
}
