import 'package:merowish/utils/app_assets.dart';
import 'package:merowish/utils/styles.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:merowish/core/cart/screens/cart_screen.dart';
import 'package:merowish/core/notification/screens/notification_screen.dart';
import 'package:merowish/utils/theme_colors.dart';
import 'package:merowish/core/auth/controller/auth_controller.dart';
import 'package:merowish/core/cart/controller/cart_controller.dart';

class CustomAppBar extends StatelessWidget {
  final String userName;
  final bool hasNotificationBadge;

  const CustomAppBar({
    super.key,
    this.userName = 'User',
    this.hasNotificationBadge = true,
  });

  @override
  Widget build(BuildContext context) {
    final authController = Get.find<AuthController>();
    final cartController = Get.isRegistered<CartController>()
        ? Get.find<CartController>()
        : Get.put(CartController());

    return Container(
      width: double.infinity,
      height: 120,
      padding: const EdgeInsets.only(top: 44, left: 24, right: 24),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [ThemeColor.indigo600, ThemeColor.indigo500],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(32),
          bottomRight: Radius.circular(32),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Image.asset(AppAssets.whiteLogo, height: 38, fit: BoxFit.contain),
              Row(
                children: [
                  Obx(() {
                    final count = cartController.cartItems.length;
                    return GestureDetector(
                      onTap: () {
                        if (authController.isLoggedIn.value) {
                          Get.to(
                            () => const CartScreen(
                              advanceAmount: 0.0,
                              currency: 'NPR',
                            ),
                          );
                        } else {
                          Get.toNamed('/login');
                        }
                      },
                      child: _buildHeaderCircleBtn(
                        Icons.shopping_cart_outlined,
                        badgeText: count > 0 ? count.toString() : null,
                      ),
                    );
                  }),
                  const SizedBox(width: 12),
                  GestureDetector(
                    onTap: () {
                      if (authController.isLoggedIn.value) {
                        Get.to(() => const NotificationScreen());
                      } else {
                        Get.toNamed('/login');
                      }
                    },
                    child: _buildHeaderCircleBtn(
                      Icons.notifications_none_rounded,
                      hasBadge: hasNotificationBadge,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 8),
          Obx(() {
            final name = authController.user.value?.name ?? userName;
            return Text(
              'Hello, $name 👋',
              style: header5.copyWith(
                color: ThemeColor.white.withOpacity(0.9),
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildHeaderCircleBtn(
    IconData icon, {
    bool hasBadge = false,
    String? badgeText,
  }) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: ThemeColor.white.withOpacity(0.2),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: ThemeColor.white, size: 18),
        ),
        if (hasBadge || badgeText != null)
          Positioned(
            right: -2,
            top: -2,
            child: Container(
              padding: badgeText != null
                  ? const EdgeInsets.symmetric(horizontal: 4, vertical: 2)
                  : const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: ThemeColor.error,
                shape: badgeText != null ? BoxShape.rectangle : BoxShape.circle,
                borderRadius:
                    badgeText != null ? BorderRadius.circular(10) : null,
                border: Border.all(color: ThemeColor.indigo500, width: 1.5),
              ),
              constraints: const BoxConstraints(
                minWidth: 10,
                minHeight: 10,
              ),
              child: badgeText != null
                  ? Text(
                      badgeText,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 8,
                        fontWeight: FontWeight.bold,
                      ),
                      textAlign: TextAlign.center,
                    )
                  : null,
            ),
          ),
      ],
    );
  }
}
