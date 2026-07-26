import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:merowish/core/payment/controller/payment_controller.dart';
import 'package:merowish/utils/styles.dart';
import 'package:merowish/utils/theme_colors.dart';
import 'package:webview_flutter/webview_flutter.dart';

class KhaltiPaymentScreen extends StatefulWidget {
  final Map<dynamic, dynamic> paymentData;
  final String? checkoutId;
  final String? orderId;
  final String? planId;
  final double amount;

  const KhaltiPaymentScreen({
    super.key,
    required this.paymentData,
    this.checkoutId,
    this.orderId,
    this.planId,
    required this.amount,
  });

  @override
  State<KhaltiPaymentScreen> createState() => _KhaltiPaymentScreenState();
}

class _KhaltiPaymentScreenState extends State<KhaltiPaymentScreen> {
  late final WebViewController _controller;
  final PaymentController paymentController = Get.find<PaymentController>();
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _initializeWebViewController();
  }

  void _initializeWebViewController() {
    final successUrl = widget.paymentData['success_url']?.toString() ?? '';
    final failureUrl = widget.paymentData['failure_url']?.toString() ?? '';
    final completeEndpoint =
        widget.paymentData['complete_endpoint']?.toString() ?? '';

    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: (_) => setState(() => _isLoading = true),
          onPageFinished: (_) => setState(() => _isLoading = false),
          onNavigationRequest: (NavigationRequest request) {
            final uri = Uri.parse(request.url);
            debugPrint('[Khalti] Navigating to: ${request.url}');

            // Extract core path from backend successUrl to ensure query-param scrambling doesn't break intercept
            String successPath = '/checkout/success';
            if (successUrl.isNotEmpty) {
              try {
                successPath = Uri.parse(successUrl).path;
              } catch (_) {}
            }

            // Khalti natively uses `/checkout/khalti/callback` for return redirects regardless of generic successUrl overrides in some backend configs.
            final bool isKhaltiCallback =
                uri.path.contains('/checkout/khalti/callback') ||
                uri.path.contains('/checkout/success');
            final bool hasCompletedStatus = request.url.contains(
              'status=Completed',
            );

            // Broadly intercept returning URLs returning back to Merowish after Khalti sandbox/production checkout
            final bool isReturningToApp = uri.host.contains('merowish.com.np');
            final bool hasPidxParams = uri.queryParameters.containsKey('pidx') || uri.queryParameters.containsKey('transaction_id');
            final bool isFailedParams = request.url.contains('status=Expired') || request.url.contains('status=Canceled') || request.url.contains('status=User+canceled');

            if (isFailedParams) {
               // Let the failure intercept grab it below
            } else if ((isReturningToApp && hasPidxParams) || 
                uri.path.contains(successPath) || 
                (successUrl.isNotEmpty && request.url.startsWith(successUrl)) || 
                (isKhaltiCallback && hasCompletedStatus)) {
              debugPrint('[Khalti] Success intercept triggered! Url: ${request.url}');
              _handleSuccessRedirect(request.url, completeEndpoint);
              return NavigationDecision.prevent;
            }

            String failurePath = '/checkout/cancel';
            if (failureUrl.isNotEmpty) {
              try {
                failurePath = Uri.parse(failureUrl).path;
              } catch (_) {}
            }

            if (uri.path.contains(failurePath) ||
                (failureUrl.isNotEmpty && request.url.startsWith(failureUrl))) {
              debugPrint('[Khalti] Failure/cancel intercept triggered!');
              Get.back();
              Get.snackbar(
                'Payment Cancelled',
                'Your Khalti payment was cancelled or failed.',
                backgroundColor: Colors.red.withOpacity(0.1),
                colorText: Colors.red,
              );
              return NavigationDecision.prevent;
            }
            // Final fallback: Prevents the WebView from rendering the naked Merowish frontend website 
            // if Khalti unexpectedly redirects without known query parameters.
            if (isReturningToApp || isFailedParams) {
               debugPrint('[Khalti] Fallback intercept triggered for stray return/failure url: ${request.url}');
               Get.back();
               Get.snackbar(
                 'Payment Stopped',
                 'Payment process exited or failed.',
                 backgroundColor: Colors.orange.withOpacity(0.1),
                 colorText: Colors.orange,
               );
               return NavigationDecision.prevent;
            }

            return NavigationDecision.navigate;
          },
        ),
      );

    _loadPaymentUrl();
  }

  void _loadPaymentUrl() {
    final paymentUrl = widget.paymentData['payment_url']?.toString() ?? '';
    debugPrint('[Khalti] Loading payment URL: $paymentUrl');

    if (paymentUrl.isEmpty) {
      Get.back();
      Get.snackbar(
        'Error',
        'Payment URL is missing.',
        backgroundColor: Colors.red.withOpacity(0.1),
        colorText: Colors.red,
      );
      return;
    }

    _controller.loadRequest(Uri.parse(paymentUrl));
  }

  void _handleSuccessRedirect(String url, String completeEndpoint) {
    debugPrint('[Khalti] Processing redirect URL: $url');
    final uri = Uri.parse(url);
    // Khalti success URL usually contains pidx as a query parameter
    final pidx =
        uri.queryParameters['pidx'] ??
        uri.queryParameters['transaction_id'] ??
        '';
    debugPrint('[Khalti] Extracted pidx/transaction_id: $pidx');

    if (pidx.isEmpty) {
      Get.back();
      Get.snackbar(
        'Error',
        'Payment verification data missing (pidx). Contact support.',
        backgroundColor: Colors.red.withOpacity(0.1),
        colorText: Colors.red,
      );
      return;
    }

    debugPrint(
      '[Khalti] Submitting Khalti verify API with checkout_id: ${widget.checkoutId}, plan_id: ${widget.planId}, pidx: $pidx',
    );
    paymentController.completeKhaltiPayment(
      completeEndpoint: completeEndpoint,
      checkoutId: widget.checkoutId,
      orderId: widget.orderId,
      planId: widget.planId,
      pidx: pidx,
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
          'Khalti Payment',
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
