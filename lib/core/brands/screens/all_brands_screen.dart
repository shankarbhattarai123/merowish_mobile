import 'package:merowish/utils/styles.dart';
import 'package:flutter/material.dart';
import 'package:merowish/widgets/store_logo.dart';
import 'package:get/get.dart';
import 'package:animate_do/animate_do.dart';
import 'package:merowish/utils/theme_colors.dart';
import 'package:merowish/core/global/controller/theme_controller.dart';
import 'package:merowish/core/home/controller/home_controller.dart';
import 'package:merowish/models/product_models.dart';
import 'package:skeletonizer/skeletonizer.dart';
import 'package:url_launcher/url_launcher.dart';

class AllBrandsScreen extends StatelessWidget {
  const AllBrandsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final themeController = Get.find<ThemeController>();
    final homeController = Get.find<HomeController>();

    return Obx(() {
      themeController.isDarkMode;
      final theme = Theme.of(context);
      final brands = homeController.partnerStores;
      final isLoading = homeController.isLoading.value;

      return Scaffold(
        backgroundColor: theme.scaffoldBackgroundColor,
        appBar: AppBar(
          title: Text(
            'All Partner Stores',
            style: header2.copyWith(color: theme.colorScheme.onSurface),
          ),
          backgroundColor: Colors.white,
          elevation: 0,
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
        body: Skeletonizer(
          enabled: isLoading,
          child: brands.isEmpty && !isLoading
              ? Center(
                  child: Text(
                    'No stores available',
                    style: header5.copyWith(color: ThemeColor.slate500),
                  ),
                )
              : GridView.builder(
                  padding: const EdgeInsets.all(24),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    mainAxisSpacing: 20,
                    crossAxisSpacing: 20,
                    childAspectRatio: 0.8,
                  ),
                  itemCount: isLoading ? 12 : brands.length,
                  itemBuilder: (context, index) {
                    if (isLoading) {
                      return _buildBrandItem(
                        context,
                        StoreModel(id: '', name: 'Loading', logoUrl: ''),
                      );
                    }
                    final brand = brands[index];
                    return FadeInUp(
                      delay: Duration(milliseconds: index % 12 * 50),
                      child: _buildBrandItem(context, brand),
                    );
                  },
                ),
        ),
      );
    });
  }

  Widget _buildBrandItem(BuildContext context, StoreModel brand) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return GestureDetector(
      onTap: () async {
        if (brand.website != null && brand.website!.isNotEmpty) {
          try {
            final uri = Uri.parse(brand.website!);
            await launchUrl(uri, mode: LaunchMode.externalApplication);
          } catch (e) {
            debugPrint('Error launching url: $e');
          }
        }
      },
      child: Column(
        children: [
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: isDark ? theme.colorScheme.surface : ThemeColor.white,
                shape: BoxShape.circle,
                border: Border.all(
                  color: isDark
                      ? ThemeColor.white.withOpacity(0.1)
                      : ThemeColor.gold.withOpacity(0.3),
                  width: 1.5,
                ),
                boxShadow: [
                  BoxShadow(
                    color: ThemeColor.black.withOpacity(0.03),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: StoreLogo(
                    logoUrl: brand.logoUrl,
                    fallbackLabel: brand.name,
                    size: 86,
                    fallbackBgColor: Colors.transparent,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            brand.name,
            style: header7.copyWith(color: theme.colorScheme.onSurface),
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
