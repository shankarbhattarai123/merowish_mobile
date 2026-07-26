import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:merowish/utils/styles.dart';
import 'package:merowish/utils/theme_colors.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:merowish/core/auth/controller/auth_controller.dart';
import 'package:merowish/core/common/widgets/web_view_screen.dart';
import 'package:merowish/core/profile/controller/settings_controller.dart';
import 'package:animate_do/animate_do.dart';
import 'package:merowish/core/global/widgets/app_button.dart';

class HelpSupportScreen extends StatefulWidget {
  const HelpSupportScreen({super.key});

  @override
  State<HelpSupportScreen> createState() => _HelpSupportScreenState();
}

class _HelpSupportScreenState extends State<HelpSupportScreen> {
  final TextEditingController _searchController = TextEditingController();
  final authController = Get.find<AuthController>();
  final settingsController = Get.put(SettingsController());
  String _searchQuery = "";

  void _showSubmitTicketBottomSheet(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final user = authController.user.value;
    final formKey = GlobalKey<FormState>();

    final nameController = TextEditingController(text: user?.name ?? '');
    final emailController = TextEditingController(text: user?.email ?? '');
    final orderController = TextEditingController();
    final issueController = TextEditingController();

    Get.bottomSheet(
      isScrollControlled: true,
      Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.9,
        ),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1E293B) : Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
        ),
        padding: EdgeInsets.only(
          left: 24,
          right: 24,
          top: 32,
          bottom: MediaQuery.of(context).viewInsets.bottom + 24,
        ),
        child: Obx(() {
          final isCreating = settingsController.isCreatingTicket.value;
          return SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: ThemeColor.indigo500.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(
                              FontAwesomeIcons.ticket,
                              color: ThemeColor.indigo500,
                              size: 18,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Text(
                            'Submit a Ticket',
                            style: header3.copyWith(
                              color: isDark
                                  ? Colors.white
                                  : ThemeColor.slate900,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      GestureDetector(
                        onTap: isCreating ? null : () => Get.back(),
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: isDark
                                ? Colors.white10
                                : const Color(0xFFF1F5F9),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.close,
                            size: 20,
                            color: isDark
                                ? Colors.white70
                                : ThemeColor.slate400,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'Fill out the form below and we\'ll get back to you via email within 24 hours.',
                    style: header7.copyWith(
                      color: ThemeColor.slate500,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 32),
                  _buildInputLabel(context, 'Your Name'),
                  _buildTextField(
                    context,
                    nameController,
                    'Enter your name',
                    enabled: !isCreating,
                    validator: (v) =>
                        v!.trim().isEmpty ? 'Please enter your name' : null,
                  ),
                  const SizedBox(height: 24),
                  _buildInputLabel(context, 'Email Address'),
                  _buildTextField(
                    context,
                    emailController,
                    'Enter your email',
                    enabled: !isCreating,
                    validator: (v) {
                      if (v!.trim().isEmpty) return 'Please enter your email';
                      if (!v.contains('@')) return 'Please enter a valid email';
                      return null;
                    },
                  ),
                  const SizedBox(height: 24),
                  _buildInputLabel(context, 'Order Number (optional)'),
                  _buildTextField(
                    context,
                    orderController,
                    'Enter order number',
                    enabled: !isCreating,
                  ),
                  const SizedBox(height: 24),
                  _buildInputLabel(context, 'Your Question / Issue'),
                  _buildTextField(
                    context,
                    issueController,
                    'Describe your issue...',
                    maxLines: 5,
                    enabled: !isCreating,
                    validator: (v) => v!.trim().isEmpty
                        ? 'Please describe your question or issue'
                        : null,
                  ),
                  const SizedBox(height: 40),
                  AppButton(
                    label: 'Send Ticket',
                    isLoading: isCreating,
                    icon: const Icon(
                      Icons.send_rounded,
                      size: 20,
                      color: Colors.white,
                    ),
                    backgroundColor: ThemeColor.indigo600,
                    borderRadius: 16,
                    height: 60,
                    onTap: isCreating
                        ? null
                        : () async {
                            if (formKey.currentState!.validate()) {
                              final success = await settingsController
                                  .createSupportTicket(
                                    email: emailController.text,
                                    fullName: nameController.text,
                                    message: issueController.text,
                                    orderNumber: orderController.text,
                                  );
                              if (success) {
                                Get.back();
                                await Future.delayed(
                                  const Duration(milliseconds: 300),
                                );
                                Get.snackbar(
                                  'Ticket Submitted',
                                  'Your support ticket has been created. We\'ll get back to you within 24 hours.',
                                  snackPosition: SnackPosition.BOTTOM,
                                  backgroundColor: const Color(0xFFE8F5E9),
                                  colorText: const Color(0xFF2E7D32),
                                  duration: const Duration(seconds: 4),
                                  icon: const Icon(
                                    Icons.check_circle_rounded,
                                    color: Color(0xFF2E7D32),
                                  ),
                                );
                              }
                            }
                          },
                  ),
                  const SizedBox(height: 16),
                  Center(
                    child: Text(
                      'We\'ll respond to your email address within 24 hours.',
                      style: header8.copyWith(color: ThemeColor.slate400),
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildInputLabel(BuildContext context, String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        label,
        style: header5.copyWith(
          color: Theme.of(context).brightness == Brightness.dark
              ? Colors.white70
              : ThemeColor.slate800,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildTextField(
    BuildContext context,
    TextEditingController controller,
    String hint, {
    int maxLines = 1,
    String? Function(String?)? validator,
    bool enabled = true,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return TextFormField(
      controller: controller,
      maxLines: maxLines,
      validator: validator,
      enabled: enabled,
      style: header5.copyWith(
        color: enabled
            ? (isDark ? Colors.white : ThemeColor.slate800)
            : (isDark ? Colors.white54 : ThemeColor.slate400),
      ),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: header6.copyWith(color: ThemeColor.slate400),
        filled: true,
        fillColor: isDark
            ? (enabled ? const Color(0xFF0F172A) : const Color(0xFF1E293B))
            : (enabled ? const Color(0xFFF8FAFC) : const Color(0xFFE2E8F0)),
        contentPadding: const EdgeInsets.all(16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(
            color: isDark ? Colors.white10 : const Color(0xFFF1F5F9),
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(
            color: isDark ? Colors.white10 : const Color(0xFFF1F5F9),
          ),
        ),
        disabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(
            color: isDark ? Colors.white10 : const Color(0xFFE2E8F0),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: ThemeColor.indigo500),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: Colors.red),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark
          ? const Color(0xFF0F172A)
          : const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: Text(
          'Help & Support',
          style: header3.copyWith(
            color: isDark ? Colors.white : ThemeColor.slate900,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: isDark ? const Color(0xFF0F172A) : Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back_ios_new_rounded,
            color: isDark ? Colors.white : ThemeColor.slate900,
            size: 20,
          ),
          onPressed: () => Get.back(),
        ),
      ),
      body: Obx(() {
        final filteredFaqs = settingsController.faqs
            .where(
              (faq) => faq['question']!.toLowerCase().contains(
                _searchQuery.toLowerCase(),
              ),
            )
            .toList();

        return SingleChildScrollView(
          child: Column(
            children: [
              const SizedBox(height: 24),

              // Header
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  children: [
                    FadeInDown(
                      child: Text(
                        'How can we help you?',
                        textAlign: TextAlign.center,
                        style: header1.copyWith(
                          fontSize: 24.sp,
                          color: isDark ? Colors.white : ThemeColor.slate900,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    FadeIn(
                      delay: const Duration(milliseconds: 200),
                      child: Text(
                        'Find answers, contact support, or chat with our team — we\'re here for you.',
                        textAlign: TextAlign.center,
                        style: header7.copyWith(
                          color: ThemeColor.slate500,
                          height: 1.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 32),

              // Support Grid
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  children: [
                    GestureDetector(
                      onTap: () async {
                        final Uri telLaunchUri = Uri(
                          scheme: 'tel',
                          path: settingsController.supportPhone.value,
                        );
                        if (await canLaunchUrl(telLaunchUri)) {
                          await launchUrl(
                            telLaunchUri,
                            mode: LaunchMode.externalApplication,
                          );
                        }
                      },
                      child: _buildSupportCard(
                        context,
                        FontAwesomeIcons.phone,
                        'Call Support',
                        'Speak directly with our team',
                        settingsController.supportPhone.value,
                        ThemeColor.indigo500,
                      ),
                    ),
                    const SizedBox(height: 16),
                    GestureDetector(
                      onTap: () => _showSubmitTicketBottomSheet(context),
                      child: _buildSupportCard(
                        context,
                        FontAwesomeIcons.ticket,
                        'Contact Us',
                        'Submit a support ticket',
                        'We respond within 24h',
                        ThemeColor.pink500,
                      ),
                    ),
                    const SizedBox(height: 16),
                    GestureDetector(
                      onTap: () {
                        Get.to(
                          () => const WebViewScreen(
                            url: 'https://merowish.com.np/live-chat',
                            title: 'Live Chat',
                            isGeneral: true,
                          ),
                        );
                      },
                      child: _buildSupportCard(
                        context,
                        FontAwesomeIcons.comments,
                        'Live Chat',
                        'Instant help with our agents',
                        'Available 9 AM - 6 PM',
                        ThemeColor.amber500,
                      ),
                    ),
                    const SizedBox(height: 16),
                    GestureDetector(
                      onTap: () async {
                        final Uri emailLaunchUri = Uri(
                          scheme: 'mailto',
                          path: settingsController.email.value,
                          query:
                              'subject=Support Request&body=Hello Merowish Team,',
                        );
                        if (await canLaunchUrl(emailLaunchUri)) {
                          await launchUrl(emailLaunchUri);
                        }
                      },
                      child: _buildSupportCard(
                        context,
                        FontAwesomeIcons.envelope,
                        'Email Support',
                        'Send us an email',
                        settingsController.supportEmail.value,
                        ThemeColor.indigo500,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 48),

              // FAQ Section
              Container(
                padding: const EdgeInsets.all(24),
                margin: const EdgeInsets.symmetric(horizontal: 24),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF1E293B) : Colors.white,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.help_rounded,
                          color: ThemeColor.indigo500,
                        ),
                        const SizedBox(width: 12),
                        Text(
                          'Frequent Questions',
                          style: header3.copyWith(
                            color: isDark ? Colors.white : ThemeColor.slate900,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'We get asked these questions a lot, so we made this small section to help you out identifying what you need faster.',
                      style: header7.copyWith(
                        color: ThemeColor.slate500,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 24),

                    // FAQ Search
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      decoration: BoxDecoration(
                        color: isDark
                            ? const Color(0xFF0F172A)
                            : const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isDark
                              ? Colors.white10
                              : const Color(0xFFF1F5F9),
                        ),
                      ),
                      child: TextField(
                        controller: _searchController,
                        onChanged: (v) => setState(() => _searchQuery = v),
                        decoration: InputDecoration(
                          hintText: 'Search for answers...',
                          hintStyle: header7.copyWith(
                            color: ThemeColor.slate400,
                          ),
                          prefixIcon: const Icon(
                            Icons.search,
                            size: 18,
                            color: ThemeColor.slate400,
                          ),
                          border: InputBorder.none,
                        ),
                      ),
                    ),

                    const SizedBox(height: 24),

                    // FAQ Accordion
                    ...filteredFaqs.map(
                      (faq) => _buildFaqItem(
                        context,
                        faq['question']!,
                        faq['answer']!,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 40),

              // Bottom CTA
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  vertical: 48,
                  horizontal: 24,
                ),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: isDark
                        ? [const Color(0xFF1E1B4B), const Color(0xFF0F172A)]
                        : [const Color(0xFFEEF2FF), const Color(0xFFF8FAFC)],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                ),
                child: Column(
                  children: [
                    Text(
                      'Still need help?',
                      style: header2.copyWith(
                        color: isDark ? Colors.white : ThemeColor.slate900,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Our support team is ready to assist you with any questions.',
                      textAlign: TextAlign.center,
                      style: header7.copyWith(color: ThemeColor.slate500),
                    ),
                    const SizedBox(height: 24),
                    ElevatedButton.icon(
                      onPressed: () => _showSubmitTicketBottomSheet(context),
                      icon: const Icon(
                        Icons.confirmation_num_rounded,
                        size: 18,
                      ),
                      label: const Text('Create a Ticket'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: ThemeColor.indigo600,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 32,
                          vertical: 16,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        elevation: 0,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      }),
    );
  }

  Widget _buildSupportCard(
    BuildContext context,
    IconData icon,
    String title,
    String subtitle,
    String actionText,
    Color iconColor,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(isDark ? 0.2 : 0.03),
            blurRadius: 15,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: iconColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(icon, color: iconColor, size: 20),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: header4.copyWith(
                    color: isDark ? Colors.white : ThemeColor.slate900,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: header8.copyWith(color: ThemeColor.slate400),
                ),
                const SizedBox(height: 6),
                Text(
                  actionText,
                  style: header6.copyWith(
                    color: ThemeColor.indigo500,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFaqItem(BuildContext context, String question, String answer) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Theme(
      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
      child: ExpansionTile(
        tilePadding: EdgeInsets.zero,
        iconColor: ThemeColor.indigo500,
        collapsedIconColor: ThemeColor.slate400,
        title: Text(
          question,
          style: header5.copyWith(
            color: isDark ? Colors.white70 : ThemeColor.slate800,
            fontWeight: FontWeight.w600,
          ),
        ),
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Text(
              answer,
              style: header7.copyWith(color: ThemeColor.slate500, height: 1.5),
            ),
          ),
        ],
      ),
    );
  }
}
