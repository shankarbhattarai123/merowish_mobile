import 'package:merowish/utils/styles.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:animate_do/animate_do.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:merowish/core/cart/controller/cart_controller.dart';
import 'package:intl/intl.dart';
import 'package:merowish/core/payment/screens/payment_screen.dart';
import 'package:merowish/utils/theme_colors.dart';
import 'package:merowish/utils/app_assets.dart';
import 'package:merowish/core/main/controller/main_controller.dart';
import 'package:merowish/models/cart_models.dart';
import 'package:merowish/core/global/widgets/app_button.dart';
import 'package:merowish/core/global/widgets/policy_disclaimer.dart';
import 'package:skeletonizer/skeletonizer.dart';
import 'package:merowish/core/common/widgets/web_view_screen.dart';
import 'package:merowish/core/profile/screens/help_support_screen.dart';
import 'package:merowish/core/auth/controller/auth_controller.dart';

class CartScreen extends StatefulWidget {
  final double? advanceAmount;
  final String? currency;

  const CartScreen({super.key, this.advanceAmount, this.currency});

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(seconds: 1), () {
      if (mounted) setState(() => _isLoading = false);
    });
  }

  @override
  void dispose() {
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Ensure controller is initialized
    final controller = Get.isRegistered<CartController>()
        ? Get.find<CartController>()
        : Get.put(CartController());

    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: Stack(
        children: [
          SafeArea(
            child: Column(
              children: [
                _buildSimpleHeader(context, controller),
                Expanded(
                  child: RefreshIndicator(
                    onRefresh: () => controller.fetchCart(showLoading: false),
                    color: ThemeColor.primary,
                    child: Obx(() {
                      // Access reactive variables unconditionally at start of builder to prevent GetX 'improper use' exception when short-circuited by _isLoading
                      final rxLoading = controller.isLoading.value;
                      final rxItemsCount = controller.cartItems.length;

                      return Skeletonizer(
                        enabled: _isLoading || rxLoading,
                        child: ListView.builder(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.only(
                            left: 16,
                            right: 16,
                            bottom: 140, // Space for bottom nav
                          ),
                          itemCount: (_isLoading || rxLoading)
                              ? 4
                              : (rxItemsCount == 0 ? 1 : rxItemsCount + 2),
                          itemBuilder: (context, index) {
                            if (_isLoading || rxLoading) {
                              return _buildCartItemSkeleton();
                            }

                            if (rxItemsCount == 0) {
                              return SizedBox(
                                height:
                                    MediaQuery.of(context).size.height * 0.7,
                                child: _buildEmptyState(context),
                              );
                            }

                            final isNpr = controller.isNprSelected.value;
                            final format = NumberFormat.currency(
                              symbol: isNpr ? 'रु ' : '₹',
                              decimalDigits: 2,
                            );

                            if (index < rxItemsCount) {
                              return _buildCartItem(
                                context,
                                controller,
                                index,
                                format,
                                isNpr,
                              );
                            } else if (index == rxItemsCount) {
                              return _buildSummary(context, controller, format);
                            } else {
                              return Padding(
                                padding: const EdgeInsets.only(
                                  top: 8,
                                  bottom: 20,
                                ),
                                child: _buildCheckoutBar(
                                  context,
                                  controller,
                                  format,
                                ),
                              );
                            }
                          },
                        ),
                      );
                    }),
                  ),
                ),
              ],
            ),
          ),
          // Bottom nav bar pinned at bottom
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: _buildBottomNav(context, isDark, theme),
          ),
          // FAB at same position as MainScreen
          Positioned(
            bottom: 22.5,
            left: 0,
            right: 0,
            child: Obx(() {
              final mainController = Get.find<MainController>();
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _buildFab(context),
                  const SizedBox(height: 10),
                  Text(
                    'Create Order',
                    style: header8.copyWith(
                      color: mainController.isMenuOpen.value
                          ? ThemeColor.indigo500
                          : ThemeColor.slate400,
                    ),
                  ),
                ],
              );
            }),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomNav(BuildContext context, bool isDark, ThemeData theme) {
    return Container(
      height: 95,
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        boxShadow: [
          BoxShadow(
            color: ThemeColor.black.withOpacity(isDark ? 0.2 : 0.05),
            blurRadius: 20,
            offset: const Offset(0, -5),
          ),
        ],
      ),
      child: Obx(
        () => Row(
          children: [
            Expanded(
              child: _buildNavItem(
                context,
                0,
                Icons.home_rounded,
                Icons.home_outlined,
                'Home',
              ),
            ),
            Expanded(
              child: _buildNavItem(
                context,
                1,
                Icons.calculate_rounded,
                Icons.calculate_outlined,
                'Calculator',
              ),
            ),
            const SizedBox(width: 80),
            Expanded(
              child: _buildNavItem(
                context,
                2,
                Icons.local_shipping_rounded,
                Icons.local_shipping_outlined,
                'Shipment',
              ),
            ),
            Expanded(
              child: _buildNavItem(
                context,
                3,
                Icons.person_rounded,
                Icons.person_outline_rounded,
                'Profile',
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFab(BuildContext context) {
    final mainController = Get.find<MainController>();
    return Container(
      height: 68,
      width: 68,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const LinearGradient(
          colors: [ThemeColor.pink, ThemeColor.deepPurple],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: ThemeColor.pink.withOpacity(0.4),
            blurRadius: 15,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: FloatingActionButton(
        onPressed: () {
          mainController.changeIndex(0);
          Navigator.pop(context);
        },
        backgroundColor: ThemeColor.transparent,
        elevation: 0,
        shape: const CircleBorder(),
        child: ClipOval(
          child: Image.asset(
            AppAssets.quickOrder,
            width: 68,
            height: 68,
            fit: BoxFit.cover,
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem(
    BuildContext context,
    int index,
    IconData activeIcon,
    IconData inactiveIcon,
    String label,
  ) {
    final mainController = Get.find<MainController>();
    final authController = Get.find<AuthController>();
    final isActive = mainController.currentIndex.value == index;

    return GestureDetector(
      onTap: () {
        mainController.changeIndex(index);
        Navigator.pop(context);
      },
      behavior: HitTestBehavior.opaque,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            decoration: BoxDecoration(
              color: isActive
                  ? ThemeColor.indigo500.withOpacity(0.1)
                  : ThemeColor.transparent,
              borderRadius: BorderRadius.circular(12),
            ),
            child:
                (index == 3 &&
                    authController.isLoggedIn.value &&
                    authController.user.value?.profilePictureUrl != null &&
                    authController.user.value!.profilePictureUrl!.isNotEmpty)
                ? Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: isActive
                            ? ThemeColor.indigo500
                            : ThemeColor.transparent,
                        width: 1.5,
                      ),
                    ),
                    child: ClipOval(
                      child: CachedNetworkImage(
                        imageUrl: authController.user.value!.profilePictureUrl!,
                        fit: BoxFit.cover,
                        placeholder: (context, url) =>
                            Container(color: ThemeColor.slate100),
                        errorWidget: (context, url, error) => Icon(
                          isActive ? activeIcon : inactiveIcon,
                          color: isActive
                              ? ThemeColor.indigo500
                              : ThemeColor.slate500,
                          size: 20,
                        ),
                      ),
                    ),
                  )
                : Icon(
                    isActive ? activeIcon : inactiveIcon,
                    color: isActive
                        ? ThemeColor.indigo500
                        : ThemeColor.slate500,
                    size: 24,
                  ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: header8.copyWith(
              color: isActive ? ThemeColor.indigo500 : ThemeColor.slate400,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSimpleHeader(BuildContext context, CartController controller) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
      child: Row(
        children: [
          Icon(
            Icons.shopping_cart_rounded,
            color: ThemeColor.indigo500,
            size: 20,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Your cart',
              style: header3.copyWith(
                color: isDark ? ThemeColor.white : ThemeColor.slate800,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 8),
          Obx(
            () => Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: isDark
                    ? Colors.white.withOpacity(0.05)
                    : const Color(0xFFF3F4F6),
                borderRadius: BorderRadius.circular(50),
                border: Border.all(
                  color: isDark
                      ? Colors.white.withOpacity(0.1)
                      : const Color(0xFFE5E7EB),
                ),
              ),
              child: Row(
                children: [
                  _buildCurrencyOption(
                    context,
                    'INR',
                    '🇮🇳',
                    !controller.isNprSelected.value,
                    () => controller.isNprSelected.value = false,
                  ),
                  _buildCurrencyOption(
                    context,
                    'NPR',
                    '🇳🇵',
                    controller.isNprSelected.value,
                    () => controller.isNprSelected.value = true,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCurrencyOption(
    BuildContext context,
    String label,
    String flag,
    bool isActive,
    VoidCallback onTap,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: isActive
              ? (isDark ? const Color(0xFF334155) : Colors.white)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(50),
          boxShadow: isActive && !isDark
              ? [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 10,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Row(
          children: [
            Text(flag, style: const TextStyle(fontSize: 14)),
            const SizedBox(width: 6),
            Text(
              label,
              style: header5.copyWith(
                color: isActive
                    ? (isDark ? Colors.white : ThemeColor.slate800)
                    : ThemeColor.slate500,
                fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          FadeInDown(
            child: Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                color: ThemeColor.indigo500.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: const Center(
                child: Icon(
                  FontAwesomeIcons.cartPlus,
                  size: 50,
                  color: ThemeColor.indigo500,
                ),
              ),
            ),
          ),
          const SizedBox(height: 32),
          FadeInUp(
            child: Text(
              'Your Cart is Empty',
              style: header2.copyWith(
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
          ),
          const SizedBox(height: 12),
          FadeInUp(
            delay: const Duration(milliseconds: 200),
            child: Text(
              'Add some items to get started!',
              style: header5.copyWith(color: ThemeColor.slate500),
            ),
          ),
        ],
      ),
    );
  }

  void _showPriceCorrectionDialog(
    BuildContext context,
    CartItem item,
    CartController controller,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    Get.dialog(
      Dialog(
        backgroundColor: Colors.transparent,
        child: FadeInUp(
          duration: const Duration(milliseconds: 300),
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF1E293B) : Colors.white,
              borderRadius: BorderRadius.circular(32),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.2),
                  blurRadius: 20,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF7ED),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: const Color(0xFFFFEDD5),
                      width: 1.5,
                    ),
                  ),
                  child: const Icon(
                    Icons.priority_high_rounded,
                    color: Color(0xFFF97316),
                    size: 40,
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  'Request price correction?',
                  textAlign: TextAlign.center,
                  style: header2.copyWith(
                    color: isDark ? Colors.white : const Color(0xFF1E293B),
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  "Merowish will review and correct this item's pricing shortly. You will receive an email and notification once it is updated. Until then, this item cannot be checked out. Do you want to proceed?",
                  textAlign: TextAlign.center,
                  style: header5.copyWith(
                    color: isDark ? Colors.white70 : const Color(0xFF475569),
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 32),
                Row(
                  children: [
                    Expanded(
                      child: TextButton(
                        onPressed: () => Get.back(),
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          backgroundColor: isDark
                              ? const Color(0xFF334155)
                              : const Color(0xFFE2E8F0),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        child: Text(
                          'Cancel',
                          style: header4.copyWith(
                            color: isDark
                                ? Colors.white70
                                : const Color(0xFF475569),
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () {
                          Get.back();
                          controller.requestPriceCorrection(item);
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF4F46E5),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        child: Text(
                          'Proceed',
                          style: header4.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showCostBreakdown(BuildContext context, bool isDark, CartItem item) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _buildCostBreakdownSheet(context, isDark, item),
    );
  }

  Widget _buildCostBreakdownSheet(
    BuildContext context,
    bool isDark,
    CartItem item,
  ) {
    final controller = Get.find<CartController>();
    return Obx(() {
      // Trigger Obx when cartItems changes
      controller.cartItems.length;

      final breakdown = item.breakdown;
      final isNpr = controller.isNprSelected.value;
      final rate = CartController.nprToInrRate;
      final format = NumberFormat.currency(
        symbol: isNpr ? 'रु ' : '₹',
        decimalDigits: 2,
      );

      final itemSubtotalNpr = controller.hasDiscount
          ? (breakdown.finalAmount - breakdown.shippingCharge)
          : (breakdown.subtotal > 0
              ? breakdown.subtotal
              : (breakdown.priceNpr +
                  breakdown.importDuty +
                  breakdown.exciseDuty +
                  breakdown.serviceFee +
                  breakdown.vat));

      final vatNpr = controller.hasDiscount
          ? ((itemSubtotalNpr / (1 + (breakdown.vatPercent / 100))) *
              (breakdown.vatPercent / 100))
          : breakdown.vat;

      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1E293B) : Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.receipt_long_rounded,
                      color: ThemeColor.slate400,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Cost Breakdown (x${item.quantity})',
                      style: header3.copyWith(
                        color: isDark ? Colors.white : ThemeColor.slate800,
                      ),
                    ),
                  ],
                ),
                GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: isDark
                          ? Colors.white.withOpacity(0.05)
                          : const Color(0xFFF3F4F6),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.close_rounded,
                      size: 20,
                      color: isDark ? Colors.white : ThemeColor.slate800,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            _buildBreakdownRow(
              'Item Total (INR)',
              '₹${(item.priceInr * item.quantity).toStringAsFixed(2)}',
              isDark,
            ),
            _buildBreakdownRow(
              'NPR Equivalent',
              'रु ${breakdown.priceNpr.toStringAsFixed(2)}',
              isDark,
            ),
            if (breakdown.importDuty > 0)
              _buildBreakdownRow(
                'Import Duty',
                format.format(
                  isNpr ? breakdown.importDuty : breakdown.importDuty / rate,
                ),
                isDark,
                labelWidget: _buildImportDutyLabel(
                  context,
                  'Import Duty',
                  breakdown.importSubcategory,
                  importPercent: breakdown.importPercent,
                ),
              ),
            if (breakdown.exciseDuty > 0)
              _buildBreakdownRow(
                'Excise Duty (${breakdown.excisePercent}%)',
                format.format(
                  isNpr ? breakdown.exciseDuty : breakdown.exciseDuty / rate,
                ),
                isDark,
              ),
            if (breakdown.serviceFee > 0)
              _buildBreakdownRow(
                'Service Charge (${breakdown.serviceFeePercent}%)',
                format.format(
                  isNpr ? breakdown.serviceFee : breakdown.serviceFee / rate,
                ),
                isDark,
              ),
            if (controller.hasDiscount && breakdown.discountAmount > 0)
              _buildBreakdownRow(
                'Only For You',
                '- ${format.format(isNpr ? breakdown.discountAmount : breakdown.discountAmount / rate)}',
                isDark,
                isGreen: true,
              ),
            if (controller.hasDiscount && breakdown.dstAmount > 0)
              _buildBreakdownRow(
                'Additional Diamond Discount',
                '- ${format.format(isNpr ? breakdown.dstAmount : breakdown.dstAmount / rate)}',
                isDark,
                isGreen: true,
              ),
            if (vatNpr > 0 || breakdown.vat > 0)
              _buildBreakdownRow(
                'VAT (${breakdown.vatPercent}%)',
                format.format(isNpr ? vatNpr : vatNpr / rate),
                isDark,
              ),
            const SizedBox(height: 8),
            const Divider(height: 1, indent: 0, endIndent: 0),
            const SizedBox(height: 16),
            _buildBreakdownRow(
              'Subtotal',
              format.format(isNpr ? itemSubtotalNpr : itemSubtotalNpr / rate),
              isDark,
              isBold: true,
            ),
            if (breakdown.shippingCharge > 0)
              _buildBreakdownRow(
                breakdown.isVolumetricApplied
                    ? 'Volumetric Int\'l Shipping(${breakdown.chargeableWeight}kg)'
                    : 'Shipping (${breakdown.chargeableWeight}kg)',
                format.format(
                  isNpr
                      ? breakdown.shippingCharge
                      : breakdown.shippingCharge / rate,
                ),
                isDark,
              ),
            const SizedBox(height: 16),
            const Divider(height: 1, thickness: 1.5),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Total Payable',
                  style: header2.copyWith(
                    color: isDark ? Colors.white : ThemeColor.slate800,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  format.format(
                    isNpr
                        ? (controller.hasDiscount
                              ? breakdown.finalAmount
                              : breakdown.grossTotal)
                        : (controller.hasDiscount
                                  ? breakdown.finalAmount
                                  : breakdown.grossTotal) /
                              rate,
                  ),
                  style: header2.copyWith(
                    color: isDark ? Colors.white : ThemeColor.slate800,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
          ],
        ),
      );
    });
  }

  Widget _buildBreakdownRow(
    String label,
    String value,
    bool isDark, {
    Widget? labelWidget,
    String? forceCurrency,
    bool isBold = false,
    bool isGreen = false,
  }) {
    // If forceCurrency is provided, we might need to replace the symbol in the value
    // However, it's safer to just handle it in the caller or here via simple string replace if we know the current symbol
    // For now, we assume the caller provides a formatted value, but we can customize the style
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child:
                    labelWidget ??
                    Text(
                      label,
                      style: (isBold ? header5 : header5).copyWith(
                        color: isBold
                            ? (isDark ? Colors.white : ThemeColor.slate800)
                            : ThemeColor.slate500,
                        fontWeight: isBold
                            ? FontWeight.bold
                            : FontWeight.normal,
                      ),
                    ),
              ),
              Text(
                value,
                style: (isBold ? header4 : header5).copyWith(
                  color: isGreen
                      ? ThemeColor.success
                      : (isDark ? Colors.white : ThemeColor.slate800),
                  fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Divider(height: 1, color: ThemeColor.slate100.withOpacity(0.1)),
        ],
      ),
    );
  }

  Widget _buildImportDutyLabel(
    BuildContext context,
    String label,
    String? subcategory, {
    double importPercent = 0,
  }) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(
          label,
          style: header5.copyWith(
            color: ThemeColor.slate500,
            fontWeight: FontWeight.normal,
          ),
        ),
        const SizedBox(width: 4),
        _ImportDutyInfoIcon(
          subcategory: subcategory,
          importPercent: importPercent,
          hasInfo: true,
        ),
      ],
    );
  }

  Widget _buildCartItem(
    BuildContext context,
    CartController controller,
    int index,
    NumberFormat format,
    bool isNpr,
  ) {
    final item = controller.cartItems[index];
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final qState = item.quoteState.toLowerCase();
    final bLabel = item.badgeLabel.toLowerCase();
    final isResolved =
        item.priceCorrectionStatus.toLowerCase() == 'resolved' ||
        item.priceCorrectionStatus.toLowerCase() == 'applied';
    final isPending =
        (qState == 'correction_pending' ||
            bLabel.contains('pending') ||
            item.priceCorrectionStatus.toLowerCase() == 'pending' ||
            !item.payable) &&
        !isResolved;
    final isApplied =
        isResolved ||
        qState == 'correction_applied' ||
        bLabel.contains('applied');

    return FadeInUp(
      duration: Duration(milliseconds: 300 + (index * 100)),
      child: Opacity(
        opacity: isPending ? 0.6 : 1.0,
        child: Container(
          margin: const EdgeInsets.only(bottom: 20),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1E293B) : Colors.white,
            borderRadius: BorderRadius.circular(32),
            border: Border.all(
              color: isDark
                  ? Colors.white.withOpacity(0.05)
                  : const Color(0xFFE5E7EB),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    GestureDetector(
                      onTap: isPending
                          ? null
                          : () {
                              if (item.productLink.isNotEmpty) {
                                Get.to(
                                  () => WebViewScreen(
                                    url: item.productLink,
                                    title: item.name,
                                    isGeneral: true,
                                  ),
                                );
                              }
                            },
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(20),
                        child: CachedNetworkImage(
                          imageUrl: item.imageUrl,
                          width: 90,
                          height: 90,
                          fit: BoxFit.cover,
                          errorWidget: (context, url, error) => Image.asset(
                            AppAssets.whiteLogo,
                            fit: BoxFit.contain,
                            color: ThemeColor.slate300,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: GestureDetector(
                                  onTap: isPending
                                      ? null
                                      : () {
                                          if (item.productLink.isNotEmpty) {
                                            Get.to(
                                              () => WebViewScreen(
                                                url: item.productLink,
                                                title: item.name,
                                                isGeneral: true,
                                              ),
                                            );
                                          }
                                        },
                                  child: Text(
                                    item.name,
                                    style: header5.copyWith(
                                      fontWeight: FontWeight.bold,
                                      color: isDark
                                          ? Colors.white
                                          : ThemeColor.slate800,
                                    ),
                                  ),
                                ),
                              ),
                              GestureDetector(
                                onTap: () => controller.removeItem(item),
                                child: Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: const BoxDecoration(
                                    color: Color(0xFFFEE2E2),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.delete_rounded,
                                    size: 16,
                                    color: Color(0xFFEF4444),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          if (isPending) ...[
                            const SizedBox(height: 4),
                            Text(
                              'Price correction requested',
                              style: header7.copyWith(
                                color: const Color(0xFFD97706),
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                          Obx(() {
                            final isNpr = controller.isNprSelected.value;
                            final displayPrice = isNpr
                                ? item.priceNpr
                                : item.priceInr;
                            final displayPrefix = isNpr ? 'NPR' : '₹';
                            final displayPriceStr = isNpr
                                ? '$displayPrefix ${displayPrice.toStringAsFixed(2)}'
                                : '$displayPrefix${displayPrice.toStringAsFixed(2)}';

                            // Secondary price is ALWAYS INR
                            final secondaryPrice = item.priceInr;

                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  displayPriceStr,
                                  style: header4.copyWith(
                                    fontWeight: FontWeight.bold,
                                    color: isDark
                                        ? Colors.white
                                        : ThemeColor.slate800,
                                  ),
                                ),
                                Text(
                                  'INR: ₹${secondaryPrice.toStringAsFixed(2)}',
                                  style: header6.copyWith(
                                    color: ThemeColor.slate400,
                                  ),
                                ),
                              ],
                            );
                          }),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: isDark
                            ? Colors.white.withOpacity(0.05)
                            : const Color(0xFFF3F4F6),
                        borderRadius: BorderRadius.circular(50),
                        border: Border.all(
                          color: isDark
                              ? Colors.white.withOpacity(0.1)
                              : const Color(0xFFE5E7EB),
                        ),
                      ),
                      child: Row(
                        children: [
                          _buildQtyBtn(
                            context,
                            Icons.remove,
                            isPending
                                ? () {}
                                : () => controller.decrementQuantity(item),
                          ),
                          const SizedBox(width: 16),
                          Text(
                            '${item.quantity}',
                            style: header4.copyWith(
                              color: isDark
                                  ? Colors.white
                                  : ThemeColor.slate800,
                            ),
                          ),
                          const SizedBox(width: 16),
                          _buildQtyBtn(
                            context,
                            Icons.add,
                            isPending
                                ? () {}
                                : () => controller.incrementQuantity(item),
                          ),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Obx(() {
                          final isNpr = controller.isNprSelected.value;
                          // Use item-specific rate for perfect alignment with mockup
                          final rate = (item.priceNpr > 0 && item.priceInr > 0)
                              ? (item.priceNpr / item.priceInr)
                              : CartController.nprToInrRate;

                          final b = item.breakdown;
                          final payableAmountNpr = controller.hasDiscount
                              ? b.finalAmount
                              : b.grossTotal;

                          final payableAmount = isNpr
                              ? payableAmountNpr
                              : (payableAmountNpr / rate);
                          final prefix = isNpr ? 'NPR' : '₹';
                          final payableStr = isNpr
                              ? '$prefix ${payableAmount.toStringAsFixed(2)}'
                              : '$prefix${payableAmount.toStringAsFixed(2)}';

                          return Text(
                            payableStr,
                            style: header4.copyWith(
                              color: isDark
                                  ? Colors.white
                                  : ThemeColor.slate800,
                              fontWeight: FontWeight.bold,
                            ),
                          );
                        }),
                        Text(
                          'Final Payable',
                          style: header7.copyWith(color: ThemeColor.slate400),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                GestureDetector(
                  onTap: () => _showCostBreakdown(context, isDark, item),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.transparent,
                      borderRadius: BorderRadius.circular(50),
                      border: Border.all(color: const Color(0xFFD1D5DB)),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.pie_chart_rounded,
                          size: 20,
                          color: Color(0xFF3B82F6),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          'View Breakdown',
                          style: header5.copyWith(
                            color: const Color(0xFF3B82F6),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (item.orderFlow.toUpperCase() == 'QUICK') ...[
                  const SizedBox(height: 16),
                  Divider(
                    height: 1,
                    color: isDark
                        ? Colors.white.withOpacity(0.08)
                        : const Color(0xFFE5E7EB),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Text.rich(
                          TextSpan(
                            children: [
                              TextSpan(
                                text:
                                    'Ai can make mistakes while generating price & weight, Final price can be changed. ',
                                style: header8.copyWith(
                                  color: const Color(0xFF1E40AF),
                                  fontSize: 10,
                                ),
                              ),
                              WidgetSpan(
                                alignment: PlaceholderAlignment.middle,
                                child: GestureDetector(
                                  onTap: () {
                                    final mainController =
                                        Get.find<MainController>();
                                    mainController.changeIndex(
                                      3,
                                    ); // Go to Profile/Support
                                    Get.to(() => const HelpSupportScreen());
                                  },
                                  child: Text(
                                    'Need Help?',
                                    style: header8.copyWith(
                                      color: const Color(0xFF1E40AF),
                                      fontWeight: FontWeight.bold,
                                      decoration: TextDecoration.underline,
                                      fontSize: 10,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          textAlign: TextAlign.start,
                        ),
                      ),
                      const SizedBox(width: 12),
                      if (isPending) ...[
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFEF3C7),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            'Correction Pending',
                            style: header8.copyWith(
                              color: const Color(0xFFD97706),
                              fontWeight: FontWeight.bold,
                              fontSize: 10,
                            ),
                          ),
                        ),
                      ] else if (isApplied) ...[
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFDCFCE7),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            'Correction Applied',
                            style: header8.copyWith(
                              color: const Color(0xFF15803D),
                              fontWeight: FontWeight.bold,
                              fontSize: 10,
                            ),
                          ),
                        ),
                      ] else ...[
                        OutlinedButton(
                          onPressed: () => _showPriceCorrectionDialog(
                            context,
                            item,
                            controller,
                          ),
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(
                              color: Color(0xFF2563EB),
                              width: 1.2,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          child: Text(
                            'Need Price Correction',
                            style: header8.copyWith(
                              color: const Color(0xFF2563EB),
                              fontWeight: FontWeight.bold,
                              fontSize: 10,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildQtyBtn(BuildContext context, IconData icon, VoidCallback onTap) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 26,
        height: 26,
        decoration: BoxDecoration(
          color: isDark ? ThemeColor.slate800 : ThemeColor.white,
          shape: BoxShape.circle,
          boxShadow: isDark
              ? null
              : [
                  BoxShadow(
                    color: ThemeColor.black.withOpacity(0.05),
                    blurRadius: 4,
                  ),
                ],
        ),
        child: Icon(
          icon,
          size: 14,
          color: Theme.of(context).colorScheme.onSurface,
        ),
      ),
    );
  }

  Widget _buildDiscountBanner(
    BuildContext context,
    CartController controller,
    NumberFormat format,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final theme = Theme.of(context);
    return Obx(() {
      final isApplied = controller.hasDiscount;
      final isNpr = controller.isNprSelected.value;
      final activeFormat = NumberFormat.currency(
        symbol: isNpr ? 'रु ' : '₹',
        decimalDigits: 2,
      );

      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF2D2E1A) : const Color(0xFFFFFBEB),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isDark ? const Color(0xFF45472A) : const Color(0xFFFEF3C7),
          ),
        ),
        child: isApplied
            ? Row(
                children: [
                  _PulseCircle(),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Exclusive Discount Applied!',
                          style: header8.copyWith(
                            color: isDark
                                ? const Color(0xFFFDE68A)
                                : const Color(0xFFB45309),
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        if (Get.find<AuthController>().user.value?.membership
                                ?.toLowerCase() ==
                            'diamond')
                          Text(
                            'Extra 1% diamond discount included',
                            style: header8.copyWith(
                              color: isDark
                                  ? const Color(0xFF94A3B8)
                                  : const Color(0xFF64748B),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  GestureDetector(
                    onTap: () => controller.removeDiscount(),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFE4E6),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        'Remove',
                        style: header8.copyWith(
                          color: const Color(0xFFE11D48),
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              )
            : Row(
                children: [
                  _PulseCircle(),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Only For You',
                          style: header8.copyWith(
                            color: isDark
                                ? const Color(0xFFFDE68A)
                                : const Color(0xFFB45309),
                          ),
                        ),
                        Text(
                          'Discount ${format.format(controller.onlyForYouDiscount)}',
                          style: header6.copyWith(
                            color: isDark
                                ? const Color(0xFFFDE68A)
                                : const Color(0xFFB45309),
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        if (Get.find<AuthController>().user.value?.membership
                                ?.toLowerCase() ==
                            'diamond')
                          Text(
                            'Extra 1% diamond discount available',
                            style: header8.copyWith(
                              color: isDark
                                  ? const Color(0xFF94A3B8)
                                  : const Color(0xFF64748B),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: () => controller.applyDiscount(),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF59E0B),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        'Apply Now',
                        textAlign: TextAlign.center,
                        style: header7.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
      );
    });
  }

  Widget _buildSummary(
    BuildContext context,
    CartController controller,
    NumberFormat format,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Obx(
      () => Container(
        margin: const EdgeInsets.symmetric(vertical: 24),
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1E293B) : Colors.white,
          borderRadius: BorderRadius.circular(32),
          border: Border.all(
            color: isDark
                ? Colors.white.withOpacity(0.05)
                : const Color(0xFFE5E7EB),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 20,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 1. Grand Total (which is the Subtotal before any opt-in discounts)
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Grand Total',
                  style: header4.copyWith(
                    fontWeight: FontWeight.bold,
                    color: isDark ? Colors.white : ThemeColor.slate800,
                  ),
                ),
                Text(
                  format.format(controller.activeSubtotal),
                  style: header4.copyWith(
                    fontWeight: FontWeight.bold,
                    color: isDark ? Colors.white : ThemeColor.slate800,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            // 2. Home Delivery
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Text(
                      'Home Delivery',
                      style: header6.copyWith(
                        color: isDark ? Colors.white : ThemeColor.slate800,
                      ),
                    ),
                    const SizedBox(width: 4),
                    const Text('📦', style: TextStyle(fontSize: 14)),
                  ],
                ),
                Row(
                  children: [
                    Text(
                      format.format(
                        controller.isNprSelected.value ? 110 : 110 / 1.6,
                      ),
                      style: header6.copyWith(
                        color: const Color(0xFFEF4444),
                        decoration: TextDecoration.lineThrough,
                      ),
                    ),
                    const SizedBox(width: 6),
                    const Text(
                      'FREE',
                      style: TextStyle(
                        color: Color(0xFF10B981),
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 24),
            // 2.5. Discount Row (if any active discount)
            Obx(() {
              if (controller.activeTotalDiscount > 0) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 24),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Discount',
                        style: header6.copyWith(
                          color: isDark ? Colors.white : ThemeColor.slate800,
                        ),
                      ),
                      Text(
                        '- ${format.format(controller.activeTotalDiscount)}',
                        style: header6.copyWith(
                          color: const Color(0xFF10B981),
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                );
              }
              return const SizedBox.shrink();
            }),
            // 3. Discount Banner (Only For You)
            _buildDiscountBanner(context, controller, format),
            const SizedBox(height: 24),
            // 4. Final Amount Banner
            Obx(
              () => Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 16,
                ),
                decoration: BoxDecoration(
                  color: controller.activeTotalDiscount > 0
                      ? (isDark
                            ? const Color(0xFF064E3B)
                            : const Color(0xFFECFDF5))
                      : (isDark
                            ? const Color(0xFF451A1A)
                            : const Color(0xFFFEF2F2)),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        const Text('💳', style: TextStyle(fontSize: 18)),
                        const SizedBox(width: 12),
                        Text(
                          'FINAL AMOUNT',
                          style: header6.copyWith(
                            color: isDark ? Colors.white : ThemeColor.slate800,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ],
                    ),
                    Text(
                      format.format(controller.activeFinalAmount),
                      style: header6.copyWith(
                        color: isDark ? Colors.white : ThemeColor.slate800,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            // 5. Advance & COD Split
            Row(
              children: [
                _buildSplitBox(
                  context,
                  'Advance (25%)',
                  format.format(controller.activeAdvance),
                ),
                const SizedBox(width: 16),
                _buildSplitBox(
                  context,
                  'COD (75%)',
                  format.format(controller.activeCod),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSplitBox(BuildContext context, String label, String value) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isDark ? ThemeColor.slate900 : ThemeColor.slate50,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Theme.of(context).dividerColor),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: header8.copyWith(color: ThemeColor.slate500)),
            const SizedBox(height: 6),
            Text(
              value,
              style: header5.copyWith(
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCartItemSkeleton() {
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(32),
      ),
      child: Row(
        children: [
          Container(
            width: 90,
            height: 90,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: double.infinity,
                  height: 16,
                  color: Colors.white,
                ),
                const SizedBox(height: 8),
                Container(width: 100, height: 14, color: Colors.white),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCheckoutBar(
    BuildContext context,
    CartController controller,
    NumberFormat format,
  ) {
    return Obx(
      () => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: ThemeColor.slate900,
              borderRadius: BorderRadius.circular(40),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Padding(
                  padding: const EdgeInsets.only(left: 12),
                  child: RichText(
                    text: TextSpan(
                      children: [
                        TextSpan(
                          text: 'Advance : ',
                          style: header6.copyWith(
                            color: ThemeColor.white.withOpacity(0.7),
                          ),
                        ),
                        TextSpan(
                          text: format.format(controller.activeAdvance),
                          style: header5.copyWith(
                            color: ThemeColor.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        TextSpan(
                          text: '  (25%)',
                          style: header7.copyWith(
                            color: ThemeColor.white.withOpacity(0.5),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                AppButton(
                  label: 'Pay now',
                  width: null,
                  height: 44,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  borderRadius: 30,
                  gradient: const LinearGradient(
                    colors: [ThemeColor.indigo500, ThemeColor.flipkartBlue],
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                  ),
                  icon: const Icon(
                    FontAwesomeIcons.bolt,
                    size: 14,
                    color: ThemeColor.white,
                  ),
                  textStyle: header6.copyWith(
                    color: ThemeColor.white,
                    fontWeight: FontWeight.bold,
                  ),
                  onTap: controller.activeCheckoutItems.isEmpty
                      ? null
                      : () async {
                          final List<String> keys = controller
                              .activeCheckoutItems
                              .map((e) => e.key)
                              .toList();
                          final checkoutId = await controller.processCheckout(
                            itemKeys: keys,
                            applyDiscount: controller.hasDiscount,
                          );
                          if (checkoutId != null) {
                            Get.to(
                              () => PaymentScreen(
                                amount: controller.activeAdvance,
                                currency: controller.isNprSelected.value
                                    ? 'NPR'
                                    : 'INR',
                                checkoutId: checkoutId,
                                itemsTotal: controller.isNprSelected.value
                                    ? controller.activeSubtotalNpr
                                    : controller.activeSubtotalNpr /
                                          CartController.nprToInrRate,
                                discount: controller.activeTotalDiscount,
                                deliveryCharge: 0.0,
                                netTotal: controller.activeFinalAmount,
                                advancePercent: 25,
                                items: controller.activeCheckoutItems.map((
                                  item,
                                ) {
                                  final b = item.breakdown;
                                  final payableAmountNpr =
                                      controller.hasDiscount
                                      ? b.finalAmount
                                      : b.grossTotal;

                                  final rate =
                                      (item.priceNpr > 0 && item.priceInr > 0)
                                      ? (item.priceNpr / item.priceInr)
                                      : CartController.nprToInrRate;

                                  final finalPrice =
                                      controller.isNprSelected.value
                                      ? payableAmountNpr
                                      : (payableAmountNpr / rate);

                                  return PaymentItem(
                                    name: item.name,
                                    imageUrl: item.imageUrl,
                                    quantity: item.quantity,
                                    weight: item.weight,
                                    price: finalPrice,
                                  );
                                }).toList(),
                              ),
                            );
                          }
                        },
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          const PolicyDisclaimer(),
        ],
      ),
    );
  }
}

class _PulseCircle extends StatefulWidget {
  @override
  _PulseCircleState createState() => _PulseCircleState();
}

class _PulseCircleState extends State<_PulseCircle>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 1),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Container(
          width: 14,
          height: 14,
          decoration: BoxDecoration(
            color: ThemeColor.success,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: ThemeColor.success.withOpacity(
                  0.7 * (1 - _controller.value),
                ),
                spreadRadius: 8 * _controller.value,
              ),
            ],
          ),
        );
      },
    );
  }
}

/// A self-contained info icon that shows a dark styled tooltip bubble
/// with the subcategory name and import duty percentage on tap.
class _ImportDutyInfoIcon extends StatefulWidget {
  final String? subcategory;
  final double importPercent;
  final bool hasInfo;

  const _ImportDutyInfoIcon({
    this.subcategory,
    this.importPercent = 0,
    this.hasInfo = false,
  });

  @override
  State<_ImportDutyInfoIcon> createState() => _ImportDutyInfoIconState();
}

class _ImportDutyInfoIconState extends State<_ImportDutyInfoIcon>
    with SingleTickerProviderStateMixin {
  OverlayEntry? _overlayEntry;
  final GlobalKey _iconKey = GlobalKey();
  late AnimationController _animCtrl;
  late Animation<double> _fadeAnim;

  @override
  void initState() {
    super.initState();
    _animCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 180),
    );
    _fadeAnim = CurvedAnimation(parent: _animCtrl, curve: Curves.easeOut);
  }

  @override
  void dispose() {
    _removeOverlay();
    _animCtrl.dispose();
    super.dispose();
  }

  void _removeOverlay() {
    _overlayEntry?.remove();
    _overlayEntry = null;
  }

  void _toggleTooltip() {
    if (_overlayEntry != null) {
      _animCtrl.reverse().then((_) => _removeOverlay());
      return;
    }

    final renderBox = _iconKey.currentContext?.findRenderObject() as RenderBox?;
    if (renderBox == null) return;

    final offset = renderBox.localToGlobal(Offset.zero);
    final size = renderBox.size;

    final subcategory = widget.subcategory ?? '';
    final percent = widget.importPercent;
    final tooltipLine = subcategory.isNotEmpty
        ? (percent > 0
              ? '$subcategory - Import Duty ${percent.toStringAsFixed(0)}%'
              : subcategory)
        : 'Import Duty ${percent.toStringAsFixed(0)}%';

    final screenWidth = MediaQuery.of(context).size.width;
    double leftPosition =
        offset.dx -
        110 +
        size.width / 2; // Center horizontally assuming tooltip width is 220
    if (leftPosition < 10) {
      leftPosition = 10;
    } else if (leftPosition + 220 > screenWidth - 10) {
      leftPosition = screenWidth - 220 - 10;
    }

    final iconCenterX = offset.dx + size.width / 2;
    final arrowLeft =
        iconCenterX - leftPosition - 4; // 4 is half of arrow width

    _overlayEntry = OverlayEntry(
      builder: (ctx) => Stack(
        children: [
          // Transparent barrier to dismiss on outside tap
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.translucent,
              onTap: () {
                _animCtrl.reverse().then((_) => _removeOverlay());
              },
            ),
          ),
          Positioned(
            top: offset.dy - 72,
            left: leftPosition,
            child: FadeTransition(
              opacity: _fadeAnim,
              child: Material(
                color: Colors.transparent,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      constraints: const BoxConstraints(maxWidth: 220),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF1E293B),
                        borderRadius: BorderRadius.circular(10),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.25),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text(
                            'Sub-category',
                            style: TextStyle(
                              color: Color(0xFF94A3B8),
                              fontSize: 10,
                              fontWeight: FontWeight.w500,
                              letterSpacing: 0.4,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            tooltipLine,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Positioned(
                      bottom: -4,
                      left: arrowLeft,
                      child: Transform.rotate(
                        angle: 3.14159 / 4,
                        child: Container(
                          width: 8,
                          height: 8,
                          color: const Color(0xFF1E293B),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );

    Overlay.of(context).insert(_overlayEntry!);
    _animCtrl.forward();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      key: _iconKey,
      onTap: _toggleTooltip,
      child: const Icon(
        Icons.info_outline_rounded,
        size: 17,
        color: Color(0xFF94A3B8),
      ),
    );
  }
}
