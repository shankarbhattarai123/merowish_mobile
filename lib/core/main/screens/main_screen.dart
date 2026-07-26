import 'package:merowish/utils/styles.dart';
import 'package:flutter/material.dart';
import 'package:merowish/core/home/screens/home_screen.dart';
import 'package:merowish/core/profile/screens/profile_screen.dart';
import 'package:merowish/core/calculator/screens/calculator_screen.dart';
import 'package:merowish/core/shipment/screens/shipment_screen.dart';
import 'package:merowish/utils/app_assets.dart';
import 'package:merowish/utils/theme_colors.dart';
import 'package:get/get.dart';
import 'package:merowish/core/main/controller/main_controller.dart';
import 'package:merowish/core/global/controller/theme_controller.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:merowish/core/home/screens/partner_stores_screen.dart';
import 'package:merowish/core/auth/controller/auth_controller.dart';
import 'package:animate_do/animate_do.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'dart:ui';
import 'package:merowish/core/shipment/screens/self_order_screen.dart';
import 'package:merowish/core/profile/controller/membership_controller.dart';
import 'package:merowish/utils/order_utils.dart';

import 'package:merowish/core/profile/screens/premium_membership_screen.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  final controller = Get.put(MainController());
  final themeController = Get.find<ThemeController>();
  final authController = Get.find<AuthController>();
  final membershipController = Get.put(MembershipController());

  final List<Widget> _screens = [
    const HomeScreen(),
    const CalculatorScreen(),
    const ShipmentScreen(),
    const ProfileScreen(),
  ];

  Future<void> _launchWhatsApp() async {
    final String phone = OrderUtils.getWhatsAppNumber();
    final Uri url = Uri.parse('https://wa.me/$phone');
    final Uri whatsappUrl = Uri.parse('whatsapp://send?phone=$phone');

    try {
      bool launched = await launchUrl(url, mode: LaunchMode.externalApplication);
      if (!launched) {
        await launchUrl(whatsappUrl, mode: LaunchMode.externalApplication);
      }
    } catch (e) {
      debugPrint('Error launching WhatsApp from Main: $e');
      try {
        await launchUrl(url, mode: LaunchMode.platformDefault);
      } catch (_) {}
    }
  }

  void _showQuickOrderDialog() {
    if (!authController.isLoggedIn.value) {
      Get.toNamed('/login');
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const PartnerStoresScreen(filter: 'home'),
      ),
    );
  }

  void _openBuyForMe() {
    if (!authController.isLoggedIn.value) {
      Get.toNamed('/login');
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const PartnerStoresScreen(filter: 'other'),
      ),
    );
  }

  void _openSelfOrder() {
    if (!authController.isLoggedIn.value) {
      Get.toNamed('/login');
      return;
    }

    if (!membershipController.hasActiveMembership) {
      Get.to(() => const PremiumMembershipScreen());
      return;
    }
    Get.to(() => const SelfOrderScreen());
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      // Accessing themeController.isDarkMode ensures this Obx rebuilds when theme changes
      themeController.isDarkMode;
      final theme = Theme.of(context);
      final isDark = theme.brightness == Brightness.dark;

      return Scaffold(
        resizeToAvoidBottomInset: false,
        body: Stack(
          children: [
            Positioned.fill(
              child: IndexedStack(
                index: controller.currentIndex.value,
                children: _screens,
              ),
            ),
            // Blur Background when menu is open
            Positioned.fill(
              child: IgnorePointer(
                ignoring: !controller.isMenuOpen.value,
                child: TweenAnimationBuilder<double>(
                  tween: Tween<double>(
                    begin: 0.0,
                    end: controller.isMenuOpen.value ? 10.0 : 0.0,
                  ),
                  duration: const Duration(milliseconds: 300),
                  builder: (context, value, child) {
                    if (value == 0) return const SizedBox.shrink();
                    return BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: value, sigmaY: value),
                      child: GestureDetector(
                        onTap: () => controller.toggleMenu(),
                        child: Container(
                          color: Colors.black.withOpacity((value / 10.0) * 0.2),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),

            // Centered Vertical Menu Buttons
            Positioned.fill(
              child: Obx(() {
                if (!controller.isMenuOpen.value) {
                  return const SizedBox.shrink();
                }
                return Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      FadeInUp(
                        duration: const Duration(milliseconds: 300),
                        child: SizedBox(
                          width: 280, // Increased width from 220
                          child: _buildPillButton(
                            label: 'QUICK ORDER',
                            icon: Icons.bolt_rounded,
                            isPrimary: true,
                            onTap: _showQuickOrderDialog,
                          ),
                        ),
                      ),
                      const SizedBox(height: 24), // Increased spacing
                      FadeInUp(
                        delay: const Duration(milliseconds: 100),
                        duration: const Duration(milliseconds: 300),
                        child: SizedBox(
                          width: 280,
                          child: _buildPillButton(
                            label: 'BUY FOR ME',
                            iconPath: AppAssets.buyForMeGif,
                            onTap: _openBuyForMe,
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                      FadeInUp(
                        delay: const Duration(milliseconds: 200),
                        duration: const Duration(milliseconds: 300),
                        child: SizedBox(
                          width: 280,
                          child: _buildPillButton(
                            label: 'SELF ORDER',
                            iconPath: AppAssets.selfOrderGif,
                            onTap: _openSelfOrder,
                          ),
                        ),
                      ),
                      const SizedBox(
                        height: 80,
                      ), // Offset from the center for visual balance
                    ],
                  ),
                );
              }),
            ),

            // Tab Bar Background
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: Container(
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
                child: Row(
                  children: [
                    Expanded(
                      child: _buildNavItem(
                        0,
                        Icons.home_rounded,
                        Icons.home_outlined,
                        'Home',
                      ),
                    ),
                    Expanded(
                      child: _buildNavItem(
                        1,
                        Icons.calculate_rounded,
                        Icons.calculate_outlined,
                        'Calculator',
                      ),
                    ),
                    const SizedBox(width: 80), // Space for the big FAB
                    Expanded(
                      child: _buildNavItem(
                        2,
                        Icons.local_shipping_rounded,
                        Icons.local_shipping_outlined,
                        'Shipment',
                      ),
                    ),
                    Expanded(
                      child: _buildNavItem(
                        3,
                        Icons.person_rounded,
                        Icons.person_outline_rounded,
                        'Profile',
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Toggle FAB (Big Center Icon)
            Positioned(
              bottom: 22.5,
              left: 0,
              right: 0,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  GestureDetector(
                    onTap: () => controller.toggleMenu(),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      height: 68,
                      width: 68,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: controller.isMenuOpen.value
                            ? const Color(0xFFC7B1F3) // Light purple from image
                            : null,
                        gradient: controller.isMenuOpen.value
                            ? null
                            : const LinearGradient(
                                colors: [
                                  ThemeColor.pink,
                                  ThemeColor.deepPurple,
                                ],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                        boxShadow: [
                          BoxShadow(
                            color:
                                (controller.isMenuOpen.value
                                        ? const Color(0xFFC7B1F3)
                                        : ThemeColor.pink)
                                    .withOpacity(0.4),
                            blurRadius: 15,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: Center(
                        child: controller.isMenuOpen.value
                            ? AnimatedRotation(
                                turns: 0.125, // 45 degrees
                                duration: const Duration(milliseconds: 300),
                                child: const Icon(
                                  Icons.add_rounded,
                                  color: Colors.white,
                                  size: 32,
                                ),
                              )
                            : ClipOval(
                                child: Image.asset(
                                  AppAssets.quickOrder,
                                  width: 68,
                                  height: 68,
                                  fit: BoxFit.cover,
                                ),
                              ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Create Order',
                    style: header8.copyWith(
                      color: controller.isMenuOpen.value
                          ? ThemeColor.indigo500
                          : ThemeColor.slate400,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    });
  }

  Widget _buildPillButton({
    required String label,
    IconData? icon,
    String? iconPath,
    bool isPrimary = false,
    required VoidCallback onTap,
  }) {
    final gradient = isPrimary
        ? const LinearGradient(
            colors: [ThemeColor.pink, ThemeColor.deepPurple],
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
          )
        : const LinearGradient(
            colors: [Color(0xFFC7B1F3), Color(0xFF9E89E3)],
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
          );

    return GestureDetector(
      onTap: () {
        controller.toggleMenu();
        onTap();
      },
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Background Pill
          Container(
            height: 70, // Increased height from 55
            width: double.infinity,
            decoration: BoxDecoration(
              gradient: gradient,
              borderRadius: BorderRadius.circular(40),
              boxShadow: [
                BoxShadow(
                  color: gradient.colors.first.withOpacity(0.3),
                  blurRadius: 15,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: isPrimary
                ? ClipRRect(
                    borderRadius: BorderRadius.circular(50),
                    child: Flash(
                      infinite: true,
                      duration: const Duration(seconds: 3),
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              Colors.white.withAlpha(0),
                              Colors.white.withAlpha(40),
                              Colors.white.withAlpha(0),
                            ],
                            stops: const [0.3, 0.5, 0.7],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                        ),
                      ),
                    ),
                  )
                : null,
          ),
          // Content
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Row(
              children: [
                // White Circle Icon
                Container(
                  width: 54, // Increased size from 40
                  height: 54,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                  ),
                  child: ClipOval(
                    child: iconPath != null
                        ? Image.asset(iconPath, fit: BoxFit.cover)
                        : Icon(
                            icon,
                            color: Colors.blueAccent,
                            size: 28,
                          ), // Increased icon size from 24
                  ),
                ),
                const SizedBox(width: 16), // Slightly more padding
                Expanded(
                  child: Text(
                    label,
                    style: header8.copyWith(
                      color: Colors.white,
                      fontSize: 16, // Increased font size from 12
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNavItem(
    int index,
    IconData activeIcon,
    IconData inactiveIcon,
    String label,
  ) {
    final isActive = controller.currentIndex.value == index;
    return GestureDetector(
      onTap: () => controller.changeIndex(index),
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
}
