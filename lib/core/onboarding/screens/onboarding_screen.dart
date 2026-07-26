import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:merowish/utils/app_assets.dart';
import 'package:merowish/utils/theme_colors.dart';
import 'package:get_storage/get_storage.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;
  double _scrollPosition = 0;

  final List<Map<String, String>> _pages = [
    {'image': AppAssets.intro1},
    {'image': AppAssets.intro2},
    {'image': AppAssets.intro3},
  ];

  void _completeOnboarding() {
    GetStorage().write('onboarding_completed', true);
    Get.offAllNamed('/main');
  }

  @override
  void initState() {
    super.initState();
    _pageController.addListener(_onScroll);
  }

  void _onScroll() {
    if (_pageController.hasClients) {
      if (mounted) {
        setState(() {
          _scrollPosition = _pageController.page ?? 0;
        });
      }
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Precache images
    for (final page in _pages) {
      precacheImage(AssetImage(page['image']!), context);
    }
  }

  @override
  void dispose() {
    _pageController.removeListener(_onScroll);
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // Background Cross-fade
          ...List.generate(_pages.length, (index) {
            double opacity = 0;
            if (index == _scrollPosition.floor()) {
              opacity = 1 - (_scrollPosition - index);
            } else if (index == _scrollPosition.ceil()) {
              opacity = _scrollPosition - _scrollPosition.floor();
            }

            return Opacity(
              opacity: opacity.clamp(0.0, 1.0),
              child: Container(
                color: Colors.black,
                width: double.infinity,
                height: double.infinity,
                child: Transform.scale(
                  scale: 1.10,
                  alignment: Alignment.topCenter,
                  child: Image.asset(
                    _pages[index]['image']!,
                    fit: BoxFit.cover,
                    gaplessPlayback: true,
                  ),
                ),
              ),
            );
          }),

          // Gradient Overlay
          const IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.black26, Colors.transparent, Colors.black54],
                  stops: [0.0, 0.4, 1.0],
                ),
              ),
              child: SizedBox.expand(),
            ),
          ),

          // PageView for gestures
          PageView.builder(
            controller: _pageController,
            itemCount: _pages.length,
            onPageChanged: (index) => setState(() => _currentPage = index),
            itemBuilder: (context, index) => const SizedBox.expand(),
          ),

          // Skip Button
          if (_currentPage != _pages.length - 1)
            Positioned(
              top: MediaQuery.of(context).padding.top + 10,
              right: 15,
              child: TextButton(
                onPressed: _completeOnboarding,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withAlpha(50),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.white30),
                  ),
                  child: const Text(
                    'Skip',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      fontFamily: 'Poppins',
                    ),
                  ),
                ),
              ),
            ),

          // Bottom Content
          Positioned(
            bottom: 40,
            left: 24,
            right: 24,
            child: Column(
              children: [
                // Primary Button
                ElevatedButton(
                  onPressed: () {
                    if (_currentPage == _pages.length - 1) {
                      _completeOnboarding();
                    } else {
                      _pageController.nextPage(
                        duration: const Duration(milliseconds: 400),
                        curve: Curves.easeInOutCubic,
                      );
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: ThemeColor.pink,
                    foregroundColor: ThemeColor.white,
                    minimumSize: const Size(double.infinity, 60),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                    elevation: 5,
                    shadowColor: ThemeColor.pink.withAlpha(100),
                  ),
                  child: Text(
                    _currentPage == _pages.length - 1 ? 'Get Started' : 'Next',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      fontFamily: 'Poppins',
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
}
