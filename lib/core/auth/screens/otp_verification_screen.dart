import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:animate_do/animate_do.dart';
import 'package:merowish/utils/styles.dart';
import 'package:merowish/utils/theme_colors.dart';
import '../controller/otp_verification_controller.dart';

/// Screen-local accent override. The rest of the app keeps
/// ThemeColor.primary / ThemeColor.navy (pink), but this screen matches
/// the indigo/purple reference design, so the accent is scoped here rather
/// than changed globally in theme_colors.dart.
class _Accent {
  static const Color primary = Color(0xFF6C63FF);
  static const Color dark = Color(0xFF4338CA);
}

class OtpVerificationScreen extends StatefulWidget {
  const OtpVerificationScreen({super.key});

  @override
  State<OtpVerificationScreen> createState() => _OtpVerificationScreenState();
}

class _OtpVerificationScreenState extends State<OtpVerificationScreen> {
  late OtpVerificationController controller;
  final List<TextEditingController> _textControllers = List.generate(
    4,
    (_) => TextEditingController(),
  );
  final List<FocusNode> _focusNodes = List.generate(4, (_) => FocusNode());

  @override
  void initState() {
    super.initState();
    controller = Get.put(OtpVerificationController());
  }

  @override
  void dispose() {
    for (final c in _textControllers) {
      c.dispose();
    }
    for (final f in _focusNodes) {
      f.dispose();
    }
    super.dispose();
  }

  void _onDigitChanged(int index, String value) {
    if (value.length == 1) {
      controller.setDigit(index, value);
      if (index < 3) {
        _focusNodes[index + 1].requestFocus();
      } else {
        _focusNodes[index].unfocus();
      }
    } else if (value.isEmpty) {
      controller.setDigit(index, '');
      if (index > 0) {
        _focusNodes[index - 1].requestFocus();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ThemeColor.background,
      body: SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Back button
                IconButton(
                  onPressed: () => Get.back(),
                  icon: const Icon(FontAwesomeIcons.arrowLeft, size: 20),
                  padding: EdgeInsets.zero,
                ),
                const SizedBox(height: 16),

                // Phone icon header
                FadeInDown(
                  child: Center(
                    child: Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [_Accent.primary, _Accent.dark],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(18),
                        boxShadow: [
                          BoxShadow(
                            color: _Accent.primary.withOpacity(0.3),
                            blurRadius: 14,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: const Icon(
                        FontAwesomeIcons.mobileScreenButton,
                        color: Colors.white,
                        size: 26,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                // Title
                FadeInDown(
                  delay: const Duration(milliseconds: 100),
                  child: Center(
                    child: Text(
                      'Confirm Your Phone Number',
                      style: header2,
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
                const SizedBox(height: 6),

                // Subtitle with masked number.
                // NOTE: maskedNumber is a plain getter over a non-reactive
                // `late final String` — it never changes after onInit(), so
                // it does NOT need an Obx wrapper. Wrapping a non-observable
                // value in Obx is what throws "improper use of a GetX".
                FadeInDown(
                  delay: const Duration(milliseconds: 150),
                  child: Center(
                    child: Text(
                      'We will send a 4-digit OTP to ${controller.maskedNumber}',
                      style: header5.copyWith(color: ThemeColor.textSecondary),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                // Mobile Number field (read-only with edit icon)
                FadeInUp(
                  delay: const Duration(milliseconds: 200),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Mobile Number', style: header5),
                      const SizedBox(height: 8),
                      Container(
                        decoration: BoxDecoration(
                          color: ThemeColor.white,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: ThemeColor.slate200),
                        ),
                        child: Row(
                          children: [
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                              ),
                              child: Icon(
                                FontAwesomeIcons.phone,
                                size: 15,
                                color: _Accent.primary.withOpacity(0.7),
                              ),
                            ),
                            Expanded(
                              // mobileNumber is also a plain non-reactive
                              // String — no Obx needed here either.
                              child: Text(
                                controller.mobileNumber,
                                style: header5,
                              ),
                            ),
                            // Edit icon => goes back to previous screen
                            IconButton(
                              onPressed: () => Get.back(),
                              icon: Icon(
                                FontAwesomeIcons.penToSquare,
                                size: 15,
                                color: _Accent.primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 28),

                // OTP label with divider lines, like: "—— OTP ——"
                FadeInUp(
                  delay: const Duration(milliseconds: 250),
                  child: Row(
                    children: [
                      Expanded(
                        child: Divider(
                          color: ThemeColor.slate200,
                          thickness: 1,
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: Text(
                          'OTP',
                          style: header6.copyWith(
                            color: ThemeColor.textSecondary,
                            letterSpacing: 1.2,
                          ),
                        ),
                      ),
                      Expanded(
                        child: Divider(
                          color: ThemeColor.slate200,
                          thickness: 1,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // OTP Boxes — tight center-aligned group instead of
                // spaceBetween across the full width.
                FadeInUp(
                  delay: const Duration(milliseconds: 280),
                  child: Center(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: List.generate(4, (index) {
                        return Padding(
                          padding: EdgeInsets.only(right: index == 3 ? 0 : 14),
                          child: _OtpBox(
                            controller: _textControllers[index],
                            focusNode: _focusNodes[index],
                            onChanged: (v) => _onDigitChanged(index, v),
                          ),
                        );
                      }),
                    ),
                  ),
                ),

                // Error message — errorMessage IS an RxString, so Obx is
                // correct here. Shown as plain centered text under the OTP
                // boxes, matching the reference design instead of a boxed
                // banner.
                Obx(() {
                  final err = controller.errorMessage.value;
                  if (err.isEmpty) return const SizedBox(height: 20);
                  return Padding(
                    padding: const EdgeInsets.only(top: 12, bottom: 8),
                    child: Center(
                      child: Text(
                        err,
                        style: header6.copyWith(color: Colors.red.shade600),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  );
                }),

                const SizedBox(height: 8),

                // Timers row — canResend, formattedResend (reads
                // resendSeconds.value), isExpired, and formattedExpiry
                // (reads expirySeconds.value) are all reactive, so this
                // Obx is correct.
                FadeInUp(
                  delay: const Duration(milliseconds: 300),
                  child: Obx(
                    () => Column(
                      children: [
                        // Resend row (only shown if there are remaining sends)
                        if (controller.sendsRemaining.value > 0) ...[
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Resend Code',
                                style: header6.copyWith(
                                  color: ThemeColor.textSecondary,
                                ),
                              ),
                              controller.canResend.value
                                  ? GestureDetector(
                                      onTap: () => controller.resendOtp(),
                                      child: Text(
                                        'Resend Now',
                                        style: header6.copyWith(
                                          color: _Accent.primary,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    )
                                  : Text(
                                      controller.formattedResend,
                                      style: header6.copyWith(
                                        color: _Accent.dark,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                            ],
                          ),
                          const SizedBox(height: 8),
                        ],
                        // Expiry row
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Code Expires In',
                              style: header6.copyWith(
                                color: ThemeColor.textSecondary,
                              ),
                            ),
                            Text(
                              controller.isExpired.value
                                  ? 'Expired'
                                  : controller.formattedExpiry,
                              style: header6.copyWith(
                                color: controller.isExpired.value
                                    ? Colors.red
                                    : _Accent.primary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 28),

                // Verify Button — isLoading is an RxBool, so Obx is correct
                // here.
                FadeInUp(
                  delay: const Duration(milliseconds: 350),
                  child: Obx(
                    () => GestureDetector(
                      onTap: controller.isLoading.value
                          ? null
                          : () => controller.verifyOtp(),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        decoration: BoxDecoration(
                          gradient: controller.isLoading.value
                              ? null
                              : LinearGradient(
                                  colors: [_Accent.primary, _Accent.dark],
                                  begin: Alignment.centerLeft,
                                  end: Alignment.centerRight,
                                ),
                          color: controller.isLoading.value
                              ? ThemeColor.slate400
                              : null,
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: controller.isLoading.value
                              ? []
                              : [
                                  BoxShadow(
                                    color: _Accent.primary.withOpacity(0.3),
                                    blurRadius: 12,
                                    offset: const Offset(0, 6),
                                  ),
                                ],
                        ),
                        child: Center(
                          child: controller.isLoading.value
                              ? const SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.check,
                                      color: Colors.white,
                                      size: 18,
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      'Verify Code',
                                      style: header4.copyWith(
                                        color: Colors.white,
                                      ),
                                    ),
                                  ],
                                ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Single OTP digit input box.
/// Sized down (52x56) and given a lighter, flatter default border so a row
/// of 4 sits close together and reads clearly on small phone widths.
class _OtpBox extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode focusNode;
  final ValueChanged<String> onChanged;

  const _OtpBox({
    required this.controller,
    required this.focusNode,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 52,
      height: 56,
      child: TextField(
        controller: controller,
        focusNode: focusNode,
        textAlign: TextAlign.center,
        maxLength: 1,
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        style: header2.copyWith(letterSpacing: 0),
        onChanged: onChanged,
        decoration: InputDecoration(
          counterText: '',
          filled: true,
          fillColor: ThemeColor.white,
          // Placeholder dash, matching the reference design's empty-state
          // boxes instead of leaving them visually blank.
          hintText: '—',
          hintStyle: header3.copyWith(color: ThemeColor.slate200),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: ThemeColor.slate200, width: 1.2),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: _Accent.primary, width: 2),
          ),
          contentPadding: EdgeInsets.zero,
        ),
      ),
    );
  }
}
