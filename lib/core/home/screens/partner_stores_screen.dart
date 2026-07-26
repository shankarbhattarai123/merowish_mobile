import 'package:merowish/utils/app_assets.dart';
import 'package:merowish/utils/styles.dart';
import 'package:flutter/material.dart';
import 'package:merowish/widgets/store_logo.dart';
import 'package:get/get.dart';
import 'package:animate_do/animate_do.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:merowish/utils/theme_colors.dart';
import 'package:merowish/core/global/controller/theme_controller.dart';
import 'package:skeletonizer/skeletonizer.dart';
import 'package:merowish/core/home/controller/home_controller.dart';
import 'package:merowish/models/product_models.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:merowish/core/common/widgets/web_view_screen.dart';
import 'package:merowish/core/shipment/screens/buy_for_me_screen.dart';
import 'package:merowish/utils/order_utils.dart';

class PartnerStoresScreen extends StatefulWidget {
  final String? filter;
  const PartnerStoresScreen({super.key, this.filter});

  @override
  State<PartnerStoresScreen> createState() => _PartnerStoresScreenState();
}

class _PartnerStoresScreenState extends State<PartnerStoresScreen>
    with SingleTickerProviderStateMixin {
  final TextEditingController _searchController = TextEditingController();
  final HomeController _homeController = Get.find<HomeController>();
  late AnimationController _animController;
  late Animation<double> _fadeAnim;

  bool _isSearching = false;
  String _query = '';
  String _selectedCategory = 'All';

  final List<String> _categories = [
    'All',
    'Marketplace',
    'Fashion',
    'Electronics',
    'Beauty',
    'Sports',
  ];

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 250),
    );
    _fadeAnim = CurvedAnimation(
      parent: _animController,
      curve: Curves.easeInOut,
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    _animController.dispose();
    super.dispose();
  }

  String _getCategory(String name) {
    final lowerName = name.toLowerCase();
    if (OrderUtils.isQuickOrder(lowerName)) {
      return 'Marketplace';
    } else if (lowerName.contains('apple') ||
        lowerName.contains('boat') ||
        lowerName.contains('realme') ||
        lowerName.contains('croma') ||
        lowerName.contains('titan')) {
      return 'Electronics';
    } else if (lowerName.contains('nykaa') ||
        lowerName.contains('lakme') ||
        lowerName.contains('mamaearth') ||
        lowerName.contains('wow')) {
      return 'Beauty';
    } else if (lowerName.contains('adidas') ||
        lowerName.contains('nike') ||
        lowerName.contains('puma')) {
      return 'Sports';
    }
    return 'Fashion';
  }

  List<StoreModel> get _filtered {
    List<StoreModel> allStores = _homeController.partnerStores;
    List<StoreModel> list = allStores;

    if (widget.filter == 'home') {
      // Show only Quick Order stores
      list = list.where((s) => OrderUtils.isQuickOrder(s.name)).toList();
    } else if (widget.filter == 'other') {
      // Show only non-Quick Order stores
      list = list.where((s) => !OrderUtils.isQuickOrder(s.name)).toList();
    }

    if (_selectedCategory != 'All') {
      list = list
          .where((s) => _getCategory(s.name) == _selectedCategory)
          .toList();
    }

    if (_query.trim().isNotEmpty) {
      final q = _query.trim().toLowerCase();
      list = list
          .where((s) =>
              s.name.toLowerCase().contains(q) ||
              (s.website != null && s.website!.toLowerCase().contains(q)))
          .toList();
    }

    return list;
  }

  bool _checkIsQuickOrder(StoreModel store) {
    return OrderUtils.isQuickOrder(store.name) ||
        OrderUtils.isQuickOrder(store.website ?? '');
  }

  void _openSearch() {
    setState(() => _isSearching = true);
    _animController.forward();
  }

  void _closeSearch() {
    _animController.reverse().then((_) {
      setState(() {
        _isSearching = false;
        _query = '';
        _searchController.clear();
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final themeController = Get.find<ThemeController>();

    return Obx(() {
      themeController.isDarkMode;
      final theme = Theme.of(context);
      final isDark = theme.brightness == Brightness.dark;
      final filtered = _filtered;
      final isLoading = _homeController.isLoading.value;

      return Scaffold(
        backgroundColor: theme.scaffoldBackgroundColor,
        appBar: AppBar(
          backgroundColor: Colors.white,
          surfaceTintColor: ThemeColor.transparent,
          scrolledUnderElevation: 0,
          elevation: 0,
          leading: _isSearching
              ? IconButton(
                  icon: Icon(
                    Icons.arrow_back_ios_new_rounded,
                    color: theme.colorScheme.onSurface,
                    size: 20,
                  ),
                  onPressed: _closeSearch,
                )
              : IconButton(
                  icon: Icon(
                    Icons.arrow_back_ios_new_rounded,
                    color: theme.colorScheme.onSurface,
                    size: 20,
                  ),
                  onPressed: () => Navigator.pop(context),
                ),
          title: AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            transitionBuilder: (child, animation) => FadeTransition(
              opacity: animation,
              child: SlideTransition(
                position: Tween<Offset>(
                  begin: const Offset(0.1, 0),
                  end: Offset.zero,
                ).animate(animation),
                child: child,
              ),
            ),
            child: _isSearching
                ? FadeTransition(
                    key: const ValueKey('search'),
                    opacity: _fadeAnim,
                    child: TextField(
                      controller: _searchController,
                      autofocus: true,
                      style: header5.copyWith(
                        color: theme.colorScheme.onSurface,
                      ),
                      onChanged: (val) => setState(() => _query = val),
                      decoration: InputDecoration(
                        hintText: 'Search stores...',
                        hintStyle: hintStyle.copyWith(
                          color: isDark
                              ? ThemeColor.slate500
                              : ThemeColor.slate400,
                        ),
                        border: InputBorder.none,
                        contentPadding: EdgeInsets.zero,
                        isDense: true,
                        suffixIcon: _query.isNotEmpty
                            ? GestureDetector(
                                onTap: () {
                                  _searchController.clear();
                                  setState(() => _query = '');
                                },
                                child: Icon(
                                  Icons.close_rounded,
                                  color: theme.colorScheme.onSurface
                                      .withOpacity(0.5),
                                  size: 18,
                                ),
                              )
                            : null,
                      ),
                    ),
                  )
                : Text(
                    key: const ValueKey('title'),
                    'Partner Stores',
                    style: header2.copyWith(color: theme.colorScheme.onSurface),
                  ),
          ),
          centerTitle: !_isSearching,
          actions: [
            if (!_isSearching)
              IconButton(
                icon: Icon(
                  Icons.search_rounded,
                  color: theme.colorScheme.onSurface,
                  size: 22,
                ),
                onPressed: _openSearch,
              ),
            const SizedBox(width: 4),
          ],
        ),
        body: Column(
          children: [
            if (!_isSearching)
              FadeInDown(
                duration: const Duration(milliseconds: 400),
                child: Container(
                  height: 60,
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: _categories.length,
                    itemBuilder: (context, index) {
                      final category = _categories[index];
                      final isSelected = _selectedCategory == category;
                      return Padding(
                        padding: const EdgeInsets.only(right: 12),
                        child: GestureDetector(
                          onTap: () {
                            setState(() {
                              _selectedCategory = category;
                            });
                          },
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? (isDark
                                        ? theme.colorScheme.primary
                                        : ThemeColor.slate800)
                                  : (isDark
                                        ? ThemeColor.slate800
                                        : ThemeColor.slate100),
                              borderRadius: BorderRadius.circular(30),
                              border: Border.all(
                                color: isSelected
                                    ? ThemeColor.transparent
                                    : (isDark
                                          ? ThemeColor.slate700
                                          : ThemeColor.slate200),
                              ),
                            ),
                            child: Center(
                              child: Text(
                                category,
                                style: header7.copyWith(
                                  color: isSelected
                                      ? Colors.white
                                      : (isDark
                                            ? ThemeColor.slate300
                                            : ThemeColor.slate600),
                                  fontWeight: isSelected
                                      ? FontWeight.bold
                                      : FontWeight.normal,
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            Expanded(
              child: Skeletonizer(
                enabled: isLoading,
                child: filtered.isEmpty && !isLoading
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              FontAwesomeIcons.magnifyingGlass,
                              size: 36,
                              color: isDark
                                  ? ThemeColor.slate700
                                  : ThemeColor.slate300,
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'No stores found',
                              style: header5.copyWith(
                                color: ThemeColor.slate500,
                              ),
                            ),
                          ],
                        ),
                      )
                    : GridView.builder(
                        padding: const EdgeInsets.all(16),
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 3,
                              childAspectRatio: 0.9,
                              crossAxisSpacing: 16,
                              mainAxisSpacing: 16,
                            ),
                        itemCount: isLoading ? 9 : filtered.length + (widget.filter == 'other' ? 1 : 0),
                        itemBuilder: (context, index) {
                          if (isLoading) {
                            return _buildStoreCard(
                              context,
                              StoreModel(id: '', name: 'Loading', logoUrl: ''),
                            );
                          }
                          // Inject Custom Order at the beginning only if accessed from BUY FOR ME
                          if (widget.filter == 'other') {
                            if (index == 0) {
                              return _buildCustomOrderCard(context);
                            }
                            return _buildStoreCard(context, filtered[index - 1]);
                          }
                          return _buildStoreCard(context, filtered[index]);
                        },
                      ),
              ),
            ),
          ],
        ),
      );
    });
  }

  Widget _buildCustomOrderCard(BuildContext context) {
    return GestureDetector(
      onTap: () {
        Get.to(() => const BuyForMeScreen());
      },
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            height: 70,
            width: 70,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: const Color(0xFFFFD700), width: 2),
            ),
            child: ClipOval(
              child: Image.asset(AppAssets.buyForMeGif, fit: BoxFit.cover),
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Custom Order',
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: Color(0xFF1E293B),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStoreCard(BuildContext context, StoreModel store) {
    final theme = Theme.of(context);

    return GestureDetector(
      onTap: () async {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => WebViewScreen(
              url: store.website!,
              title: store.name,
              isQuickOrder: _checkIsQuickOrder(store),
            ),
          ),
        );
      },
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            height: 70,
            width: 70,
            child: ClipOval(
              child: StoreLogo(
                logoUrl: store.logoUrl,
                fallbackLabel: store.name,
                size: 70,
                fallbackBgColor: Colors.white,
                shapeCircle: true,
                fallbackBorder: Border.all(
                  color: const Color(0xFFFFD700),
                  width: 2,
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            store.name,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: header8.copyWith(
              color: theme.colorScheme.onSurface,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
