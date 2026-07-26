import 'package:merowish/utils/styles.dart';
import 'package:flutter/material.dart';
import 'package:animate_do/animate_do.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:merowish/core/common/widgets/web_view_screen.dart';
import 'package:merowish/utils/theme_colors.dart';
import 'package:merowish/utils/order_utils.dart';

import 'package:merowish/utils/app_assets.dart';
import 'package:skeletonizer/skeletonizer.dart';

class QuickOrderScreen extends StatefulWidget {
  const QuickOrderScreen({super.key});

  @override
  State<QuickOrderScreen> createState() => _QuickOrderScreenState();
}

class _QuickOrderScreenState extends State<QuickOrderScreen> {
  final TextEditingController _urlController = TextEditingController();
  final TextEditingController _commentController = TextEditingController();
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(seconds: 1), () {
      if (mounted) setState(() => _isLoading = false);
    });
  }

  Future<void> _launchWhatsApp() async {
    final String phone = OrderUtils.getWhatsAppNumber();
    final Uri url = Uri.parse('https://wa.me/$phone');
    if (!await launchUrl(url, mode: LaunchMode.externalApplication)) {
      throw Exception('Could not launch $url');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ThemeColor.slate100,
      body: Skeletonizer(
        enabled: _isLoading,
        child: _buildSelectionScreen(),
      ),
    );
  }

  Widget _buildSelectionScreen() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            FadeInDown(
              child: _buildSelectionButton(
                title: 'BUY FOR ME',
                assetPath: AppAssets.buyForMeGif,
                gradient: const LinearGradient(
                  colors: [Color(0xFF647dee), Color(0xFF7f53ac)],
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                ),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const WebViewScreen(
                      url: 'https://merowish.com.np/order',
                      title: 'Buy For Me',
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 24),
            FadeInDown(
              delay: const Duration(milliseconds: 100),
              child: _buildSelectionButton(
                title: 'QUICK ORDER',
                assetPath: AppAssets.quickOrderGif,
                isHighlighted: true,
                gradient: const LinearGradient(
                  colors: [ThemeColor.pink, ThemeColor.deepPurple],
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                ),
                onTap: () => _showQuickOrderDialog(context),
              ),
            ),
            const SizedBox(height: 24),
            FadeInDown(
              delay: const Duration(milliseconds: 200),
              child: _buildSelectionButton(
                title: 'SELF ORDER',
                assetPath: AppAssets.selfOrderGif,
                gradient: const LinearGradient(
                  colors: [Color(0xFF11998e), Color(0xFF38ef7d)],
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                ),
                onTap: _launchWhatsApp,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSelectionButton({
    required String title,
    required String assetPath,
    required LinearGradient gradient,
    required VoidCallback onTap,
    bool isHighlighted = false,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 85,
        width: double.infinity,
        decoration: BoxDecoration(
          gradient: gradient,
          borderRadius: BorderRadius.circular(50),
          border: isHighlighted
              ? Border.all(color: ThemeColor.white.withOpacity(0.5), width: 3)
              : null,
          boxShadow: [
            BoxShadow(
              color: gradient.colors.first.withOpacity(0.3),
              blurRadius: 15,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            if (isHighlighted)
              Positioned.fill(
                child: Flash(
                  infinite: true,
                  duration: const Duration(seconds: 3),
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(50),
                      gradient: LinearGradient(
                        colors: [
                          ThemeColor.white.withOpacity(0),
                          ThemeColor.white.withOpacity(0.2),
                          ThemeColor.white.withOpacity(0),
                        ],
                        stops: const [0.3, 0.5, 0.7],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                    ),
                  ),
                ),
              ),
            Text(
              title,
              style: header2.copyWith(color: ThemeColor.white, letterSpacing: 1.2),
            ),
            Positioned(
              left: 5,
              child: Container(
                width: 75,
                height: 75,
                decoration: const BoxDecoration(
                  color: ThemeColor.white,
                  shape: BoxShape.circle,
                ),
                child: ClipOval(
                  child: Image.asset(
                    assetPath,
                    fit: BoxFit.cover,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showQuickOrderDialog(BuildContext context) {
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (context) {
        return Dialog(
          backgroundColor: ThemeColor.transparent,
          insetPadding: const EdgeInsets.symmetric(horizontal: 20),
          child: FadeInUp(
            duration: const Duration(milliseconds: 300),
            child: Container(
              width: double.infinity,
              decoration: BoxDecoration(
                color: ThemeColor.white,
                borderRadius: BorderRadius.circular(30),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Gradient Header
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        colors: [ThemeColor.pink, ThemeColor.deepPurple],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.only(
                        topLeft: Radius.circular(30),
                        topRight: Radius.circular(30),
                      ),
                    ),
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.bolt_rounded, color: ThemeColor.white, size: 28),
                            const SizedBox(width: 8),
                            Text(
                              'Quick Order',
                              style: header2.copyWith(color: ThemeColor.white),
                            ),
                          ],
                        ),
                        Align(
                          alignment: Alignment.centerRight,
                          child: GestureDetector(
                            onTap: () => Navigator.pop(context),
                            child: Container(
                              padding: const EdgeInsets.all(4),
                              decoration: BoxDecoration(
                                color: ThemeColor.white.withOpacity(0.2),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(Icons.close_rounded, color: ThemeColor.white, size: 20),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  
                  // Content
                  Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildLabel('🔗 Product Link'),
                        const SizedBox(height: 12),
                        _buildTextField(
                          controller: _urlController,
                          hint: 'Paste URL / Link here',
                          maxLines: 1,
                        ),
                        const SizedBox(height: 20),
                        _buildLabel('📝 Comment'),
                        const SizedBox(height: 12),
                        _buildTextField(
                          controller: _commentController,
                          hint: 'Mention: Required Size, Color, Variant / Model',
                          maxLines: 3,
                        ),
                        const SizedBox(height: 24),
                        _buildAddToCartButton(context),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildLabel(String text) {
    return Text(
      text,
      style: header4.copyWith(color: ThemeColor.slate800),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hint,
    required int maxLines,
  }) {
    return TextField(
      controller: controller,
      maxLines: maxLines,
      style: header5.copyWith(color: ThemeColor.slate700),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: header6.copyWith(color: ThemeColor.slate400),
        filled: true,
        fillColor: ThemeColor.slate50,
        contentPadding: const EdgeInsets.all(16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: ThemeColor.slate200),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: ThemeColor.slate200),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: ThemeColor.deepPurple, width: 1.5),
        ),
      ),
    );
  }

  Widget _buildAddToCartButton(BuildContext context) {
    return Container(
      width: double.infinity,
      height: 55,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [ThemeColor.pink, ThemeColor.deepPurple],
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
        ),
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: ThemeColor.pink.withOpacity(0.3),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: ElevatedButton(
        onPressed: () {
          Navigator.pop(context);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Product added for processing!')),
          );
        },
        style: ElevatedButton.styleFrom(
          backgroundColor: ThemeColor.transparent,
          shadowColor: ThemeColor.transparent,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
        child: Text(
          'Add to Cart',
          style: header4.copyWith(color: ThemeColor.white),
        ),
      ),
    );
  }
}
