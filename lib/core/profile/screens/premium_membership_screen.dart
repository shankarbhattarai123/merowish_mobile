import 'package:flutter/material.dart';
import 'package:merowish/utils/styles.dart';
import 'package:merowish/utils/theme_colors.dart';
import 'package:get/get.dart';
import 'package:animate_do/animate_do.dart';
import 'package:merowish/core/global/controller/theme_controller.dart';
import 'package:merowish/core/profile/screens/membership_payment_screen.dart';
import 'package:merowish/core/profile/controller/membership_controller.dart';

class PremiumMembershipScreen extends StatelessWidget {
  const PremiumMembershipScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final themeController = Get.find<ThemeController>();
    final membershipController = Get.put(MembershipController());

    return Obx(() {
      themeController.isDarkMode;
      final theme = Theme.of(context);
      final isDark = theme.brightness == Brightness.dark;

      return Scaffold(
        backgroundColor: isDark ? ThemeColor.slate900 : const Color(0xFFF8FAFC),
        appBar: AppBar(
          title: Text(
            'Premium Membership',
            style: header2.copyWith(color: theme.colorScheme.onSurface),
          ),
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.white,
          elevation: 1,
          scrolledUnderElevation: 0,
          centerTitle: true,
          leading: IconButton(
            icon: Icon(
              Icons.arrow_back_ios_new_rounded,
              color: theme.colorScheme.onSurface,
              size: 20,
            ),
            onPressed: () => Navigator.pop(context),
          ),
        ),
        body: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Column(
            children: [
              const SizedBox(height: 32),

              // Exclusive Benefits Pill
              FadeInDown(
                duration: const Duration(milliseconds: 500),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: ThemeColor.indigo500.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(30),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.diamond_rounded,
                        color: ThemeColor.indigo500,
                        size: 16,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Exclusive Benefits',
                        style: header6.copyWith(
                          color: ThemeColor.indigo500,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 24),

              FadeInDown(
                delay: const Duration(milliseconds: 100),
                child: Text(
                  'Upgrade Your Experience',
                  style: header1.copyWith(
                    fontSize: 26,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              FadeInDown(
                delay: const Duration(milliseconds: 200),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 40),
                  child: Text(
                    'Choose a Plan and Unlock Priority Shipping, Special Discounts, & 24/7 Customer Support.',
                    textAlign: TextAlign.center,
                    style: header6.copyWith(
                      color: ThemeColor.slate400,
                      height: 1.5,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 40),

              if (membershipController.isFetchingInfo.value)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 50),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (membershipController.membershipPlans.isNotEmpty)
                ...membershipController.membershipPlans.asMap().entries.map((
                  entry,
                ) {
                  final index = entry.key;
                  final plan = entry.value as Map;
                  final String title = plan['name'] ?? 'Plan ${index + 1}';
                  final String price = plan['price']?.toString() ?? '0';
                  final String duration =
                      plan['duration_label']?.toString() ?? '3 months';
                  final String description = plan['duration_label'] != null
                      ? 'Billed once every $duration'
                      : 'Billed once';

                  // Extract dynamic features from HTML string using Regex
                  List<String> featureList = [];
                  final String htmlDesc =
                      plan['description_html']?.toString() ?? '';
                  if (htmlDesc.isNotEmpty) {
                    final RegExp exp = RegExp(
                      r'<li[^>]*>(.*?)<\/li>',
                      caseSensitive: false,
                    );
                    final Iterable<RegExpMatch> matches = exp.allMatches(
                      htmlDesc,
                    );
                    featureList = matches
                        .map((m) {
                          // Strip all nested inner HTML tags
                          String cleanText =
                              m
                                  .group(1)
                                  ?.replaceAll(RegExp(r'<[^>]*>'), '')
                                  .trim() ??
                              '';
                          // Manually decode standard HTML entities avoiding external packages
                          cleanText = cleanText
                              .replaceAll('&amp;', '&')
                              .replaceAll('&lt;', '<')
                              .replaceAll('&gt;', '>')
                              .replaceAll('&quot;', '"')
                              .replaceAll('&#39;', "'")
                              .replaceAll('&nbsp;', ' ');
                          return cleanText;
                        })
                        .where((s) => s.isNotEmpty)
                        .toList();
                  }

                  // Provide logical UI variants based on keywords/badges
                  final String badge =
                      plan['badge']?.toString().toUpperCase() ?? '';
                  final bool isPopular =
                      badge == 'MOST POPULAR' ||
                      title.toLowerCase().contains('gold');
                  final bool isBestValue =
                      badge == 'BEST VALUE' ||
                      title.toLowerCase().contains('diamond');
                  final bool isSilver =
                      plan['theme'] == 'silver' || (!isPopular && !isBestValue);
                  final IconData icon = isBestValue
                      ? Icons.diamond_rounded
                      : (isPopular
                            ? Icons.workspace_premium_rounded
                            : Icons.star_rounded);

                  final bool isCurrent = plan['is_current'] == true;
                  final bool canUpgrade = plan['can_upgrade'] == true;

                  return Column(
                    children: [
                      _buildPlanCard(
                        context: context,
                        title: title,
                        planId:
                            plan['id']?.toString() ?? (index + 1).toString(),
                        subtitle: description,
                        price: price,
                        duration: duration,
                        savingsText:
                            plan['plan_note']?.toString() ??
                            'Enjoy premium membership benefits',
                        icon: icon,
                        isSilver: isSilver,
                        isPopular: isPopular,
                        isCurrent: isCurrent,
                        canUpgrade: canUpgrade,
                        isBestValue: isBestValue,
                        hasPremiumClub: isBestValue,
                        features: featureList,
                      ),
                      const SizedBox(height: 32),
                    ],
                  );
                })
              else
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 50),
                  child: Center(child: Text("No membership plans available.")),
                ),

              const SizedBox(height: 8),

              // Footer row
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 40),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _buildFooterItem(
                      Icons.lock_rounded,
                      'Secure payment',
                      context,
                    ),
                    _buildFooterItem(
                      Icons.refresh_rounded,
                      'Cancel anytime',
                      context,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              _buildFooterItem(
                Icons.headset_mic_rounded,
                'Priority support',
                context,
              ),

              const SizedBox(height: 150),
            ],
          ),
        ),
      );
    });
  }

  Widget _buildPlanCard({
    required BuildContext context,
    required String title,
    required String planId,
    required String subtitle,
    required String price,
    required String duration,
    required String savingsText,
    required IconData icon,
    required List<String> features,
    bool isSilver = false,
    bool isPopular = false,
    bool isCurrent = false,
    bool canUpgrade = true,
    bool isBestValue = false,
    bool hasPremiumClub = false,
  }) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              color: isCurrent
                  ? ThemeColor.success.withOpacity(0.03)
                  : theme.colorScheme.surface,
              borderRadius: BorderRadius.circular(40),
              border: Border.all(
                color: isCurrent
                    ? ThemeColor.success
                    : isPopular
                    ? ThemeColor.amber500.withOpacity(0.8)
                    : isBestValue
                    ? ThemeColor.pink500.withOpacity(0.8)
                    : theme.dividerColor.withOpacity(0.5),
                width: isCurrent || isPopular || isBestValue ? 2.5 : 1.5,
              ),
              boxShadow: [
                BoxShadow(
                  color:
                      (isCurrent
                              ? ThemeColor.success
                              : isPopular
                              ? ThemeColor.amber500
                              : isBestValue
                              ? ThemeColor.pink500
                              : Colors.black)
                          .withOpacity(isDark ? 0.2 : 0.05),
                  blurRadius: 20,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: header1.copyWith(
                              fontSize: 28,
                              color: isPopular
                                  ? ThemeColor.amber800
                                  : isBestValue
                                  ? ThemeColor.pinkDeep
                                  : theme.colorScheme.onSurface,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            subtitle,
                            style: header7.copyWith(color: ThemeColor.slate400),
                          ),
                        ],
                      ),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color:
                              (isPopular
                                      ? ThemeColor.amber100
                                      : isBestValue
                                      ? ThemeColor.pinkContainer
                                      : ThemeColor.slate100)
                                  .withOpacity(isDark ? 0.1 : 0.6),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          icon,
                          color: isPopular
                              ? ThemeColor.amber500
                              : isBestValue
                              ? ThemeColor.pink500
                              : ThemeColor.slate600,
                          size: 24,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(
                        'रु $price',
                        style: header1.copyWith(
                          fontSize: 36,
                          color: theme.colorScheme.onSurface,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '/ $duration',
                        style: header5.copyWith(color: ThemeColor.slate400),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    savingsText,
                    style: header6.copyWith(
                      color: isPopular
                          ? ThemeColor.success
                          : ThemeColor.slate400,
                      fontWeight: isPopular
                          ? FontWeight.bold
                          : FontWeight.normal,
                    ),
                  ),
                  const SizedBox(height: 28),
                  ...features.map(
                    (f) => Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.check_circle_rounded,
                            color: ThemeColor.success,
                            size: 20,
                          ),
                          const SizedBox(width: 12),
                          Text(
                            f,
                            style: header5.copyWith(
                              color: theme.colorScheme.onSurface.withOpacity(
                                0.8,
                              ),
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  if (hasPremiumClub) ...[
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: ThemeColor.pink500.withOpacity(0.05),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: ThemeColor.pinkContainer),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.diamond_rounded,
                            color: ThemeColor.pink500,
                            size: 24,
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Join 1% Premium Club',
                                  style: header5.copyWith(
                                    color: ThemeColor.pinkDeep,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Enjoy Flat 1% Extra Discount on Every Purchase!',
                                  style: header7.copyWith(
                                    color: ThemeColor.pink500,
                                    height: 1.3,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  const SizedBox(height: 32),

                  if (isCurrent)
                    Container(
                      width: double.infinity,
                      height: 60,
                      decoration: BoxDecoration(
                        color: ThemeColor.success.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: ThemeColor.success),
                      ),
                      alignment: Alignment.center,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.check_circle_rounded,
                            color: ThemeColor.success,
                            size: 24,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Current Active Plan',
                            style: header4.copyWith(
                              color: ThemeColor.success,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    )
                  else if (canUpgrade)
                    Container(
                      width: double.infinity,
                      height: 60,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [ThemeColor.indigo600, Color(0xFF8B5CF6)],
                          begin: Alignment.centerLeft,
                          end: Alignment.centerRight,
                        ),
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: ThemeColor.indigo600.withOpacity(0.3),
                            blurRadius: 12,
                            offset: const Offset(0, 5),
                          ),
                        ],
                      ),
                      child: ElevatedButton(
                        onPressed: () {
                          final double amount = double.tryParse(price) ?? 0.0;
                          Get.to(
                            () => MembershipPaymentScreen(
                              tier: title,
                              amount: amount,
                              duration: duration,
                              planId: planId,
                            ),
                          );
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.transparent,
                          shadowColor: Colors.transparent,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              'Choose $title',
                              style: header4.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(width: 8),
                            const Icon(
                              Icons.arrow_forward_rounded,
                              color: Colors.white,
                              size: 20,
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),

          // Badges
          if (isPopular)
            Positioned(
              top: -15,
              right: -5,
              child: Container(
                padding: const EdgeInsets.all(2), // Outer glow effect space
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: ThemeColor.amber500,
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(20),
                      bottomLeft: Radius.circular(20),
                      topRight: Radius.circular(20),
                      bottomRight: Radius.circular(4),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: ThemeColor.amber500.withOpacity(0.3),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.local_fire_department_rounded,
                        color: Colors.white,
                        size: 14,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'MOST POPULAR',
                        style: header8.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

          if (isBestValue)
            Positioned(
              top: -15,
              right: -5,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Color(0xFFEC4899), Color(0xFFA855F7)],
                  ),
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(20),
                    bottomLeft: Radius.circular(20),
                    topRight: Radius.circular(20),
                    bottomRight: Radius.circular(4),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.auto_awesome_rounded,
                      color: Colors.white,
                      size: 14,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'BEST VALUE',
                      style: header8.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildFooterItem(IconData icon, String label, BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: ThemeColor.indigo500, size: 20),
        const SizedBox(width: 10),
        Text(
          label,
          style: header6.copyWith(
            color: isDark ? ThemeColor.slate300 : ThemeColor.slate800,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }
}
