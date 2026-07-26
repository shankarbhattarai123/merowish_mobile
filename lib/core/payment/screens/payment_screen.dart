import 'package:animate_do/animate_do.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:merowish/core/global/widgets/app_button.dart';
import 'package:merowish/core/global/widgets/policy_disclaimer.dart';
import 'package:merowish/core/payment/controller/payment_controller.dart';
import 'package:merowish/utils/app_assets.dart';
import 'package:merowish/utils/styles.dart';
import 'package:merowish/utils/theme_colors.dart';

class PaymentItem {
  final String name;
  final String imageUrl;
  final int quantity;
  final double weight;
  final double price;

  PaymentItem({
    required this.name,
    required this.imageUrl,
    required this.quantity,
    required this.weight,
    required this.price,
  });
}

class PaymentScreen extends StatefulWidget {
  final double amount;
  final String currency;
  final String? checkoutId;
  final String? orderId;
  final double? itemsTotal;
  final double? discount;
  final double? deliveryCharge;
  final double? netTotal;
  final int? advancePercent;
  final List<PaymentItem>? items;

  const PaymentScreen({
    super.key,
    required this.amount,
    this.currency = 'NPR',
    this.checkoutId,
    this.orderId,
    this.itemsTotal,
    this.discount,
    this.deliveryCharge,
    this.netTotal,
    this.advancePercent,
    this.items,
  });

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  String _selectedMethod = '';
  final PaymentController _paymentController = Get.put(PaymentController());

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
            'Payment',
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
                    FadeInDown(child: _buildOrderSummary(context, isDark)),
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
                    _buildPaymentMethods(context, isDark),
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
            'Complete your payment',
            style: header3.copyWith(
              color: isDark ? ThemeColor.white : ThemeColor.slate800,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Choose one of the following payment methods',
            style: header7.copyWith(color: ThemeColor.slate500),
          ),
        ],
      ),
    );
  }

  Widget _buildOrderSummary(BuildContext context, bool isDark) {
    final double itemsTotalVal = widget.itemsTotal ?? 0.0;
    final double discountVal = widget.discount ?? 0.0;
    final double deliveryChargeVal = widget.deliveryCharge ?? 0.0;
    final double netTotalVal = widget.netTotal ?? widget.amount;

    int percent = widget.advancePercent ?? 0;
    if (percent == 0 && netTotalVal > 0) {
      percent = ((widget.amount / netTotalVal) * 100).round();
    }

    final hasDetailedSummary = widget.itemsTotal != null;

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
                Icons.receipt_long_rounded,
                color: ThemeColor.indigo500,
                size: 20,
              ),
              const SizedBox(width: 12),
              Text(
                'Order summary',
                style: header4.copyWith(
                  color: isDark ? ThemeColor.white : ThemeColor.slate800,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          if (hasDetailedSummary) ...[
            _buildSummaryRow(
              'Items total',
              '${widget.currency} ${itemsTotalVal.toStringAsFixed(2)}',
              isDark,
            ),
            if (discountVal > 0) ...[
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Discount',
                    style: header6.copyWith(
                      color: ThemeColor.slate500,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    '- ${widget.currency} ${discountVal.toStringAsFixed(2)}',
                    style: header5.copyWith(
                      fontWeight: FontWeight.bold,
                      color: const Color(0xFFEF4444),
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Home Delivery',
                  style: header6.copyWith(
                    color: ThemeColor.slate500,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  deliveryChargeVal > 0
                      ? '${widget.currency} ${deliveryChargeVal.toStringAsFixed(2)}'
                      : 'FREE',
                  style: header5.copyWith(
                    fontWeight: FontWeight.bold,
                    color: deliveryChargeVal > 0
                        ? (isDark ? ThemeColor.white : ThemeColor.slate800)
                        : const Color(0xFF10B981),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Divider(height: 1, color: ThemeColor.slate200.withOpacity(0.1)),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Net Total',
                  style: header4.copyWith(
                    color: isDark ? ThemeColor.white : ThemeColor.slate800,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  '${widget.currency} ${netTotalVal.toStringAsFixed(2)}',
                  style: header4.copyWith(
                    color: isDark ? ThemeColor.white : ThemeColor.slate800,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Divider(height: 1, color: ThemeColor.slate200.withOpacity(0.1)),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    'Advance Payment ($percent%)',
                    style: header4.copyWith(
                      color: ThemeColor.indigo500,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Text(
                  '${widget.currency} ${widget.amount.toStringAsFixed(2)}',
                  style: header4.copyWith(
                    color: ThemeColor.indigo500,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            if (widget.items != null && widget.items!.isNotEmpty) ...[
              const SizedBox(height: 24),
              ...widget.items!.map((item) => _buildProductCard(item, isDark)),
            ],
          ] else ...[
            _buildSummaryRow(
              'Advance Amount',
              '${widget.currency} ${widget.amount.toStringAsFixed(2)}',
              isDark,
            ),
            const SizedBox(height: 16),
            _buildSummaryRow('Delivery Charge', 'FREE', isDark),
            const SizedBox(height: 24),
            Divider(height: 1, color: ThemeColor.slate200.withOpacity(0.1)),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Total',
                  style: header4.copyWith(
                    color: isDark ? ThemeColor.white : ThemeColor.slate800,
                  ),
                ),
                Text(
                  '${widget.currency} ${widget.amount.toStringAsFixed(2)}',
                  style: header4.copyWith(color: ThemeColor.indigo500),
                ),
              ],
            ),
          ],
          const SizedBox(height: 24),
          Text(
            'All prices include customs & duties',
            style: header7.copyWith(
              color: ThemeColor.slate400,
              fontStyle: FontStyle.italic,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProductCard(PaymentItem item, bool isDark) {
    return Container(
      margin: const EdgeInsets.only(top: 16),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isDark
              ? Colors.white.withOpacity(0.05)
              : const Color(0xFFE2E8F0),
        ),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: CachedNetworkImage(
              imageUrl: item.imageUrl,
              width: 50,
              height: 50,
              fit: BoxFit.cover,
              placeholder: (context, url) => Container(
                color: isDark ? const Color(0xFF1E293B) : ThemeColor.slate100,
                child: const Icon(
                  Icons.shopping_bag_outlined,
                  color: ThemeColor.slate400,
                ),
              ),
              errorWidget: (context, url, error) => Container(
                color: isDark ? const Color(0xFF1E293B) : ThemeColor.slate100,
                child: const Icon(
                  Icons.shopping_bag_outlined,
                  color: ThemeColor.slate400,
                ),
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.name,
                  style: header6.copyWith(
                    fontWeight: FontWeight.bold,
                    color: isDark ? ThemeColor.white : ThemeColor.slate800,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  'Qty ${item.quantity} · ${item.weight.toStringAsFixed(2)} kg',
                  style: header7.copyWith(color: ThemeColor.slate500),
                ),
                const SizedBox(height: 4),
                Text(
                  '${widget.currency} ${item.price.toStringAsFixed(2)}',
                  style: header6.copyWith(
                    fontWeight: FontWeight.bold,
                    color: ThemeColor.indigo500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryRow(
    String label,
    String value,
    bool isDark, {
    String? oldPrice,
  }) {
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
        Row(
          children: [
            if (oldPrice != null) ...[
              Text(
                oldPrice,
                style: header5.copyWith(
                  color: ThemeColor.slate400,
                  decoration: TextDecoration.lineThrough,
                ),
              ),
              const SizedBox(width: 12),
            ],
            Text(
              value,
              style: header5.copyWith(
                fontWeight: FontWeight.bold,
                color: isDark ? ThemeColor.white : ThemeColor.slate800,
              ),
            ),
          ],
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
          Icon(Icons.lock_rounded, color: ThemeColor.indigo500, size: 20),
          const SizedBox(width: 12),
          Text(
            'Your payment data is encrypted and secure.',
            style: header7.copyWith(color: ThemeColor.indigo600),
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentMethods(BuildContext context, bool isDark) {
    final methods = [
      {
        'name': 'eSewa',
        'sub': 'Pay via wallet / internet banking',
        'logo': AppAssets.esewa,
      },
      {
        'name': 'Khalti',
        'sub': 'Digital wallet & payment gateway',
        'logo': AppAssets.khalti,
      },
      {
        'name': 'Fonepay',
        'sub': 'QR scan & pay / bank transfer',
        'logo': AppAssets.fonepay,
      },
    ];

    return Column(
      children: methods.map((m) => _buildPaymentCard(m, isDark)).toList(),
    );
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
              ? 'Initializing...'
              : 'Proceed to Pay',
          onTap: isEnabled
              ? () {
                  if (_selectedMethod == 'eSewa' ||
                      _selectedMethod == 'Khalti' ||
                      _selectedMethod == 'Fonepay') {
                    _paymentController.initializePayment(
                      paymentMethod: _selectedMethod,
                      amount: widget.amount,
                      checkoutId: widget.checkoutId,
                      orderId: widget.orderId,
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
          'You will be redirected to the respective payment page.',
          textAlign: TextAlign.center,
          style: header7.copyWith(color: ThemeColor.slate500),
        ),
        const SizedBox(height: 8),
        const PolicyDisclaimer(),
      ],
    );
  }
}
