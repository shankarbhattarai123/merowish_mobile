import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:merowish/core/payment/controller/payment_controller.dart';
import 'package:merowish/utils/styles.dart';
import 'package:merowish/utils/theme_colors.dart';
import 'package:webview_flutter/webview_flutter.dart';

class EsewaPaymentScreen extends StatefulWidget {
  final Map<dynamic, dynamic> paymentData;
  final String? checkoutId;
  final String? orderId;
  final String? planId;
  final double amount;

  const EsewaPaymentScreen({
    super.key,
    required this.paymentData,
    this.checkoutId,
    this.orderId,
    this.planId,
    required this.amount,
  });

  @override
  State<EsewaPaymentScreen> createState() => _EsewaPaymentScreenState();
}

class _EsewaPaymentScreenState extends State<EsewaPaymentScreen> {
  late final WebViewController _controller;
  final PaymentController paymentController = Get.find<PaymentController>();
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _initializeWebViewController();
  }

  void _initializeWebViewController() {
    // API response is nested under 'payment' key
    final paymentMap =
        (widget.paymentData['payment'] as Map?)?.cast<String, dynamic>() ??
        widget.paymentData.cast<String, dynamic>();

    final successUrl = paymentMap['success_url']?.toString() ?? '';
    final failureUrl = paymentMap['failure_url']?.toString() ?? '';
    final completeEndpoint =
        widget.paymentData['complete_endpoint']?.toString() ?? '';

    debugPrint('[eSewa] success_url: $successUrl');
    debugPrint('[eSewa] failure_url: $failureUrl');
    debugPrint('[eSewa] complete_endpoint: $completeEndpoint');

    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: (_) => setState(() => _isLoading = true),
          onPageFinished: (_) => setState(() => _isLoading = false),
          onNavigationRequest: (NavigationRequest request) {
            debugPrint('[eSewa] Navigating to: ${request.url}');

            if (successUrl.isNotEmpty && request.url.contains(successUrl)) {
              _handleSuccessRedirect(request.url, completeEndpoint);
              return NavigationDecision.prevent;
            }

            if (failureUrl.isNotEmpty && request.url.contains(failureUrl)) {
              Get.back();
              Get.snackbar(
                'Payment Cancelled',
                'Your eSewa payment was cancelled or failed.',
                backgroundColor: Colors.red.withOpacity(0.1),
                colorText: Colors.red,
              );
              return NavigationDecision.prevent;
            }

            return NavigationDecision.navigate;
          },
        ),
      );

    _loadPaymentWithForm(paymentMap);
  }

  void _loadPaymentWithForm(Map<String, dynamic> paymentMap) {
    final paymentUrl = paymentMap['endpoint']?.toString() ?? '';

    if (paymentUrl.isEmpty) {
      Get.back();
      Get.snackbar('Error', 'eSewa payment endpoint is missing.');
      return;
    }

    // eSewa v2: signed_field_names is ALWAYS these three, in this order
    const signedFieldNames = 'total_amount,transaction_uuid,product_code';

    final totalAmount = paymentMap['total_amount']?.toString() ?? '0';
    final transactionUuid = paymentMap['transaction_uuid']?.toString() ?? '';
    final productCode = paymentMap['product_code']?.toString() ?? '';
    final signature = paymentMap['signature']?.toString() ?? '';

    debugPrint('[eSewa] POST to: $paymentUrl');
    debugPrint('[eSewa] total_amount: $totalAmount');
    debugPrint('[eSewa] transaction_uuid: $transactionUuid');
    debugPrint('[eSewa] product_code: $productCode');
    debugPrint('[eSewa] signed_field_names: $signedFieldNames');
    debugPrint('[eSewa] signature: $signature');

    // Only send the fields eSewa v2 expects — nothing more, nothing less
    final fields = <String, String>{
      'amount': paymentMap['amount']?.toString() ?? totalAmount,
      'tax_amount': paymentMap['tax_amount']?.toString() ?? '0',
      'total_amount': totalAmount,
      'transaction_uuid': transactionUuid,
      'product_code': productCode,
      'product_service_charge':
          paymentMap['product_service_charge']?.toString() ?? '0',
      'product_delivery_charge':
          paymentMap['product_delivery_charge']?.toString() ?? '0',
      'success_url': paymentMap['success_url']?.toString() ?? '',
      'failure_url': paymentMap['failure_url']?.toString() ?? '',
      'signed_field_names': signedFieldNames, // hardcoded — always the same
      'signature': signature,
    };

    final inputs = fields.entries
        .map((e) => '<input type="hidden" name="${e.key}" value="${e.value}">')
        .join('\n');

    final html =
        '''
    <html>
      <head><title>Redirecting to eSewa...</title></head>
      <body onload="document.forms[0].submit()">
        <form action="$paymentUrl" method="POST">
          $inputs
        </form>
        <p style="font-family:sans-serif;text-align:center;margin-top:40px;color:#666;">
          Redirecting to eSewa...
        </p>
      </body>
    </html>
  ''';

    _controller.loadHtmlString(html);
  }

  void _handleSuccessRedirect(String url, String completeEndpoint) {
    debugPrint('[eSewa] Success redirect URL: $url');

    final uri = Uri.parse(url);

    // eSewa incorrectly appends `?data=` even if a `?` already exists in the callback URL.
    // standard `Uri.parse` fails to extract it. We must extract manually.
    String? encodedData;
    if (url.contains('?data=')) {
      encodedData = url.split('?data=').last;
    } else if (url.contains('&data=')) {
      encodedData = url.split('&data=').last;
    } else {
      encodedData = uri.queryParameters['data'];
    }

    String? refId;
    String? transactionUuid;

    if (encodedData != null && encodedData.isNotEmpty) {
      try {
        final decodedString = utf8.decode(base64.decode(encodedData));
        final Map<String, dynamic> decodedJson = json.decode(decodedString);
        refId = decodedJson['transaction_code']?.toString();
        transactionUuid = decodedJson['transaction_uuid']?.toString();
      } catch (e) {
        debugPrint('[eSewa] Failed to decode data: $e');
      }
    } else {
      refId = uri.queryParameters['refId'];
      transactionUuid = uri.queryParameters['oid'];
    }

    final paymentMap =
        (widget.paymentData['payment'] as Map?)?.cast<String, dynamic>() ??
        widget.paymentData.cast<String, dynamic>();

    transactionUuid ??= paymentMap['transaction_uuid']?.toString();

    if (refId == null || refId.isEmpty) {
      Get.back();
      Get.snackbar(
        'Error',
        'Payment verification data missing. No reference ID found.',
        duration: const Duration(seconds: 5),
      );
      return;
    }

    debugPrint(
      '[eSewa] Submitting complete with checkout_id: ${widget.checkoutId}, plan_id: ${widget.planId}, ref_id: $refId, uuid: $transactionUuid',
    );

    paymentController.completeEsewaPayment(
      completeEndpoint: completeEndpoint,
      checkoutId: widget.checkoutId,
      orderId: widget.orderId,
      planId: widget.planId,
      refId: refId,
      transactionUuid: transactionUuid ?? '',
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        surfaceTintColor: Colors.white,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            color: ThemeColor.slate800,
            size: 20,
          ),
          onPressed: () => Get.back(),
        ),
        title: Text(
          'eSewa Payment',
          style: header3.copyWith(color: ThemeColor.slate800),
        ),
        centerTitle: true,
      ),
      body: Stack(
        children: [
          WebViewWidget(controller: _controller),
          if (_isLoading)
            const Center(
              child: CircularProgressIndicator(color: ThemeColor.primary),
            ),
        ],
      ),
    );
  }
}
