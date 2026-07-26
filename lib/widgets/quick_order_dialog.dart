import 'package:merowish/utils/styles.dart';
import 'package:flutter/material.dart';
import 'package:animate_do/animate_do.dart';
import 'package:merowish/utils/theme_colors.dart';

class QuickOrderDialog extends StatefulWidget {
  const QuickOrderDialog({super.key});

  @override
  State<QuickOrderDialog> createState() => _QuickOrderDialogState();
}

class _QuickOrderDialogState extends State<QuickOrderDialog> {
  final TextEditingController _urlController = TextEditingController();
  final TextEditingController _commentController = TextEditingController();

  @override
  void dispose() {
    _urlController.dispose();
    _commentController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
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
                        const Icon(
                          Icons.bolt_rounded,
                          color: ThemeColor.white,
                          size: 28,
                        ),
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
                          child: const Icon(
                            Icons.close_rounded,
                            color: ThemeColor.white,
                            size: 20,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Content
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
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
              ),
            ],
          ),
        ),
      ),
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
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        child: Text(
          'Add to Cart',
          style: header4.copyWith(color: ThemeColor.white),
        ),
      ),
    );
  }
}
