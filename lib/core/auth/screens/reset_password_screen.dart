import 'package:merowish/utils/styles.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:animate_do/animate_do.dart';
import 'package:merowish/utils/theme_colors.dart';

import '../controller/reset_password_controller.dart';

class ResetPasswordScreen extends StatelessWidget {
  const ResetPasswordScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.put(ResetPasswordController());

    return Scaffold(
      backgroundColor: ThemeColor.background,
      body: SafeArea(
        child: SingleChildScrollView(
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
                      Text('Reset Password', style: header1),
                      const SizedBox(height: 8),
                      Text(
                        'Enter the OTP sent to your mobile and create a new password',
                        style: header4.copyWith(
                          color: ThemeColor.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 40),
                FadeInUp(
                  child: Column(
                    children: [
                      _buildTextField(
                        label: 'Verification Code (OTP)',
                        hint: '123456',
                        icon: FontAwesomeIcons.key,
                        onChanged: (v) => controller.otp.value = v,
                      ),
                      const SizedBox(height: 20),
                      _buildTextField(
                        label: 'New Password',
                        hint: '••••••••',
                        icon: FontAwesomeIcons.lock,
                        isPassword: true,
                        onChanged: (v) => controller.newPassword.value = v,
                      ),
                      const SizedBox(height: 20),
                      _buildTextField(
                        label: 'Confirm New Password',
                        hint: '••••••••',
                        icon: FontAwesomeIcons.lock,
                        isPassword: true,
                        onChanged: (v) => controller.confirmPassword.value = v,
                      ),
                      const SizedBox(height: 32),
                      Obx(
                        () => GestureDetector(
                          onTap: () => controller.resetPassword(),
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(vertical: 18),
                            decoration: BoxDecoration(
                              color: controller.isLoading.value
                                  ? ThemeColor.slate400
                                  : ThemeColor.navy,
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Center(
                              child: Text(
                                controller.isLoading.value
                                    ? 'Resetting...'
                                    : 'Reset Password',
                                style: header4.copyWith(
                                  color: ThemeColor.white,
                                ),
                              ),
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
      ),
    );
  }

  Widget _buildTextField({
    required String label,
    required String hint,
    required IconData icon,
    bool isPassword = false,
    required Function(String) onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: header5),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            color: ThemeColor.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: ThemeColor.slate200),
          ),
          child: TextField(
            onChanged: onChanged,
            obscureText: isPassword,
            style: header5,
            keyboardType: isPassword
                ? TextInputType.text
                : TextInputType.number,
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: header5.copyWith(color: ThemeColor.textSecondary),
              prefixIcon: Icon(
                icon,
                size: 18,
                color: ThemeColor.primary.withOpacity(0.7),
              ),
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 16,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
