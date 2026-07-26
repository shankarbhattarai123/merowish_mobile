import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:merowish/utils/styles.dart';
import 'package:merowish/utils/theme_colors.dart';
import 'package:merowish/core/shipment/controller/order_controller.dart';

import 'package:merowish/core/home/controller/home_controller.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:merowish/utils/order_utils.dart';

class SelfOrderScreen extends StatefulWidget {
  const SelfOrderScreen({super.key});

  @override
  State<SelfOrderScreen> createState() => _SelfOrderScreenState();
}

class _SelfOrderScreenState extends State<SelfOrderScreen> {
  final OrderController controller = Get.find<OrderController>();
  final _formKey = GlobalKey<FormState>();

  final TextEditingController _linkController = TextEditingController();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _priceController = TextEditingController();
  final TextEditingController _quantityController = TextEditingController(
    text: '1',
  );
  final TextEditingController _trackingIdController = TextEditingController();
  final TextEditingController _orderNumberController = TextEditingController();
  final TextEditingController _weightController = TextEditingController(
    text: '0.50',
  );
  final TextEditingController _trackingLinkController = TextEditingController();
  final TextEditingController _commentController = TextEditingController();

  File? _proofImage;
  String? _urlError;

  @override
  void initState() {
    super.initState();
    _linkController.addListener(() {
      _validateUrl(_linkController.text);
    });
  }

  void _validateUrl(String text) {
    if (text.isEmpty) {
      if (_urlError != null) setState(() => _urlError = null);
      return;
    }

    bool isValid = false;
    try {
      final uri = Uri.parse(text);
      final host = uri.host.toLowerCase();
      final cleanHost = host.replaceAll('www.', '');

      if (cleanHost.isNotEmpty) {
        List<String> storeDomains = [];
        List<String> storeNames = [];

        try {
          if (Get.isRegistered<HomeController>()) {
            final homeController = Get.find<HomeController>();
            for (var store in homeController.partnerStores) {
              if (store.website != null && store.website!.isNotEmpty) {
                try {
                  final storeUri = Uri.parse(store.website!.trim());
                  final storeHost = storeUri.host.toLowerCase().replaceAll('www.', '');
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

        if (storeDomains.isEmpty && storeNames.isEmpty) {
          storeNames = [
            'amazon', 'flipkart', 'myntra', 'nykaa', 'ajio', 'apple', 'boat',
            'realme', 'croma', 'titan', 'lakme', 'mamaearth', 'wow', 'adidas',
            'nike', 'puma', 'zara', 'hm', 'jiomart', 'tatacliq', 'lenskart',
            'uniqlo', 'reebok', 'levis', 'bata', 'tommy', 'lifestyle',
          ];
        }

        for (var domain in storeDomains) {
          if (cleanHost == domain || cleanHost.endsWith('.$domain') || domain.endsWith('.$cleanHost')) {
            isValid = true;
            break;
          }
        }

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

    final newError = isValid ? null : 'We do not operate for this website.';
    if (_urlError != newError) {
      setState(() {
        _urlError = newError;
      });
    }
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: ImageSource.gallery);
    if (pickedFile != null) {
      setState(() {
        _proofImage = File(pickedFile.path);
      });
    }
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    if (_proofImage == null) {
      Get.snackbar(
        'Required',
        'Please upload a proof screenshot',
        backgroundColor: Colors.red.withOpacity(0.1),
        colorText: Colors.red,
      );
      return;
    }

    final priceText = _priceController.text.trim();
    final cleanedPriceText = priceText.replaceAll(RegExp(r'[^0-9.]'), '');
    final price = double.tryParse(cleanedPriceText) ?? 0.0;

    final weightText = _weightController.text.trim();
    final cleanedWeightText = weightText.replaceAll(RegExp(r'[^0-9.]'), '');
    final weight = double.tryParse(cleanedWeightText) ?? 0.0;

    if (price <= 0) {
      Get.snackbar(
        'Invalid Price',
        'Please enter a valid invoice value greater than 0',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.redAccent,
        colorText: Colors.white,
      );
      return;
    }

    controller.createSelfOrder(
      productLink: _linkController.text,
      productName: _nameController.text,
      priceInr: price,
      quantity: int.tryParse(_quantityController.text) ?? 1,
      trackingNumber: _trackingIdController.text,
      sellerOrderNumber: _orderNumberController.text,
      weight: weight,
      trackingLink: _trackingLinkController.text,
      comment: _commentController.text,
      proofImage: _proofImage!,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text('Self Order', style: header3),
        backgroundColor: theme.scaffoldBackgroundColor,
        surfaceTintColor: Colors.transparent,

        iconTheme: IconThemeData(color: theme.colorScheme.onSurface),
        shape: Border(
          bottom: BorderSide(
            color: ThemeColor.textSecondary.withOpacity(0.5),
            width: 0.5,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 10),
              // Prepaid Notice
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: isDark
                      ? const Color(0xFF2D2A1A)
                      : const Color(0xFFFFFBEB),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: isDark
                        ? const Color(0xFF45402A)
                        : const Color(0xFFFEF3C7),
                  ),
                ),
                child: RichText(
                  text: TextSpan(
                    style: header5.copyWith(
                      color: isDark
                          ? const Color(0xFFFDE68A)
                          : const Color(0xFF92400E),
                      height: 1.5,
                    ),
                    children: [
                      TextSpan(
                        text: 'Prepaid notice: ',
                        style: header5.copyWith(
                          color: isDark
                              ? const Color(0xFFFDE68A)
                              : const Color(0xFF92400E),
                        ),
                      ),
                      const TextSpan(
                        text:
                            'the product must already be prepaid on the ecommerce site. Cash on delivery orders are not accepted for self order.',
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),

              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildField(
                    label: 'PRODUCT LINK',
                    controller: _linkController,
                    placeholder: 'https://flipkart.com/...',
                  ),
                  if (_urlError != null) ...[
                    Transform.translate(
                      offset: const Offset(0, -8),
                      child: Row(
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
                              final text = 'Hi, I need help regarding this 3rd party website not listed: ${_linkController.text.trim()}';
                              final phone = OrderUtils.getWhatsAppNumber();
                              final url = 'https://api.whatsapp.com/send/?phone=$phone&text=${Uri.encodeComponent(text)}&type=phone_number&app_absent=0';
                              final uri = Uri.parse(url);
                              if (await canLaunchUrl(uri)) {
                                await launchUrl(uri, mode: LaunchMode.externalApplication);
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
                                  color: const Color(0xFF16a34a), // Green outline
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
                    ),
                  ],
                ],
              ),
              _buildField(
                label: 'PRODUCT NAME',
                controller: _nameController,
                placeholder: 'Product title',
              ),
              _buildField(
                label: 'TOTAL INVOICE VALUE (INR)',
                controller: _priceController,
                placeholder: '0.00',
                keyboardType: TextInputType.number,
              ),
              _buildCounterField(
                label: 'QUANTITY',
                controller: _quantityController,
                isDark: isDark,
                onChanged: (v) => setState(() {}),
              ),
              _buildField(
                label: 'TRACKING ID FROM SELLER',
                controller: _trackingIdController,
                placeholder: 'AWB / tracking number',
              ),
              _buildField(
                label: 'ORDER NUMBER',
                controller: _orderNumberController,
                placeholder: 'Seller order number',
                isRequired: false,
              ),
              _buildCounterField(
                label: 'APPROX SHIPMENT WEIGHT (KG)',
                controller: _weightController,
                isDark: isDark,
                step: 0.5,
                isInteger: false,
                onChanged: (v) => setState(() {}),
              ),
              _buildField(
                label: 'TRACKING LINK',
                controller: _trackingLinkController,
                placeholder: 'https://...',
                isRequired: false,
              ),

              const SizedBox(height: 16),
              Text(
                'ORDER PLACED SCREENSHOT *',
                style: header5.copyWith(
                  fontWeight: FontWeight.bold,
                  fontSize: 11,
                ),
              ),
              const SizedBox(height: 10),
              GestureDetector(
                onTap: _pickImage,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: isDark
                        ? theme.colorScheme.surface
                        : ThemeColor.slate50,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: theme.dividerColor),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF1E293B),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          'Choose file',
                          style: header5.copyWith(color: Colors.white),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          _proofImage != null
                              ? _proofImage!.path.split('/').last
                              : 'No file chosen',
                          style: header5.copyWith(color: ThemeColor.slate400),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Only .JPG and PNG images are allowed.',
                style: header8.copyWith(color: Colors.red),
              ),

              const SizedBox(height: 24),
              _buildField(
                label: 'COMMENT',
                controller: _commentController,
                placeholder: 'Extra handling notes for the team.',
                maxLines: 3,
                isRequired: false,
              ),

              const SizedBox(height: 100), // Space for sticky button
            ],
          ),
        ),
      ),
      bottomNavigationBar: Container(
        padding: EdgeInsets.fromLTRB(
          20,
          10,
          20,
          MediaQuery.of(context).padding.bottom + 10,
        ),
        decoration: BoxDecoration(
          color: theme.scaffoldBackgroundColor,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, -5),
            ),
          ],
        ),
        child: Container(
          width: double.infinity,
          height: 55,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [ThemeColor.pink, ThemeColor.deepPurple],
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
            ),
            borderRadius: BorderRadius.circular(12),
          ),
          child: ElevatedButton(
            onPressed: _submit,
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.transparent,
              shadowColor: Colors.transparent,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: Text(
              'Create Order',
              style: header4.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildField({
    required String label,
    required TextEditingController controller,
    required String placeholder,
    TextInputType? keyboardType,
    int maxLines = 1,
    bool isRequired = true,
  }) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '$label ${isRequired ? '*' : ''}',
          style: header5.copyWith(
            fontSize: 13,
            color: isDark ? ThemeColor.slate300 : ThemeColor.slate600,
          ),
        ),
        const SizedBox(height: 10),
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          maxLines: maxLines,
          style: header5.copyWith(color: theme.colorScheme.onSurface),
          validator: isRequired ? (v) => v!.isEmpty ? 'Required' : null : null,
          decoration: InputDecoration(
            hintText: placeholder,
            hintStyle: header5.copyWith(color: ThemeColor.slate400),
            filled: true,
            fillColor: isDark ? theme.colorScheme.surface : ThemeColor.slate50,
            contentPadding: const EdgeInsets.all(16),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: theme.dividerColor),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: theme.dividerColor),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: ThemeColor.indigo600),
            ),
          ),
        ),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget _buildCounterField({
    required String label,
    required TextEditingController controller,
    required bool isDark,
    required Function(String) onChanged,
    double step = 1.0,
    bool isInteger = true,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '$label *',
          style: header5.copyWith(
            fontSize: 13,
            color: isDark ? ThemeColor.slate300 : ThemeColor.slate600,
          ),
        ),
        const SizedBox(height: 10),
        Container(
          decoration: BoxDecoration(
            color: isDark
                ? Theme.of(context).colorScheme.surface
                : ThemeColor.slate50,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Theme.of(context).dividerColor),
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
                    color: Theme.of(context).colorScheme.onSurface,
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
        ),
        const SizedBox(height: 16),
      ],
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
