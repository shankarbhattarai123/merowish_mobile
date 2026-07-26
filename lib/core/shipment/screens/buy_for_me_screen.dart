import 'package:animate_do/animate_do.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:merowish/core/global/widgets/app_button.dart';
import 'package:merowish/core/global/widgets/policy_disclaimer.dart';
import 'package:merowish/core/shipment/controller/order_controller.dart';
import 'package:merowish/core/home/controller/home_controller.dart';
import 'package:merowish/utils/styles.dart';
import 'package:merowish/utils/theme_colors.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:merowish/utils/order_utils.dart';

class BuyForMeScreen extends StatefulWidget {
  const BuyForMeScreen({super.key});

  @override
  State<BuyForMeScreen> createState() => _BuyForMeScreenState();
}

class _BuyForMeScreenState extends State<BuyForMeScreen> {
  final OrderController _orderController = Get.find<OrderController>();
  final _formKey = GlobalKey<FormState>();

  final TextEditingController _linkController = TextEditingController();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _priceController = TextEditingController();
  final TextEditingController _qtyController = TextEditingController(text: '1');
  final TextEditingController _commentController = TextEditingController();

  String? _urlError;

  @override
  void initState() {
    super.initState();
    _linkController.addListener(_validateUrl);
  }

  @override
  void dispose() {
    _linkController.removeListener(_validateUrl);
    _linkController.dispose();
    _nameController.dispose();
    _priceController.dispose();
    _qtyController.dispose();
    _commentController.dispose();
    super.dispose();
  }

  void _validateUrl() {
    final text = _linkController.text.trim();
    if (text.isEmpty) {
      if (_urlError != null) {
        setState(() {
          _urlError = null;
        });
      }
      return;
    }

    // Basic URL format validation: must start with http/https
    if (!text.startsWith('http://') && !text.startsWith('https://')) {
      if (_urlError != 'Please enter a valid URL starting with https://') {
        setState(() {
          _urlError = 'Please enter a valid URL starting with https://';
        });
      }
      return;
    }

    bool isValid = false;
    try {
      final uri = Uri.parse(text);
      final host = uri.host.toLowerCase();
      final cleanHost = host.replaceAll('www.', '');

      if (cleanHost.isNotEmpty) {
        // Try getting stores from GetX controller
        List<String> storeDomains = [];
        List<String> storeNames = [];

        try {
          if (Get.isRegistered<HomeController>()) {
            final homeController = Get.find<HomeController>();
            for (var store in homeController.partnerStores) {
              if (store.website != null && store.website!.isNotEmpty) {
                try {
                  final storeUri = Uri.parse(store.website!.trim());
                  final storeHost = storeUri.host.toLowerCase().replaceAll(
                    'www.',
                    '',
                  );
                  if (storeHost.isNotEmpty) {
                    storeDomains.add(storeHost);
                  }
                } catch (_) {}
              }
              final name = store.name.toLowerCase().replaceAll(' ', '');
              if (name.isNotEmpty) {
                storeNames.add(name);
              }
            }
          }
        } catch (_) {}

        // If no stores were found dynamically, use fallbacks
        if (storeDomains.isEmpty && storeNames.isEmpty) {
          storeNames = [
            'amazon',
            'flipkart',
            'myntra',
            'nykaa',
            'ajio',
            'apple',
            'boat',
            'realme',
            'croma',
            'titan',
            'lakme',
            'mamaearth',
            'wow',
            'adidas',
            'nike',
            'puma',
            'zara',
            'hm',
            'jiomart',
            'tatacliq',
            'lenskart',
            'uniqlo',
            'reebok',
            'levis',
            'bata',
            'tommy',
            'lifestyle',
          ];
        }

        // 1. Check direct host matches
        for (var domain in storeDomains) {
          if (cleanHost == domain ||
              cleanHost.endsWith('.$domain') ||
              domain.endsWith('.$cleanHost')) {
            isValid = true;
            break;
          }
        }

        // 2. Check store name matches in cleanHost if not already matched
        if (!isValid) {
          for (var name in storeNames) {
            if (cleanHost.contains(name)) {
              isValid = true;
              break;
            }
          }
        }
      }
    } catch (_) {}

    // Show a non-blocking hint only — submission is never blocked by URL validation.
    // The API itself will return an appropriate error if it cannot process the link.
    final newError = isValid ? null : 'We do not operate for this website.';
    if (_urlError != newError) {
      setState(() {
        _urlError = newError;
      });
    }
  }

  void _submit() {
    // Do NOT block on _urlError — it is only a hint, not a hard stop.
    // The API will validate the link and return an appropriate error.
    if (_formKey.currentState!.validate()) {
      final priceText = _priceController.text.trim();
      final cleanedPriceText = priceText.replaceAll(RegExp(r'[^0-9.]'), '');
      final price = double.tryParse(cleanedPriceText) ?? 0.0;

      final qtyText = _qtyController.text.trim();
      final cleanedQtyText = qtyText.replaceAll(RegExp(r'[^0-9]'), '');
      final quantity = int.tryParse(cleanedQtyText) ?? 1;

      if (price <= 0) {
        Get.snackbar(
          'Invalid Price',
          'Please enter a valid price greater than 0',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.redAccent,
          colorText: Colors.white,
        );
        return;
      }

      _orderController.createBuyForMeOrder(
        productLink: _linkController.text.trim(),
        productName: _nameController.text.trim(),
        priceInr: price,
        quantity: quantity,
        comment: _commentController.text.trim(),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0F172A) : ThemeColor.white,
      appBar: AppBar(
        backgroundColor: isDark ? const Color(0xFF0F172A) : ThemeColor.white,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back_ios_new_rounded,
            color: isDark ? Colors.white : ThemeColor.slate900,
            size: 20,
          ),
          onPressed: () => Get.back(),
        ),
        title: Text(
          'Buy For Me',
          style: header2.copyWith(
            color: isDark ? Colors.white : ThemeColor.slate900,
          ),
        ),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FadeInDown(
                duration: const Duration(milliseconds: 400),
                child: _buildFieldLabel(
                  'PRODUCT LINK',
                  isRequired: true,
                  isDark: isDark,
                ),
              ),
              const SizedBox(height: 8),
              FadeInDown(
                duration: const Duration(milliseconds: 400),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildTextField(
                      controller: _linkController,
                      hint: 'https://amazon.in/...',
                      isDark: isDark,
                      validator: (val) =>
                          val == null || val.isEmpty ? 'Required' : null,
                    ),
                    if (_urlError != null) ...[
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: isDark
                                    ? const Color(0xFF450a0a)
                                    : const Color(0xFFfef2f2),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: isDark
                                      ? const Color(0xFF7f1d1d)
                                      : const Color(0xFFfecaca),
                                ),
                              ),
                              child: Text(
                                _urlError!,
                                style: header6.copyWith(
                                  color: isDark
                                      ? const Color(0xFFfca5a5)
                                      : const Color(0xFFdc2626),
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          InkWell(
                            onTap: () async {
                              final text =
                                  'Hi, I need help regarding this custom order product link: ${_linkController.text.trim()}';
                              final phone = OrderUtils.getWhatsAppNumber();
                              final url =
                                  'https://api.whatsapp.com/send/?phone=$phone&text=${Uri.encodeComponent(text)}&type=phone_number&app_absent=0';
                              final uri = Uri.parse(url);
                              if (await canLaunchUrl(uri)) {
                                await launchUrl(
                                  uri,
                                  mode: LaunchMode.externalApplication,
                                );
                              }
                            },
                            borderRadius: BorderRadius.circular(20),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.transparent,
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: const Color(
                                    0xFF16a34a,
                                  ), // Green outline
                                ),
                              ),
                              child: Text(
                                'Need Help?',
                                style: header6.copyWith(
                                  color: const Color(0xFF16a34a),
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 24),

              FadeInDown(
                delay: const Duration(milliseconds: 100),
                duration: const Duration(milliseconds: 400),
                child: _buildFieldLabel(
                  'PRODUCT NAME',
                  isRequired: true,
                  isDark: isDark,
                ),
              ),
              const SizedBox(height: 8),
              FadeInDown(
                delay: const Duration(milliseconds: 100),
                duration: const Duration(milliseconds: 400),
                child: _buildTextField(
                  controller: _nameController,
                  hint: 'Product title',
                  isDark: isDark,
                  validator: (val) =>
                      val == null || val.isEmpty ? 'Required' : null,
                ),
              ),
              const SizedBox(height: 24),

              FadeInDown(
                delay: const Duration(milliseconds: 200),
                duration: const Duration(milliseconds: 400),
                child: _buildFieldLabel(
                  'PRICE (INR)',
                  isRequired: true,
                  isDark: isDark,
                ),
              ),
              const SizedBox(height: 8),
              FadeInDown(
                delay: const Duration(milliseconds: 200),
                duration: const Duration(milliseconds: 400),
                child: _buildTextField(
                  controller: _priceController,
                  hint: '0.00',
                  isDark: isDark,
                  keyboardType: TextInputType.number,
                  validator: (val) {
                    if (val == null || val.isEmpty) return 'Required';
                    if (double.tryParse(val) == null) return 'Invalid number';
                    return null;
                  },
                ),
              ),
              const SizedBox(height: 24),

              FadeInDown(
                delay: const Duration(milliseconds: 300),
                duration: const Duration(milliseconds: 400),
                child: _buildFieldLabel(
                  'QUANTITY',
                  isRequired: true,
                  isDark: isDark,
                ),
              ),
              const SizedBox(height: 8),
              FadeInDown(
                delay: const Duration(milliseconds: 300),
                duration: const Duration(milliseconds: 400),
                child: _buildCounterField(
                  controller: _qtyController,
                  isDark: isDark,
                  onChanged: (val) => setState(() {}),
                ),
              ),
              const SizedBox(height: 24),

              FadeInDown(
                delay: const Duration(milliseconds: 400),
                duration: const Duration(milliseconds: 400),
                child: _buildFieldLabel(
                  'COMMENT',
                  isRequired: true,
                  isDark: isDark,
                ),
              ),
              const SizedBox(height: 8),
              FadeInDown(
                delay: const Duration(milliseconds: 400),
                duration: const Duration(milliseconds: 400),
                child: _buildTextField(
                  controller: _commentController,
                  hint:
                      'Required size, color, preferred variant, or notes for our team.',
                  maxLines: 5,
                  isDark: isDark,
                  validator: (val) =>
                      val == null || val.isEmpty ? 'Required' : null,
                ),
              ),
              const SizedBox(height: 48),

              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF0F172A) : Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, -5),
            ),
          ],
        ),
        child: SafeArea(
          child: FadeInUp(
            duration: const Duration(milliseconds: 500),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AppButton(
                  label: 'Create Order',
                  onTap: _submit,
                  gradient: const LinearGradient(
                    colors: [Color(0xFFF43F5E), Color(0xFFA855F7)],
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                  ),
                ),
                const SizedBox(height: 12),
                const PolicyDisclaimer(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFieldLabel(
    String label, {
    bool isRequired = false,
    required bool isDark,
  }) {
    return RichText(
      text: TextSpan(
        children: [
          TextSpan(
            text: label,
            style: header5.copyWith(
              color: isDark ? Colors.white : ThemeColor.slate800,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.5,
            ),
          ),
          if (isRequired)
            const TextSpan(
              text: ' *',
              style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold),
            ),
        ],
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hint,
    required bool isDark,
    TextInputType keyboardType = TextInputType.text,
    int maxLines = 1,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      maxLines: maxLines,
      style: header5.copyWith(
        color: isDark ? Colors.white : ThemeColor.slate800,
      ),
      validator: validator,
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: header6.copyWith(color: ThemeColor.slate400),
        filled: true,
        fillColor: isDark ? const Color(0xFF1E293B) : const Color(0xFFF8FAFC),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 20,
          vertical: 16,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(
            color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(
            color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: ThemeColor.indigo500, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: Colors.red, width: 1),
        ),
      ),
    );
  }

  Widget _buildCounterField({
    required TextEditingController controller,
    required bool isDark,
    required Function(String) onChanged,
    double step = 1.0,
    bool isInteger = true,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
        ),
      ),
      child: Row(
        children: [
          _buildCounterButton(
            icon: Icons.remove,
            onTap: () {
              double val = double.tryParse(controller.text) ?? 0;
              if (val > step) {
                val -= step;
                controller.text = isInteger
                    ? val.toInt().toString()
                    : val.toStringAsFixed(1);
                onChanged(controller.text);
              }
            },
          ),
          Expanded(
            child: TextFormField(
              controller: controller,
              textAlign: TextAlign.center,
              readOnly: true,
              style: header3.copyWith(
                color: isDark ? Colors.white : ThemeColor.slate900,
                fontWeight: FontWeight.bold,
              ),
              decoration: const InputDecoration(
                border: InputBorder.none,
                contentPadding: EdgeInsets.zero,
              ),
            ),
          ),
          _buildCounterButton(
            icon: Icons.add,
            onTap: () {
              double val = double.tryParse(controller.text) ?? 0;
              val += step;
              controller.text = isInteger
                  ? val.toInt().toString()
                  : val.toStringAsFixed(1);
              onChanged(controller.text);
            },
          ),
        ],
      ),
    );
  }

  Widget _buildCounterButton({
    required IconData icon,
    required VoidCallback onTap,
  }) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 36,
        height: 36,
        margin: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isDark ? const Color(0xFF334155) : const Color(0xFFCBD5E1),
            width: 1,
          ),
        ),
        child: Icon(
          icon,
          color: isDark ? Colors.white : const Color(0xFF0F172A),
          size: 16,
        ),
      ),
    );
  }
}
