import 'package:merowish/utils/styles.dart';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:animate_do/animate_do.dart';
import 'package:merowish/core/auth/controller/signup_controller.dart';
import 'package:merowish/utils/theme_colors.dart';
import 'package:skeletonizer/skeletonizer.dart';
import 'package:flutter/gestures.dart';
import 'package:merowish/core/common/widgets/web_view_screen.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  bool _isLoading = true;
  bool _agreeToTerms = false;

  final nameController = TextEditingController();
  final emailController = TextEditingController();
  final mobileController = TextEditingController();
  final passwordController = TextEditingController();
  final confirmPasswordController = TextEditingController();
  final referCodeController = TextEditingController();

  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(seconds: 1), () {
      if (mounted) setState(() => _isLoading = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final controller = Get.put(SignupController());

    return Scaffold(
      backgroundColor: Colors.white,
      body: Skeletonizer(
        enabled: _isLoading,
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 28.0, vertical: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const SizedBox(height: 10),

                // Square Box Logo
                FadeInDown(
                  duration: const Duration(milliseconds: 600),
                  child: Container(
                    width: 70,
                    height: 70,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [ThemeColor.indigo600, Color(0xFF8B5CF6)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(22),
                      boxShadow: [
                        BoxShadow(
                          color: ThemeColor.indigo600.withOpacity(0.3),
                          blurRadius: 15,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: const Center(
                      child: Icon(
                        Icons.person_add_rounded,
                        color: Colors.white,
                        size: 38,
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 32),

                // Header Texts
                FadeInDown(
                  duration: const Duration(milliseconds: 500),
                  child: Column(
                    children: [
                      Text(
                        'Create Account',
                        style: header1.copyWith(
                          fontSize: 32,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -0.5,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Join Merowish and start shopping globally',
                        style: header5.copyWith(
                          color: ThemeColor.slate500,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 40),

                // Form Fields
                FadeInUp(
                  duration: const Duration(milliseconds: 600),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildTextField(
                        label: 'Full Name',
                        hint: 'Enter your full name',
                        controller: nameController,
                        onChanged: (val) =>
                            controller.updateFormData('fullName', val),
                      ),
                      const SizedBox(height: 20),
                      _buildTextField(
                        label: 'Email Address',
                        hint: 'Enter Email Address',
                        controller: emailController,
                        onChanged: (val) =>
                            controller.updateFormData('email', val),
                      ),
                      const SizedBox(height: 20),
                      _buildTextField(
                        label: 'Mobile Number',
                        hint: 'Enter your mobile number',
                        controller: mobileController,
                        keyboardType: TextInputType.phone,
                        onChanged: (val) =>
                            controller.updateFormData('mobileNumber', val),
                      ),
                      const SizedBox(height: 20),
                      _buildTextField(
                        label: 'Referral Code (Optional)',
                        hint: 'Enter refer code',
                        controller: referCodeController,
                        onChanged: (val) =>
                            controller.updateFormData('refercode', val),
                      ),
                      const SizedBox(height: 20),
                      Obx(
                        () => _buildTextField(
                          label: 'Password',
                          hint: 'Create a password',
                          controller: passwordController,
                          isPassword: true,
                          isObscured: controller.obscurePassword,
                          onChanged: (val) =>
                              controller.updateFormData('password', val),
                          onToggleVisibility: () =>
                              controller.togglePasswordVisibility(),
                        ),
                      ),
                      const SizedBox(height: 20),
                      Obx(
                        () => _buildTextField(
                          label: 'Confirm Password',
                          hint: 'Confirm your password',
                          controller: confirmPasswordController,
                          isPassword: true,
                          isObscured: controller.obscureConfirmPassword,
                          onChanged: (val) => controller.updateFormData(
                            'password_confirmation',
                            val,
                          ),
                          onToggleVisibility: () =>
                              controller.toggleConfirmPasswordVisibility(),
                        ),
                      ),

                      const SizedBox(height: 20),

                      // Terms & Conditions
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(
                            width: 24,
                            height: 24,
                            child: Checkbox(
                              value: _agreeToTerms,
                              onChanged: (val) {
                                setState(() => _agreeToTerms = val!);
                                controller.updateFormData('terms', val);
                              },
                              activeColor: ThemeColor.indigo500,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: RichText(
                              text: TextSpan(
                                text: 'I agree to the ',
                                style: header6.copyWith(
                                  color: ThemeColor.slate600,
                                  fontWeight: FontWeight.w500,
                                ),
                                children: [
                                  TextSpan(
                                    text: 'Terms of Service',
                                    style: header6.copyWith(
                                      color: ThemeColor.indigo600,
                                      fontWeight: FontWeight.bold,
                                    ),
                                    recognizer: TapGestureRecognizer()
                                      ..onTap = () {
                                        Get.to(
                                          () => const WebViewScreen(
                                            url:
                                                'https://merowish.com.np/termsofuse',
                                            title: 'Terms of Service',
                                            isGeneral: true,
                                          ),
                                        );
                                      },
                                  ),
                                  const TextSpan(text: ' and '),
                                  TextSpan(
                                    text: 'Privacy Policy',
                                    style: header6.copyWith(
                                      color: ThemeColor.indigo600,
                                      fontWeight: FontWeight.bold,
                                    ),
                                    recognizer: TapGestureRecognizer()
                                      ..onTap = () {
                                        Get.to(
                                          () => const WebViewScreen(
                                            url:
                                                'https://merowish.com.np/privacypolicy',
                                            title: 'Privacy Policy',
                                            isGeneral: true,
                                          ),
                                        );
                                      },
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 32),

                      // Sign Up Button
                      Obx(
                        () => _buildMainButton(
                          text: controller.isLoading.value
                              ? 'Creating Account...'
                              : 'Sign Up',
                          icon: Icons.person_add_rounded,
                          onTap: () {
                            if (!_agreeToTerms) {
                              Get.snackbar(
                                'Error',
                                'Please agree to terms and conditions',
                              );
                              return;
                            }
                            controller.submitForm();
                          },
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 32),

                // Divider
                FadeInUp(
                  duration: const Duration(milliseconds: 700),
                  child: Row(
                    children: [
                      Expanded(
                        child: Divider(
                          color: ThemeColor.slate200,
                          thickness: 1.5,
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Text(
                          'OR SIGN UP WITH',
                          style: header8.copyWith(
                            color: ThemeColor.slate400,
                            letterSpacing: 1.2,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      Expanded(
                        child: Divider(
                          color: ThemeColor.slate200,
                          thickness: 1.5,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 32),

                // Social Buttons Full Width
                FadeInUp(
                  duration: const Duration(milliseconds: 750),
                  child: Column(
                    children: [
                      _buildSocialButton(
                        icon: FontAwesomeIcons.google,
                        label: 'Continue with Google',
                        iconColor: ThemeColor.googleRed,
                        onTap: () => controller.socialLogin('google'),
                      ),
                      if (Platform.isIOS) ...[
                        const SizedBox(height: 16),
                        _buildSocialButton(
                          icon: FontAwesomeIcons.apple,
                          label: 'Continue with Apple',
                          iconColor: Colors.black,
                          backgroundColor: Colors.white,
                          onTap: () => controller.socialLogin('apple'),
                        ),
                      ],
                      const SizedBox(height: 16),
                      _buildSocialButton(
                        icon: FontAwesomeIcons.facebook,
                        label: 'Continue with Facebook',
                        iconColor: ThemeColor.facebookBlue,
                        textColor: Colors.white,
                        backgroundColor: const Color(0xFF1877F2),
                        onTap: () => controller.socialLogin('facebook'),
                      ),
                      if (Platform.isAndroid) ...[
                        const SizedBox(height: 16),
                        _buildSocialButton(
                          icon: FontAwesomeIcons.phoneFlip,
                          label: 'Continue with Truecaller',
                          iconColor: Colors.white,
                          textColor: Colors.white,
                          backgroundColor: const Color(0xFF112233),
                          onTap: () => controller.socialLogin('truecaller'),
                        ),
                      ],
                    ],
                  ),
                ),

                const SizedBox(height: 40),

                // Footer
                FadeInUp(
                  duration: const Duration(milliseconds: 800),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        "Already have an account? ",
                        style: header6.copyWith(color: ThemeColor.slate500),
                      ),
                      GestureDetector(
                        onTap: () => Get.back(),
                        child: Text(
                          'Sign in',
                          style: header6.copyWith(
                            color: ThemeColor.indigo500,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 40),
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
    required TextEditingController controller,
    bool isPassword = false,
    bool isObscured = false,
    VoidCallback? onToggleVisibility,
    TextInputType keyboardType = TextInputType.text,
    Function(String)? onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: header6.copyWith(
            color: ThemeColor.slate800,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 10),
        Container(
          decoration: BoxDecoration(
            color: const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: ThemeColor.slate200),
          ),
          child: TextField(
            controller: controller,
            obscureText: isPassword && isObscured,
            keyboardType: keyboardType,
            onChanged: onChanged,
            style: header5.copyWith(color: ThemeColor.slate800),
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: header5.copyWith(color: ThemeColor.slate400),
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 20,
                vertical: 18,
              ),
              suffixIcon: isPassword
                  ? IconButton(
                      icon: Icon(
                        isObscured
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                        size: 20,
                        color: ThemeColor.slate400,
                      ),
                      onPressed: onToggleVisibility,
                    )
                  : null,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMainButton({
    required String text,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 20),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [ThemeColor.indigo600, Color(0xFF8B5CF6)],
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
          ),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: ThemeColor.indigo600.withOpacity(0.3),
              blurRadius: 15,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: Colors.white, size: 20),
            const SizedBox(width: 12),
            Text(
              text,
              style: header4.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSocialButton({
    required IconData icon,
    required String label,
    required Color iconColor,
    Color backgroundColor = Colors.white,
    Color textColor = const Color(0xFF334155),
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
        decoration: BoxDecoration(
          color: backgroundColor,
          borderRadius: BorderRadius.circular(16),
          border: backgroundColor == Colors.white
              ? Border.all(color: ThemeColor.slate200)
              : null,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.03),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: Icon(icon, color: iconColor, size: 24),
            ),
            Text(
              label,
              style: header5.copyWith(
                color: textColor,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
