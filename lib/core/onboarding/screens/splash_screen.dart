import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:merowish/utils/app_assets.dart';
import 'package:merowish/utils/theme_colors.dart';
import 'package:merowish/core/auth/controller/auth_controller.dart';
import 'package:animate_do/animate_do.dart';
import 'package:get_storage/get_storage.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _startTransition();
    });
  }

  Future<void> _startTransition() async {
    // 1. Minimum delay for splash brand presence
    final delay = Future.delayed(const Duration(seconds: 2));

    // 2. Precache critical onboarding assets while splash is showing
    // This removes the "black screen gap" when navigating to onboarding
    final precache = Future.wait([
      precacheImage(const AssetImage(AppAssets.intro1), context),
      precacheImage(const AssetImage(AppAssets.textLogo), context),
      precacheImage(const AssetImage(AppAssets.whiteLogo), context),
    ]);

    await Future.wait([delay, precache]);

    // 3. Navigate based on onboarding and auth status
    final authController = Get.find<AuthController>();
    final onboardingCompleted =
        GetStorage().read<bool>('onboarding_completed') ?? false;

    if (authController.isLoggedIn.value) {
      Get.offAllNamed('/main');
    } else if (onboardingCompleted) {
      Get.offAllNamed('/main'); // Go to main even if not logged in (as guest)
    } else {
      Get.offAllNamed('/onboarding');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ThemeColor.primary,
      body: Center(
        child: FadeInUp(
          duration: const Duration(milliseconds: 800),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Image.asset(AppAssets.whiteLogo, width: 200, fit: BoxFit.contain),
              const SizedBox(height: 24),
              const SizedBox(
                width: 40,
                height: 40,
                child: CircularProgressIndicator(
                  color: Colors.white,
                  strokeWidth: 3,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
