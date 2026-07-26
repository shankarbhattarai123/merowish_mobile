import 'dart:io';
import 'dart:convert';
import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:merowish/core/global/widgets/app_button.dart';
import 'package:merowish/core/payment/controller/payment_controller.dart';
import 'package:merowish/utils/styles.dart';
import 'package:merowish/utils/theme_colors.dart';
import 'package:merowish/utils/app_assets.dart';
import 'package:gal/gal.dart';
import 'package:path_provider/path_provider.dart';
import 'package:dio/dio.dart';

class FonepayPaymentScreen extends StatefulWidget {
  final Map<String, dynamic> paymentData;
  final String? checkoutId;
  final String? orderId;
  final String? planId;
  final double amount;

  const FonepayPaymentScreen({
    super.key,
    required this.paymentData,
    this.checkoutId,
    this.orderId,
    this.planId,
    required this.amount,
  });

  @override
  State<FonepayPaymentScreen> createState() => _FonepayPaymentScreenState();
}

class _FonepayPaymentScreenState extends State<FonepayPaymentScreen> {
  final PaymentController paymentController = Get.find<PaymentController>();
  WebSocket? _socket;
  int _wsMessageCount = 0;
  Timer? _timer;
  int _secondsRemaining = 240; // 4 minutes

  @override
  void initState() {
    super.initState();
    _connectWebSocket();
    _startTimer();
  }

  @override
  void dispose() {
    _socket?.close();
    _timer?.cancel();
    super.dispose();
  }

  void _startTimer() {
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_secondsRemaining > 0) {
        if (mounted) {
          setState(() {
            _secondsRemaining--;
          });
        }
      } else {
        _timer?.cancel();
        if (mounted) {
          Get.back();
          Get.snackbar(
            'Session Expired',
            'The QR code has expired. Please try again.',
            backgroundColor: Colors.red.withOpacity(0.1),
            colorText: Colors.red,
            snackPosition: SnackPosition.BOTTOM,
            margin: const EdgeInsets.all(20),
          );
        }
      }
    });
  }

  String _formatTime(int seconds) {
    final int minutes = seconds ~/ 60;
    final int remainingSeconds = seconds % 60;
    return '$minutes:${remainingSeconds.toString().padLeft(2, '0')}';
  }

  Future<void> _connectWebSocket() async {
    final String wsUrl = widget.paymentData['websocket_url']?.toString() ?? '';
    if (wsUrl.isEmpty) return;

    try {
      _socket = await WebSocket.connect(wsUrl);
      _socket?.listen(
        (message) {
          debugPrint('Fonepay WS Ping: $message');
          try {
            final Map<String, dynamic> data = jsonDecode(message.toString());
            if (data.containsKey('transactionStatus')) {
              final Map<String, dynamic> txData = jsonDecode(
                data['transactionStatus'].toString(),
              );
              final String state =
                  txData['message']?.toString().toUpperCase() ?? '';

              if (state == 'VERIFIED') {
                // This is the initial connection handshake acknowledging the QR is active. Do nothing.
                debugPrint('Fonepay WS: Handshake verified securely.');
              } else if (state == 'SCANNED' ||
                  state == 'INITIATED' ||
                  state == 'PENDING') {
                // The physical QR was successfully scanned by the User's Phone camera.
                // We lock the UI map immediately preventing duplicate flows natively until Fonepay confirms.
                Get.snackbar(
                  'QR Scanned',
                  'Please enter your PIN and complete the payment on your device.',
                  backgroundColor: Colors.blue.withOpacity(0.1),
                  colorText: Colors.blue,
                );
                EasyLoading.show(
                  status:
                      'Processing Payment...\nPlease complete on your phone.',
                  maskType: EasyLoadingMaskType.black,
                );
              } else if (state == 'SUCCESS' ||
                  state == 'COMPLETED' ||
                  state == 'PAID') {
                // The transaction is officially successful. We automatically trigger the backend callback natively!
                _verifyPayment();
              } else if (state == 'FAILED' || state == 'CANCELLED') {
                // User cancelled or payment failed locally natively.
                EasyLoading.dismiss();
                Get.snackbar(
                  'Payment Failed',
                  'The transaction was cancelled or failed. Please try again.',
                  backgroundColor: Colors.red.withOpacity(0.1),
                  colorText: Colors.red,
                );
              } else {
                // Unknown nested payload, default fallback logic locking trace natively
                EasyLoading.dismiss();
                _verifyPayment();
              }
            }
          } catch (e) {
            debugPrint('Fonepay WS Parsing Truncated: $e');
            _wsMessageCount++;
            if (_wsMessageCount > 1) {
              _verifyPayment();
            }
          }
        },
        onError: (error) {
          debugPrint('Fonepay WebSocket error: $error');
        },
      );
    } catch (e) {
      debugPrint('Fonepay WebSocket Connection Failed: $e');
    }
  }

  void _verifyPayment() {
    final prn = widget.paymentData['prn']?.toString() ?? '';

    if (prn.isEmpty) {
      Get.snackbar(
        'Error',
        'Payment Reference Number (PRN) is missing.',
        backgroundColor: Colors.red.withOpacity(0.1),
        colorText: Colors.red,
      );
      return;
    }

    paymentController.completeFonepayPayment(
      prn: prn,
      checkoutId: widget.checkoutId,
      orderId: widget.orderId,
      planId: widget.planId,
    );
  }

  Future<void> _downloadQR() async {
    final String qrUrl = widget.paymentData['qr_message']?.toString() ?? '';
    if (qrUrl.isEmpty) return;

    EasyLoading.show(status: 'Saving QR...');
    try {
      debugPrint('[Fonepay] Attempting to download QR from: $qrUrl');
      
      final response = await Dio().get<List<int>>(
        qrUrl,
        options: Options(
          responseType: ResponseType.bytes,
          receiveTimeout: const Duration(seconds: 15),
          sendTimeout: const Duration(seconds: 15),
        ),
      );

      if (response.statusCode != 200 || response.data == null) {
        throw Exception('Failed to download image: ${response.statusCode}');
      }

      final bytes = Uint8List.fromList(response.data!);
      if (bytes.isEmpty) {
        throw Exception('Downloaded image is empty');
      }

      // Save to Gallery using bytes for better reliability
      await Gal.putImageBytes(bytes, name: 'fonepay_qr_${DateTime.now().millisecondsSinceEpoch}');

      // Also try to save to temp file for the "Downloads" fallback if requested
      if (Platform.isAndroid) {
        try {
          final tempDir = await getTemporaryDirectory();
          final String fileName = 'fonepay_qr_${DateTime.now().millisecondsSinceEpoch}.png';
          final String path = '${tempDir.path}/$fileName';
          final file = File(path);
          await file.writeAsBytes(bytes);

          // Try standard Downloads directory
          final downloadsDir = Directory('/storage/emulated/0/Download');
          if (await downloadsDir.exists()) {
            await file.copy('${downloadsDir.path}/$fileName');
            debugPrint('[Fonepay] Copied to Downloads folder: ${downloadsDir.path}/$fileName');
          }
        } catch (e) {
          debugPrint('[Fonepay] Error copying to downloads: $e');
        }
      }

      EasyLoading.showSuccess('QR saved to gallery!');
    } catch (e, stack) {
      debugPrint('[Fonepay] Error downloading QR: $e');
      debugPrint('[Fonepay] StackTrace: $stack');
      EasyLoading.showError('Failed to save QR: ${e.toString()}');
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final String qrMessage = widget.paymentData['qr_message']?.toString() ?? '';
    final String prn = widget.paymentData['prn']?.toString() ?? 'N/A';

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0F172A) : ThemeColor.slate50,
      appBar: AppBar(
        backgroundColor: isDark ? const Color(0xFF0F172A) : ThemeColor.white,
        elevation: 0,
        surfaceTintColor: isDark ? const Color(0xFF0F172A) : ThemeColor.white,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back_ios_new_rounded,
            color: isDark ? ThemeColor.white : ThemeColor.slate800,
            size: 20,
          ),
          onPressed: () => Get.back(),
        ),
        title: Text(
          'Fonepay Checkout',
          style: header3.copyWith(
            color: isDark ? ThemeColor.white : ThemeColor.slate800,
          ),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const SizedBox(height: 8),

              // Top Fonepay Brand Identity
              Center(
                child: Container(
                  height: 44,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: ThemeColor.slate200),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.04),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Image.asset(AppAssets.fonepay, fit: BoxFit.contain),
                ),
              ),

              const SizedBox(height: 12),

              // Dynamic QR Generation Block
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: ThemeColor.slate300.withOpacity(
                        isDark ? 0.05 : 0.4,
                      ),
                      blurRadius: 30,
                      offset: const Offset(0, 15),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    // Nepal Rastra Bank Approval Text
                    Text(
                      'नेपाल राष्ट्र बैंकबाट अनुमति प्राप्त',
                      style: header7.copyWith(
                        color: const Color(0xFF64748B),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 8),

                    // Light Yellow Warning Banner
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFFDF0),
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(
                          color: const Color(0xFFFDE047),
                          width: 1,
                        ),
                      ),
                      child: Center(
                        child: Text(
                          'Please Scan & Pay with Other Device',
                          textAlign: TextAlign.center,
                          style: header7.copyWith(
                            color: const Color(0xFFB45309),
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // QR Code Image Container
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: ThemeColor.slate200,
                          width: 1.5,
                        ),
                      ),
                      child: qrMessage.isNotEmpty
                          ? Image.network(
                              qrMessage,
                              height: 180,
                              width: 180,
                              fit: BoxFit.contain,
                              loadingBuilder:
                                  (context, child, loadingProgress) {
                                    if (loadingProgress == null) return child;
                                    return const SizedBox(
                                      height: 180,
                                      width: 180,
                                      child: Center(
                                        child: CircularProgressIndicator(),
                                      ),
                                    );
                                  },
                              errorBuilder: (context, error, stack) =>
                                  const SizedBox(
                                    height: 180,
                                    width: 180,
                                    child: Center(
                                      child: Text(
                                        'Could not load QR from QuickChart',
                                        style: TextStyle(fontSize: 12),
                                      ),
                                    ),
                                  ),
                            )
                          : const SizedBox(
                              height: 180,
                              width: 180,
                              child: Center(child: Text('Failed to load QR')),
                            ),
                    ),
                    const SizedBox(height: 12),

                    // Merchant Name
                    Text(
                      'MEROWISH COM',
                      style: header4.copyWith(
                        color: const Color(0xFF0F172A),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 2),

                    // Terminal ID
                    Text(
                      'Terminal: 2222500004693104',
                      style: header7.copyWith(
                        color: const Color(0xFF64748B),
                        fontWeight: FontWeight.w500,
                        fontSize: 11,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Amount to Pay',
                      style: header8.copyWith(color: ThemeColor.slate500, fontSize: 11),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'रु ${widget.amount.toStringAsFixed(2)}',
                      style: header3.copyWith(
                        color: ThemeColor.indigo600,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: _secondsRemaining < 60
                              ? Colors.red.withOpacity(0.1)
                              : ThemeColor.indigo600.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(
                            color: _secondsRemaining < 60
                                ? Colors.red.withOpacity(0.2)
                                : ThemeColor.indigo600.withOpacity(0.2),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.timer_outlined,
                              size: 16,
                              color: _secondsRemaining < 60
                                  ? Colors.red
                                  : ThemeColor.indigo600,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              _secondsRemaining == 0
                                  ? 'QR Code Expired'
                                  : 'Expires in: ${_formatTime(_secondsRemaining)}',
                              style: header7.copyWith(
                                color: _secondsRemaining < 60
                                    ? Colors.red
                                    : ThemeColor.indigo600,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (_secondsRemaining == 0) ...[
                      const SizedBox(height: 8),
                      Text(
                        'This QR is no longer valid. Please go back and generate a new one.',
                        textAlign: TextAlign.center,
                        style: header8.copyWith(
                          color: Colors.red,
                          fontWeight: FontWeight.w600,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ],
                ),
              ),

              const SizedBox(height: 16),

              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: isDark ? ThemeColor.slate800 : ThemeColor.slate100,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Reference: ',
                      style: header7.copyWith(color: ThemeColor.slate500, fontSize: 11),
                    ),
                    Text(
                      prn,
                      style: header7.copyWith(
                        color: isDark ? Colors.white : ThemeColor.slate800,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.2,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF0F172A) : ThemeColor.slate50,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Obx(
              () => AppButton(
                label: paymentController.isVerifying.value
                    ? 'Verifying Payment...'
                    : 'Click Here After Payment',
                onTap:
                    (paymentController.isVerifying.value ||
                        _secondsRemaining == 0)
                    ? null
                    : _verifyPayment,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Please complete the payment on your device before verifying.',
              textAlign: TextAlign.center,
              style: header8.copyWith(color: ThemeColor.slate400, fontSize: 11),
            ),
          ],
        ),
      ),
    );
  }
}
