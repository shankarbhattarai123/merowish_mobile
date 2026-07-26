import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:merowish/core/wishlist/controller/wishlist_controller.dart';
import 'package:merowish/models/wishlist_model.dart';
import 'package:merowish/utils/styles.dart';
import 'package:merowish/utils/theme_colors.dart';
import 'package:merowish/core/common/widgets/web_view_screen.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

class WishlistScreen extends StatelessWidget {
  const WishlistScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.put(WishlistController());

    return Scaffold(
      backgroundColor: ThemeColor.background,
      appBar: AppBar(
        title: Text('My Wishlist', style: header3),
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: ThemeColor.black, size: 20),
          onPressed: () => Get.back(),
        ),
      ),
      body: Obx(() {
        if (controller.wishlistItems.isEmpty) {
          return _buildEmptyState();
        }
        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: controller.wishlistItems.length,
          itemBuilder: (context, index) {
            return _buildWishlistItem(controller.wishlistItems[index], controller);
          },
        );
      }),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(30),
            decoration: BoxDecoration(
              color: ThemeColor.primary.withOpacity(0.05),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.favorite_border,
              size: 80,
              color: ThemeColor.primary.withOpacity(0.2),
            ),
          ),
          const SizedBox(height: 24),
          Text('Your wishlist is empty', style: header3),
          const SizedBox(height: 12),
          Text(
            'Save items you love to find them later!',
            style: header6.copyWith(color: ThemeColor.textSecondary),
          ),
          const SizedBox(height: 32),
          ElevatedButton(
            onPressed: () => Get.back(),
            style: ElevatedButton.styleFrom(
              backgroundColor: ThemeColor.primary,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(30),
              ),
            ),
            child: const Text('Go Back'),
          ),
        ],
      ),
    );
  }

  Widget _buildWishlistItem(WishlistItem item, WishlistController controller) {
    return GestureDetector(
      onTap: () => Get.to(() => WebViewScreen(
            url: item.productUrl,
            title: item.title,
            isQuickOrder: true,
          )),
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: ThemeColor.slate100),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.02),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: CachedNetworkImage(
                imageUrl: item.imageUrl,
                width: 90,
                height: 90,
                fit: BoxFit.cover,
                placeholder: (context, url) => Container(color: ThemeColor.slate50),
                errorWidget: (context, url, error) => Container(
                  color: ThemeColor.primary.withOpacity(0.1),
                  child: Center(
                    child: Text(
                      item.title.isNotEmpty ? item.title[0].toUpperCase() : '?',
                      style: header1.copyWith(color: ThemeColor.primary, fontWeight: FontWeight.bold),
                    ),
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
                    children: [
                      Expanded(
                        child: Text(
                          item.title,
                          style: header6.copyWith(fontWeight: FontWeight.bold),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(FontAwesomeIcons.trashCan, size: 16, color: ThemeColor.slate400),
                        onPressed: () => _confirmDelete(item, controller),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Text(
                        item.price == 'TBD' ? 'Price: TBD' : '₹${item.price}',
                        style: header5.copyWith(
                          color: ThemeColor.primary,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      if (item.discount != null) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: Colors.green.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            item.discount!,
                            style: header8.copyWith(color: Colors.green, fontWeight: FontWeight.bold),
                          ),
                        ),
                      ],
                    ],
                  ),
                  if (item.originalPrice != null)
                    Text(
                      'MRP: ₹${item.originalPrice}',
                      style: header8.copyWith(
                        color: ThemeColor.slate400,
                        decoration: TextDecoration.lineThrough,
                      ),
                    ),
                  const SizedBox(height: 8),
                  Text(
                    'Added ${_formatDate(item.addedAt)}',
                    style: header8.copyWith(color: ThemeColor.slate400),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _confirmDelete(WishlistItem item, WishlistController controller) {
    Get.dialog(
      AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('Remove from Wishlist?', style: header3),
        content: Text('Are you sure you want to remove this item?', style: header6),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: Text('Cancel', style: header6.copyWith(color: ThemeColor.slate500)),
          ),
          TextButton(
            onPressed: () {
              controller.removeItem(item.id);
              Get.back();
            },
            child: Text('Remove', style: header6.copyWith(color: Colors.red, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final diff = now.difference(date);
    if (diff.inDays == 0) return 'Today';
    if (diff.inDays == 1) return 'Yesterday';
    if (diff.inDays < 7) return '${diff.inDays} days ago';
    return '${date.day}/${date.month}/${date.year}';
  }
}
