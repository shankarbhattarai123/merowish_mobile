import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter/foundation.dart';

// New Folder Structure Pattern from LeadNest
import 'core/main/screens/main_screen.dart';
import 'core/notification/screens/notification_screen.dart';
import 'core/auth/screens/login_screen.dart';
import 'core/auth/screens/signup_screen.dart';
import 'core/auth/screens/forgot_password_screen.dart';
import 'core/auth/screens/reset_password_screen.dart';
import 'core/auth/screens/otp_verification_screen.dart';
import 'core/brands/screens/all_brands_screen.dart';
import 'core/profile/screens/premium_membership_screen.dart';
import 'utils/theme_colors.dart';
import 'core/auth/controller/auth_controller.dart';
import 'core/global/controller/theme_controller.dart';
import 'core/onboarding/screens/onboarding_screen.dart';
import 'core/onboarding/screens/splash_screen.dart';
import 'core/profile/controller/settings_controller.dart';
import 'package:flutter_network_library/flutter_network_library.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'utils/network_config.dart';
import 'utils/domains.dart';
import 'utils/phone_confirmation_guard.dart';

import 'core/notification/service/notification_service.dart';
import 'firebase_options.dart';
import 'package:google_sign_in/google_sign_in.dart' as g_sign_in;

@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  debugPrint("Handling a background message: ${message.messageId}");
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

  // Initialize Google Sign In for v7.0.0+
  // On iOS, we must ONLY configure serverClientId to use the Web Client ID.
  // We MUST NOT pass the Web Client ID as clientId on iOS, as that triggers native URL scheme crashes.
  // By omitting clientId, the SDK automatically reads the native iOS client ID from GoogleService-Info.plist
  // while generating the idToken signed with the Web Client ID audience that the backend expects.
  await g_sign_in.GoogleSignIn.instance.initialize(
    serverClientId:
        '999698625920-mgc56irjqhqg9qskcfhb4dr6651io0el.apps.googleusercontent.com',
  );

  await Get.putAsync(() => NotificationService().init());

  // Print FCM token for development/debugging
  try {
    final fcmToken = await Get.find<NotificationService>().getToken();
    debugPrint('╔══════════════════════════════════════╗');
    debugPrint('║  FCM TOKEN: $fcmToken');
    debugPrint('╚══════════════════════════════════════╝');
  } catch (e) {
    debugPrint('Could not retrieve FCM token: $e');
  }

  await GetStorage.init();
  await RESTExecutor.initialize(config, domains);

  // Global interceptor: any 409 phone_confirmation_required response from
  // any API will redirect to the OTP verification screen automatically.
  RESTExecutor.globalErrorInterceptor = handlePhoneConfirmation;

  Get.put(ThemeController());
  Get.put(AuthController());
  Get.put(SettingsController());
  runApp(const MerowishApp());
}

class MerowishApp extends StatelessWidget {
  const MerowishApp({super.key});

  @override
  Widget build(BuildContext context) {
    final themeController = Get.find<ThemeController>();

    return ScreenUtilInit(
      designSize: const Size(375, 812), // Standardization from LeadNest
      minTextAdapt: true,
      splitScreenMode: true,
      builder: (context, child) {
        return GetMaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'Merowish',
          theme: ThemeData(
            useMaterial3: true,
            brightness: Brightness.light,
            primaryColor: ThemeColor.primary,
            scaffoldBackgroundColor: const Color(
              0xFFF8FAFC,
            ), // Slate 50 for better skeleton contrast
            appBarTheme: const AppBarTheme(
              backgroundColor: ThemeColor.white,
              elevation: 0,
            ),
            textTheme: GoogleFonts.poppinsTextTheme(),
            colorScheme: ColorScheme.fromSeed(
              seedColor: ThemeColor.primary,
              primary: ThemeColor.primary,
              surface: ThemeColor.white,
            ),
          ),
          darkTheme: ThemeData(
            useMaterial3: true,
            brightness: Brightness.dark,
            primaryColor: ThemeColor.primary,
            scaffoldBackgroundColor: ThemeColor.slate900,
            appBarTheme: const AppBarTheme(
              backgroundColor: ThemeColor.slate800,
              elevation: 0,
            ),
            textTheme: GoogleFonts.poppinsTextTheme(ThemeData.dark().textTheme),
            colorScheme: ColorScheme.fromSeed(
              brightness: Brightness.dark,
              seedColor: ThemeColor.primary,
              primary: ThemeColor.primary,
              surface: ThemeColor.slate800,
            ),
          ),
          themeMode: themeController.theme,
          initialRoute: '/',
          getPages: [
            GetPage(name: '/', page: () => const SplashScreen()),
            GetPage(name: '/onboarding', page: () => const OnboardingScreen()),
            GetPage(name: '/login', page: () => const LoginScreen()),
            GetPage(name: '/signup', page: () => const SignupScreen()),
            GetPage(
              name: '/forgot-password',
              page: () => const ForgotPasswordScreen(),
            ),
            GetPage(
              name: '/reset-password',
              page: () => const ResetPasswordScreen(),
            ),
            GetPage(
              name: '/otp-verification',
              page: () => const OtpVerificationScreen(),
            ),
            GetPage(name: '/main', page: () => const MainScreen()),
            GetPage(name: '/all-brands', page: () => const AllBrandsScreen()),
            GetPage(
              name: '/premium',
              page: () => const PremiumMembershipScreen(),
            ),
            GetPage(
              name: '/notifications',
              page: () => const NotificationScreen(),
            ),
          ],
          builder: EasyLoading.init(),
        );
      },
    );
  }
}
