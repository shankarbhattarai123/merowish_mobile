import 'dart:async';
import 'package:http/http.dart' as http;
import 'package:archive/archive.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:animate_do/animate_do.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:carousel_slider_plus/carousel_slider_plus.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:merowish/widgets/store_logo.dart';
import 'package:merowish/utils/styles.dart';
import 'package:merowish/widgets/custom_app_bar.dart';
import 'package:merowish/core/home/screens/partner_stores_screen.dart';
import 'package:merowish/utils/theme_colors.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:get/get.dart';
// import 'package:merowish/utils/app_assets.dart'; // No longer needed for take(4)
import 'package:merowish/core/home/controller/home_controller.dart';
import 'package:merowish/models/product_models.dart';
import 'package:skeletonizer/skeletonizer.dart';
import 'package:merowish/core/common/widgets/web_view_screen.dart';
import 'package:merowish/core/home/screens/search_results_screen.dart';
import 'package:merowish/utils/order_utils.dart';
import 'package:lottie/lottie.dart';
import 'package:confetti/confetti.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final controller = Get.put(HomeController());
  final TextEditingController _searchController = TextEditingController();
  Timer? _debounce;
  late ConfettiController _confettiController;

  @override
  void dispose() {
    _searchController.dispose();
    _debounce?.cancel();
    _confettiController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _confettiController = ConfettiController(
      duration: const Duration(seconds: 4),
    );

    // Listen to festiveOffer state changes and play confetti when active
    ever(controller.festiveOffer, (FestiveOfferModel? offer) {
      if (offer != null && offer.enabled) {
        _confettiController.play();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final theme = Theme.of(context);
      final isDark = theme.brightness == Brightness.dark;

      return Stack(
        children: [
          Skeletonizer(
            enabled: controller.isLoading.value,
            effect: ShimmerEffect(
              baseColor: isDark ? Colors.grey[800]! : Colors.grey[300]!,
              highlightColor: isDark ? Colors.grey[700]! : Colors.grey[100]!,
            ),
            child: Column(
              children: [
                const CustomAppBar(),
                Expanded(
                  child: RefreshIndicator(
                    onRefresh: () async {
                      controller.fetchAllData();
                      // Allow the loading state to be visible briefly
                      await Future.delayed(const Duration(milliseconds: 500));
                    },
                    color: ThemeColor.primary,
                    child: SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 20),
                          FadeInDown(
                            delay: const Duration(milliseconds: 100),
                            duration: const Duration(milliseconds: 600),
                            child: _buildSearchBar(context, theme, isDark),
                          ),
                          const SizedBox(height: 25),
                          FadeInUp(
                            delay: const Duration(milliseconds: 200),
                            child: Obx(() => _buildPromotionalSection(context)),
                          ),
                          const SizedBox(height: 32),
                          FadeInUp(
                            delay: const Duration(milliseconds: 400),
                            child: Obx(
                              () => _buildPartnerStores(context, theme),
                            ),
                          ),
                          const SizedBox(height: 30),
                          FadeInUp(
                            delay: const Duration(milliseconds: 300),
                            child: Obx(
                              () => _buildTrendingToday(context, theme, isDark),
                            ),
                          ),
                          const SizedBox(height: 30),
                          FadeInUp(
                            delay: const Duration(milliseconds: 400),
                            child: _buildServiceGrid(context, theme),
                          ),
                          const SizedBox(height: 120),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Align(
            alignment: Alignment.topCenter,
            child: ConfettiWidget(
              confettiController: _confettiController,
              blastDirectionality: BlastDirectionality.explosive,
              shouldLoop: false,
              colors: const [
                Colors.green,
                Colors.blue,
                Colors.pink,
                Colors.orange,
                Colors.purple,
                Colors.yellow,
                Colors.red,
              ],
            ),
          ),
        ],
      );
    });
  }

  Widget _buildSearchBar(BuildContext context, ThemeData theme, bool isDark) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Row(
        children: [
          // TextField
          Expanded(
            child: Container(
              padding: const EdgeInsets.only(left: 12, right: 16),
              decoration: BoxDecoration(
                color: theme.colorScheme.surface,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: theme.dividerColor.withOpacity(0.5)),
                boxShadow: [
                  BoxShadow(
                    color: ThemeColor.black.withOpacity(isDark ? 0.2 : 0.05),
                    blurRadius: 15,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: TextField(
                controller: _searchController,
                style: header6.copyWith(color: theme.colorScheme.onSurface),
                textInputAction: TextInputAction.search,
                onChanged: (query) {
                  if (_debounce?.isActive ?? false) _debounce?.cancel();
                  _debounce = Timer(const Duration(seconds: 3), () {
                    if (query.trim().isNotEmpty) {
                      _navigateToSearch(query);
                    }
                  });
                },
                onSubmitted: (query) {
                  _debounce?.cancel();
                  if (query.trim().isNotEmpty) {
                    _navigateToSearch(query);
                  }
                },
                decoration: InputDecoration(
                  hintText: 'Search global products...',
                  hintStyle: header6.copyWith(
                    color: theme.colorScheme.onSurfaceVariant.withOpacity(0.5),
                  ),
                  prefixIcon: Padding(
                    padding: const EdgeInsets.only(right: 10),
                    child: Icon(
                      FontAwesomeIcons.magnifyingGlass,
                      size: 14,
                      color: theme.colorScheme.onSurfaceVariant.withOpacity(
                        0.5,
                      ),
                    ),
                  ),
                  prefixIconConstraints: const BoxConstraints(
                    minWidth: 25,
                    minHeight: 0,
                  ),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(vertical: 16),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          // Standalone Search Button
          ElevatedButton(
            onPressed: () {
              final query = _searchController.text.trim();
              if (query.isNotEmpty) {
                _navigateToSearch(query);
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: ThemeColor.primary,
              foregroundColor: Colors.white,
              elevation: 4,
              shadowColor: ThemeColor.primary.withOpacity(0.4),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: const Text(
              'Search',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }

  void _navigateToSearch(String query) {
    _debounce?.cancel();
    controller.storeSearchKeyword(query);
    Get.to(() => SearchResultsScreen(query: query))?.then((_) {
      _searchController.clear();
    });
  }

  Widget _buildPromotionalSection(BuildContext context) {
    final festive = controller.festiveOffer.value;
    if (festive != null && festive.enabled) {
      return _buildFestiveOffer(context, festive);
    }
    return _buildHeroBanner(context);
  }

  Widget _buildFestiveOffer(BuildContext context, FestiveOfferModel offer) {
    debugPrint(
      '[Festive] enabled=${offer.enabled} bg="${offer.backgroundLottieUrl}"',
    );

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 24),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: const LinearGradient(
          colors: [
            Color(0xFFFFF9E6), // Light cream yellow top
            Color(0xFFFFB830), // Warm amber orange bottom
          ],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.15),
            blurRadius: 15,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          // Background Lottie: fill the card with explicit size from LayoutBuilder
          if (offer.backgroundLottieUrl.isNotEmpty)
            Positioned.fill(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  return SizedBox(
                    width: constraints.maxWidth,
                    height: constraints.maxHeight,
                    child: Opacity(
                      opacity: 0.6,
                      child: _buildFestiveIcon(
                        offer.backgroundLottieUrl,
                        isBackground: true,
                        repeat: true,
                      ),
                    ),
                  );
                },
              ),
            ),

          // Foreground content
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Header Row (Left Lottie - Title - Right Lottie)
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    if (offer.leftLottieUrl.isNotEmpty)
                      SizedBox(
                        width: 55,
                        height: 55,
                        child: _buildFestiveIcon(offer.leftLottieUrl),
                      )
                    else
                      const SizedBox(width: 55),

                    Expanded(
                      child: Text(
                        offer.title.replaceAll('\r', ''),
                        textAlign: TextAlign.center,
                        style: GoogleFonts.yellowtail(
                          fontSize: 26,
                          fontWeight: FontWeight.normal,
                          color: const Color(0xFF78350F), // Dark brown/amber
                        ),
                      ),
                    ),

                    if (offer.rightLottieUrl.isNotEmpty)
                      SizedBox(
                        width: 55,
                        height: 55,
                        child: _buildFestiveIcon(offer.rightLottieUrl),
                      )
                    else
                      const SizedBox(width: 55),
                  ],
                ),
                const SizedBox(height: 16),

                // Cards Row
                if (offer.cards.isNotEmpty)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: offer.cards.map((card) {
                      return Expanded(
                        child: GestureDetector(
                          onTap: () {
                            if (card.link.isNotEmpty) {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => WebViewScreen(
                                    url: card.link,
                                    title: card.name,
                                    isQuickOrder: true,
                                  ),
                                ),
                              );
                            }
                          },
                          child: Container(
                            margin: const EdgeInsets.symmetric(horizontal: 4),
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.3),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: const Color(0xFF78350F).withOpacity(0.2),
                                width: 1.5,
                              ),
                            ),
                            child: Column(
                              children: [
                                AspectRatio(
                                  aspectRatio: 1,
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(12),
                                    child: CachedNetworkImage(
                                      imageUrl: card.image,
                                      fit: BoxFit.cover,
                                      placeholder: (context, url) => Container(
                                        color: Colors.black.withOpacity(0.05),
                                      ),
                                      errorWidget: (context, url, error) =>
                                          Container(
                                            color: Colors.black.withOpacity(
                                              0.05,
                                            ),
                                            child: const Icon(
                                              Icons.broken_image,
                                              color: Colors.black26,
                                              size: 16,
                                            ),
                                          ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 4,
                                    horizontal: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(
                                      0xFF8C3333,
                                    ), // Dark red/brown label banner
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    card.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white,
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                const SizedBox(height: 20),

                // Footer Explore Button
                if (offer.exploreLabel.isNotEmpty)
                  Align(
                    alignment: Alignment.center,
                    child: SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () {
                          String link = offer.exploreLink;
                          if (link.startsWith('/')) {
                            link = 'https://merowish.com.np$link';
                          }
                          if (link.isNotEmpty) {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => WebViewScreen(
                                  url: link,
                                  title: offer.exploreLabel,
                                  isQuickOrder: true,
                                ),
                              ),
                            );
                          }
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(
                            0xFFF97316,
                          ), // Warm orange button
                          foregroundColor: Colors.white, // White text
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          elevation: 0,
                        ),
                        child: Text(
                          offer.exploreLabel,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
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

  Widget _buildFestiveIcon(
    String url, {
    bool isBackground = false,
    bool repeat = false,
  }) {
    if (url.isEmpty) return const SizedBox.shrink();
    final cleanedUrl = url.replaceFirst('/embed/', '/');
    final lowercaseUrl = cleanedUrl.toLowerCase();
    final fit = isBackground ? BoxFit.cover : BoxFit.contain;

    if (lowercaseUrl.contains('lottie') ||
        lowercaseUrl.endsWith('.json') ||
        lowercaseUrl.endsWith('.lottie')) {
      return _DotLottieWidget(
        url: cleanedUrl,
        fit: fit,
        repeat: repeat,
      );
    } else if (cleanedUrl.isNotEmpty) {
      return CachedNetworkImage(
        imageUrl: cleanedUrl,
        fit: fit,
        placeholder: (context, url) => const SizedBox.shrink(),
        errorWidget: (context, url, error) => const SizedBox.shrink(),
      );
    }
    return const SizedBox.shrink();
  }

  Widget _buildHeroBanner(BuildContext context) {
    if (controller.banners.isEmpty && !controller.isLoading.value) {
      return const SizedBox.shrink();
    }

    final bannersToDisplay = controller.banners.isNotEmpty
        ? controller.banners
        : List.generate(
            2,
            (index) => BannerModel(
              id: '$index',
              title: 'LOADING...',
              subtitle: 'Loading dynamic\nbanners...',
              buttonText: 'Please wait',
              imageUrl: '',
            ),
          );

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: CarouselSlider(
        options: CarouselOptions(
          aspectRatio: 5 / 2, // FIX: match website's 5:2 banner ratio
          viewportFraction: 1.0,
          autoPlay: true,
          autoPlayInterval: const Duration(seconds: 5),
          enlargeCenterPage: false,
        ),
        items: bannersToDisplay.map((banner) {
          return GestureDetector(
            onTap: () {
              if (banner.link != null && banner.link!.isNotEmpty) {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => WebViewScreen(
                      url: banner.link!,
                      title: banner.title,
                      isQuickOrder: true,
                    ),
                  ),
                );
              }
            },
            child: Container(
              width: double.infinity,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(28),
                image: banner.imageUrl.isNotEmpty
                    ? DecorationImage(
                        image: CachedNetworkImageProvider(banner.imageUrl),
                        fit: BoxFit.cover,
                      )
                    : null,
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildPartnerStores(BuildContext context, ThemeData theme) {
    List<StoreModel> storesToDisplay = [];
    if (controller.partnerStores.isNotEmpty) {
      // 1. Get all stores that are in the Quick Order list
      final quickOrderStores = controller.partnerStores
          .where((s) => OrderUtils.isQuickOrder(s.name))
          .toList();

      // 2. Get other stores
      final otherStores = controller.partnerStores
          .where((s) => !OrderUtils.isQuickOrder(s.name))
          .toList();

      // 3. Combine and take 5 (Amazon, Flipkart, Myntra, Nykaa, Ajio)
      storesToDisplay = [...quickOrderStores, ...otherStores].take(5).toList();
    } else {
      storesToDisplay = List.generate(
        5,
        (index) => StoreModel(id: '$index', name: 'Loading...', logoUrl: ''),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Partner Stores',
                style: header3.copyWith(color: theme.colorScheme.onSurface),
              ),
              GestureDetector(
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const PartnerStoresScreen(),
                  ),
                ),
                child: Row(
                  children: [
                    Text(
                      'View All 100 Stores',
                      style: header7.copyWith(color: ThemeColor.indigo500),
                    ),
                    const SizedBox(width: 4),
                    const Icon(
                      Icons.arrow_forward_rounded,
                      size: 14,
                      color: ThemeColor.indigo500,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: storesToDisplay.asMap().entries.map((entry) {
              final store = entry.value;
              String name = store.name;

              return Expanded(
                child: GestureDetector(
                  onTap: () {
                    if (store.website != null && store.website!.isNotEmpty) {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => WebViewScreen(
                            url: store.website!,
                            title: store.name,
                            isQuickOrder:
                                OrderUtils.isQuickOrder(store.name) ||
                                OrderUtils.isQuickOrder(store.website ?? ''),
                          ),
                        ),
                      );
                    }
                  },
                  child: Column(
                    children: [
                      SizedBox(
                        height: 56,
                        width: 56,
                        child: ClipOval(
                          child: StoreLogo(
                            logoUrl: store.logoUrl,
                            fallbackLabel: name,
                            size: 56,
                            fallbackBgColor: Colors.white,
                            shapeCircle: true,
                            fallbackBorder: Border.all(
                              color: const Color(0xFFFFD700),
                              width: 2,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        name,
                        style: header8.copyWith(
                          color: theme.colorScheme.onSurface,
                          fontWeight: FontWeight.w600,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  Widget _buildServiceGrid(BuildContext context, ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        children: [
          Row(
            children: [
              _buildServiceItem(
                context,
                theme,
                FontAwesomeIcons.globe,
                'Import Access',
                'India to Nepal',
                ThemeColor.indigo500,
              ),
              const SizedBox(width: 16),
              _buildServiceItem(
                context,
                theme,
                FontAwesomeIcons.shieldHalved,
                'Secure Payment',
                'Esewa, Khalti & Fonepay',
                ThemeColor.pink500,
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              _buildServiceItem(
                context,
                theme,
                FontAwesomeIcons.bolt,
                'Fast Delivery',
                '7-10 Days International',
                ThemeColor.success,
              ),
              const SizedBox(width: 16),
              _buildServiceItem(
                context,
                theme,
                FontAwesomeIcons.headset,
                'Expert Support',
                'Dedicated Support',
                ThemeColor.amber500,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildServiceItem(
    BuildContext context,
    ThemeData theme,
    IconData icon,
    String title,
    String subtitle,
    Color color,
  ) {
    return Expanded(
      child: Container(
        height: 140,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: theme.dividerColor.withOpacity(0.5)),
          boxShadow: [
            BoxShadow(
              color: ThemeColor.black.withOpacity(0.02),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 16, color: color),
            ),
            const SizedBox(height: 12),
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: header6.copyWith(color: theme.colorScheme.onSurface),
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: header8.copyWith(color: ThemeColor.slate500),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTrendingToday(
    BuildContext context,
    ThemeData theme,
    bool isDark,
  ) {
    final trendingFiltered = controller.trendingProducts
        .where(
          (p) =>
              p.imageUrl.isNotEmpty &&
              p.imageUrl != 'null' &&
              !controller.failedImageProductIds.contains(p.id),
        )
        .toList();
    final productsToDisplay = trendingFiltered.isNotEmpty
        ? trendingFiltered
        : List.generate(
            4,
            (index) => ProductModel(
              id: '$index',
              name: 'Loading Product...',
              store: 'STORE',
              price: 0,
              oldPrice: 0,
              imageUrl: '',
            ),
          );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Row(
            children: [
              const Text('🔥 ', style: TextStyle(fontSize: 18)),
              Expanded(
                child: Text(
                  'Trending Products',
                  style: header3.copyWith(
                    color: isDark ? Colors.white : ThemeColor.slate800,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        GridView.builder(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            childAspectRatio: 0.65,
            mainAxisSpacing: 15,
            crossAxisSpacing: 10,
          ),
          itemCount: productsToDisplay.length,
          itemBuilder: (context, index) {
            final product = productsToDisplay[index];
            return _TrendingProductCard(product: product, isDark: isDark);
          },
        ),
      ],
    );
  }
}

class _TrendingProductCard extends StatelessWidget {
  final ProductModel product;
  final bool isDark;

  const _TrendingProductCard({required this.product, required this.isDark});

  @override
  Widget build(BuildContext context) {
    final format = NumberFormat.currency(symbol: '₹', decimalDigits: 2);
    return GestureDetector(
      onTap: () {
        if (product.website != null && product.website!.isNotEmpty) {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => WebViewScreen(
                url: product.website!,
                title: product.name,
                isQuickOrder: true,
              ),
            ),
          );
        }
      },
      child: Container(
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1E293B) : Colors.white,
          borderRadius: BorderRadius.circular(10),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(isDark ? 0.2 : 0.05),
              blurRadius: 20,
              offset: const Offset(0, 10),
            ),
          ],
          border: Border.all(
            color: isDark
                ? Colors.white.withOpacity(0.1)
                : const Color(0xFFF1F5F9),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Image Area
            Expanded(
              flex: 6,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(6),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(5),
                  child: product.imageUrl.isNotEmpty
                      ? CachedNetworkImage(
                          imageUrl: product.imageUrl,
                          fit: BoxFit.contain,
                          placeholder: (context, url) => Container(
                            color: isDark
                                ? Colors.white.withOpacity(0.05)
                                : const Color(0xFFF8FAFC),
                          ),
                          errorWidget: (context, url, error) {
                            WidgetsBinding.instance.addPostFrameCallback((_) {
                              Get.find<HomeController>().markProductImageFailed(
                                product.id,
                              );
                            });
                            return Container(
                              color: const Color(0xFFF8FAFC),
                              child: const Icon(
                                Icons.broken_image,
                                color: Colors.grey,
                              ),
                            );
                          },
                        )
                      : Container(color: const Color(0xFFF8FAFC)),
                ),
              ),
            ),

            // Content Area
            Expanded(
              flex: 7,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 4),
                    Text(
                      'TRENDING',
                      style: TextStyle(
                        fontSize: 10.sp,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.2,
                        color: const Color(0xFF6366F1),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      product.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: header6.copyWith(
                        color: isDark ? Colors.white : ThemeColor.slate800,
                        height: 1.2,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 12),

                    Text(
                      format.format(product.price),
                      style: header3.copyWith(
                        color: isDark ? Colors.white : ThemeColor.slate900,
                        fontSize: 17.sp,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      "*This price is excluding import duty & int'l shipping.",
                      style: TextStyle(
                        fontSize: 8.sp,
                        fontStyle: FontStyle.italic,
                        color: const Color(0xFF3B82F6),
                        height: 1.2,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A widget that downloads, unzips and renders .lottie (DotLottie) or .json
/// Lottie animation files using explicit http download + archive unzipping + AnimationController.
class _DotLottieWidget extends StatefulWidget {
  final String url;
  final BoxFit fit;
  final bool repeat;

  const _DotLottieWidget({
    required this.url,
    this.fit = BoxFit.contain,
    this.repeat = false,
  });

  @override
  State<_DotLottieWidget> createState() => _DotLottieWidgetState();
}

class _DotLottieWidgetState extends State<_DotLottieWidget>
    with SingleTickerProviderStateMixin {
  LottieComposition? _composition;
  AnimationController? _controller;
  bool _hasError = false;

  @override
  void initState() {
    super.initState();
    _loadComposition();
  }

  Future<void> _loadComposition() async {
    try {
      final response = await http.get(Uri.parse(widget.url));
      if (response.statusCode != 200) {
        if (mounted) setState(() => _hasError = true);
        return;
      }

      final bytes = response.bodyBytes;
      LottieComposition? composition;

      if (bytes.length > 4 && bytes[0] == 0x50 && bytes[1] == 0x4B) {
        composition = await LottieComposition.decodeZip(
          bytes,
          filePicker: (files) => files.firstWhere(
            (f) => f.name.endsWith('.json') && !f.name.contains('manifest'),
            orElse: () => files.firstWhere((f) => f.name.endsWith('.json')),
          ),
        );
      } else {
        composition = await LottieComposition.fromBytes(bytes);
      }

      if (composition != null && mounted) {
        final ctrl = AnimationController(
          vsync: this,
          duration: composition.duration,
        );
        ctrl.repeat();
        setState(() {
          _composition = composition;
          _controller = ctrl;
        });
      } else if (mounted) {
        setState(() => _hasError = true);
      }
    } catch (e) {
      if (mounted) setState(() => _hasError = true);
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_hasError || _composition == null || _controller == null) {
      return const SizedBox.shrink();
    }
    return SizedBox.expand(
      child: Lottie(
        composition: _composition!,
        controller: _controller!,
        fit: widget.fit,
        alignment: Alignment.center,
      ),
    );
  }
}
