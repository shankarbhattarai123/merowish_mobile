import 'package:merowish/utils/styles.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:animate_do/animate_do.dart';
import 'package:merowish/utils/theme_colors.dart';
import '../controller/forgot_password_controller.dart';

class ForgotPasswordScreen extends StatelessWidget {
  const ForgotPasswordScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.put(ForgotPasswordController());

    return Scaffold(
      backgroundColor: ThemeColor.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              IconButton(
                onPressed: () => Get.back(),
                icon: const Icon(FontAwesomeIcons.arrowLeft, size: 20),
              ),
              const SizedBox(height: 20),
              FadeInDown(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Forgot Password?',
                      style: header1,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Enter your mobile number to reset your password',
                      style: header4.copyWith(color: ThemeColor.textSecondary),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 48),
              FadeInUp(
                child: Column(
                  children: [
                    _buildTextField(
                      label: 'Mobile Number',
                      hint: '98XXXXXXXX',
                      icon: FontAwesomeIcons.phone,
                      onChanged: (v) => controller.mobileNumber.value = v,
                    ),
                    const SizedBox(height: 32),
                    GestureDetector(
                      onTap: () => controller.sendOtp(),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(vertical: 18),
                        decoration: BoxDecoration(
                          color: ThemeColor.navy,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Center(
                          child: Text(
                            'Send OTP',
                            style: header4.copyWith(color: ThemeColor.white),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTextField({
    required String label,
    required String hint,
    required IconData icon,
    required Function(String) onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: header5,
        ),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            color: ThemeColor.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: ThemeColor.slate200),
          ),
          child: TextField(
            onChanged: onChanged,
            style: header5,
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: header5.copyWith(color: ThemeColor.textSecondary),
              prefixIcon: Icon(icon, size: 18, color: ThemeColor.primary.withOpacity(0.7)),
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            ),
          ),
        ),
      ],
    );
  }
}
