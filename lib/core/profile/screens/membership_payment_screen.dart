import 'package:animate_do/animate_do.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:merowish/core/global/widgets/app_button.dart';
import 'package:merowish/core/global/widgets/policy_disclaimer.dart';
import 'package:merowish/core/payment/controller/payment_controller.dart';
import 'package:merowish/core/profile/controller/membership_controller.dart';
import 'package:merowish/utils/app_assets.dart';
import 'package:merowish/utils/styles.dart';
import 'package:merowish/utils/theme_colors.dart';

class MembershipPaymentScreen extends StatefulWidget {
  final String tier;
  final double amount;
  final String duration;
  final String planId;

  const MembershipPaymentScreen({
    super.key,
    required this.tier,
    required this.amount,
    required this.duration,
    required this.planId,
  });

  @override
  State<MembershipPaymentScreen> createState() =>
      _MembershipPaymentScreenState();
}

class _MembershipPaymentScreenState extends State<MembershipPaymentScreen> {
  String _selectedMethod = '';
  final PaymentController _paymentController = Get.put(PaymentController());
  final MembershipController _membershipController = Get.put(
    MembershipController(),
  );

  @override
  void initState() {
    super.initState();
    _membershipController.fetchCheckoutSummary(widget.planId);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Obx(
      () => Scaffold(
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
            'Membership Payment',
            style: header3.copyWith(
              color: isDark ? ThemeColor.white : ThemeColor.slate800,
            ),
          ),
          centerTitle: true,
        ),
        body: SingleChildScrollView(
          child: Column(
            children: [
              const SizedBox(height: 20),
              _buildHeaderSection(isDark),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  children: [
                    FadeInDown(child: _buildMembershipSummary(context, isDark)),
                    const SizedBox(height: 20),
                    FadeInDown(
                      delay: const Duration(milliseconds: 100),
                      child: _buildSecureBanner(isDark),
                    ),
                    const SizedBox(height: 32),
                    Row(
                      children: [
                        Icon(
                          Icons.account_balance_wallet_rounded,
                          size: 20,
                          color: isDark
                              ? ThemeColor.white
                              : ThemeColor.slate800,
                        ),
                        const SizedBox(width: 12),
                        Text(
                          'Select payment method',
                          style: header5.copyWith(
                            color: isDark
                                ? ThemeColor.white
                                : ThemeColor.slate800,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Obx(
                      () => _membershipController.isLoading.value
                          ? const Center(child: CircularProgressIndicator())
                          : _buildPaymentMethods(context, isDark),
                    ),
                    const SizedBox(height: 32),
                    _buildBottomAction(context, isDark),
                    const SizedBox(height: 48),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeaderSection(bool isDark) {
    return Container(
      width: double.infinity,
      color: isDark ? const Color(0xFF0F172A) : ThemeColor.white,
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
      child: Column(
        children: [
          Text(
            'Confirm Membership',
            style: header3.copyWith(
              color: isDark ? ThemeColor.white : ThemeColor.slate800,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Complete your subscription to unlock benefits',
            style: header7.copyWith(color: ThemeColor.slate500),
          ),
        ],
      ),
    );
  }

  Widget _buildMembershipSummary(BuildContext context, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : ThemeColor.white,
        borderRadius: BorderRadius.circular(32),
        boxShadow: [
          BoxShadow(
            color: ThemeColor.black.withOpacity(isDark ? 0.3 : 0.04),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.workspace_premium_rounded,
                color: ThemeColor.indigo500,
                size: 20,
              ),
              const SizedBox(width: 12),
              Text(
                'Plan Details',
                style: header4.copyWith(
                  color: isDark ? ThemeColor.white : ThemeColor.slate800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          _buildSummaryRow('Membership Tier', widget.tier, isDark),
          const SizedBox(height: 12),
          _buildSummaryRow('Duration', widget.duration, isDark),
          const SizedBox(height: 24),
          Divider(height: 1, color: ThemeColor.slate200.withOpacity(0.1)),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Total Payable',
                style: header4.copyWith(
                  color: isDark ? ThemeColor.white : ThemeColor.slate800,
                ),
              ),
              Text(
                'रु ${widget.amount.toStringAsFixed(2)}',
                style: header4.copyWith(
                  color: ThemeColor.indigo500,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryRow(String label, String value, bool isDark) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: header6.copyWith(
            color: ThemeColor.slate500,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          value,
          style: header5.copyWith(
            fontWeight: FontWeight.bold,
            color: isDark ? ThemeColor.white : ThemeColor.slate800,
          ),
        ),
      ],
    );
  }

  Widget _buildSecureBanner(bool isDark) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: BoxDecoration(
        color: isDark
            ? ThemeColor.indigo500.withOpacity(0.1)
            : const Color(0xFFEFF3FF),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.shield_rounded,
            color: ThemeColor.indigo500,
            size: 20,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Your subscription will be activated instantly after payment.',
              style: header7.copyWith(color: ThemeColor.indigo600),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentMethods(BuildContext context, bool isDark) {
    if (_membershipController.paymentOptions.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(20.0),
        child: Text('No payment methods available right now.'),
      );
    }

    final List<Widget> methodWidgets = [];
    final Map<String, dynamic> optionsMap =
        _membershipController.paymentOptions;

    if (optionsMap.containsKey('esewa') &&
        optionsMap['esewa']['enabled'] == true) {
      methodWidgets.add(
        _buildPaymentCard({
          'name': 'eSewa',
          'sub': 'Pay via wallet / internet banking',
          'logo': AppAssets.esewa,
        }, isDark),
      );
    }
    if (optionsMap.containsKey('khalti') &&
        optionsMap['khalti']['enabled'] == true) {
      methodWidgets.add(
        _buildPaymentCard({
          'name': 'Khalti',
          'sub': 'Digital wallet & payment gateway',
          'logo': AppAssets.khalti,
        }, isDark),
      );
    }
    if (optionsMap.containsKey('fonepay') &&
        optionsMap['fonepay']['enabled'] == true) {
      methodWidgets.add(
        _buildPaymentCard({
          'name': 'Fonepay',
          'sub': 'QR scan & pay / bank transfer',
          'logo': AppAssets.fonepay,
        }, isDark),
      );
    }

    return Column(children: methodWidgets);
  }

  Widget _buildPaymentCard(Map<String, String> method, bool isDark) {
    final isSelected = _selectedMethod == method['name'];
    return GestureDetector(
      onTap: () => setState(() => _selectedMethod = method['name']!),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1E293B) : ThemeColor.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? ThemeColor.indigo500 : Colors.transparent,
            width: 2,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF0F172A) : ThemeColor.slate50,
                borderRadius: BorderRadius.circular(8),
              ),
              padding: const EdgeInsets.all(6),
              child: Image.asset(method['logo']!, fit: BoxFit.contain),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    method['name']!,
                    style: header4.copyWith(
                      color: isDark ? ThemeColor.white : ThemeColor.slate800,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    method['sub']!,
                    style: header7.copyWith(color: ThemeColor.slate500),
                  ),
                ],
              ),
            ),
            if (isSelected)
              const Icon(
                Icons.check_circle_rounded,
                color: ThemeColor.indigo500,
                size: 24,
              )
            else
              Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: ThemeColor.slate200, width: 2),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomAction(BuildContext context, bool isDark) {
    final isEnabled =
        _selectedMethod.isNotEmpty && !_paymentController.isInitializing.value;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AppButton(
          label: _paymentController.isInitializing.value
              ? 'Activating Plan...'
              : 'Confirm & Pay रु ${widget.amount.toStringAsFixed(0)}',
          onTap: isEnabled
              ? () {
                  if (_selectedMethod == 'eSewa' ||
                      _selectedMethod == 'Khalti' ||
                      _selectedMethod == 'Fonepay') {
                    _paymentController.initializePayment(
                      paymentMethod: _selectedMethod,
                      amount: widget.amount,
                      planId: widget.planId,
                    );
                  } else {
                    Get.snackbar(
                      "Payment",
                      "This payment method is coming soon!",
                      backgroundColor: ThemeColor.indigo500.withOpacity(0.1),
                      colorText: ThemeColor.indigo500,
                    );
                  }
                }
              : null,
        ),
        const SizedBox(height: 16),
        Text(
          'Instant activation upon successful payment.',
          textAlign: TextAlign.center,
          style: header7.copyWith(color: ThemeColor.slate500),
        ),
        const SizedBox(height: 8),
        const PolicyDisclaimer(),
      ],
    );
  }
}
