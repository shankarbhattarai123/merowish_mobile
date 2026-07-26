import 'package:merowish/utils/styles.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:animate_do/animate_do.dart';
import 'package:merowish/utils/theme_colors.dart';
import 'package:merowish/core/notification/controller/notification_controller.dart';
import 'package:merowish/models/notification_model.dart';
import 'package:intl/intl.dart';
import 'package:skeletonizer/skeletonizer.dart';
import 'package:merowish/core/global/controller/theme_controller.dart';
import 'package:merowish/core/main/controller/main_controller.dart';
import 'package:cached_network_image/cached_network_image.dart';

class NotificationScreen extends StatefulWidget {
  const NotificationScreen({super.key});

  @override
  State<NotificationScreen> createState() => _NotificationScreenState();
}

class _NotificationScreenState extends State<NotificationScreen> {
  final controller = Get.put(NotificationController());

  @override
  Widget build(BuildContext context) {
    final themeController = Get.find<ThemeController>();

    return Obx(() {
      themeController.isDarkMode;
      final theme = Theme.of(context);
      final notifications = controller.notifications;
      final isLoading = controller.isLoading.value;

      return Scaffold(
        backgroundColor: theme.scaffoldBackgroundColor,
        appBar: AppBar(
          title: Text(
            'Notifications',
            style: header2.copyWith(color: theme.colorScheme.onSurface),
          ),
          backgroundColor: theme.colorScheme.surface,
          surfaceTintColor: theme.colorScheme.surface,
          elevation: 1,
          scrolledUnderElevation: 0,
          shadowColor: ThemeColor.black.withOpacity(0.05),
          centerTitle: true,
          leading: IconButton(
            icon: Icon(
              Icons.arrow_back_ios_new_rounded,
              color: theme.colorScheme.onSurface,
              size: 20,
            ),
            onPressed: () => Navigator.pop(context),
          ),
          actions: [
            if (notifications.isNotEmpty)
              TextButton(
                onPressed: () => controller.markAllAsRead(),
                child: Text(
                  'Mark Read',
                  style: header7.copyWith(color: ThemeColor.indigo500),
                ),
              ),
            const SizedBox(width: 8),
          ],
        ),
        body: Skeletonizer(
          enabled: isLoading && notifications.isEmpty,
          child: notifications.isEmpty && !isLoading
              ? _buildEmptyState(context)
              : RefreshIndicator(
                  onRefresh: () => controller.fetchNotifications(),
                  child: ListView.builder(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    itemCount: notifications.isEmpty && isLoading
                        ? 6
                        : notifications.length,
                    itemBuilder: (context, index) {
                      if (notifications.isEmpty && isLoading) {
                        return _buildNotificationTile(
                          context,
                          NotificationModel(
                            id: '',
                            title: 'Loading Notification Title',
                            message: 'Loading notification message details...',
                            type: 'system',
                            isRead: true,
                            createdAt: DateTime.now(),
                          ),
                        );
                      }
                      final notif = notifications[index];
                      return FadeInUp(
                        key: ValueKey(notif.id),
                        delay: Duration(milliseconds: index * 50),
                        child: GestureDetector(
                          onTap: () {
                            controller.markAsRead(notif.id);

                            // Navigation logic
                            if (notif.orderId != null &&
                                notif.orderId!.isNotEmpty) {
                              // If it's an order notification, navigate to Shipment tab (Index 2)
                              if (Get.isRegistered<MainController>()) {
                                Get.find<MainController>().changeIndex(2);
                                // If we are already on a screen above Main, pop until we hit Main
                                Get.back();
                              } else {
                                Get.offAllNamed(
                                  '/main',
                                  arguments: {'index': 2},
                                );
                              }
                            } else if (notif.link != null &&
                                notif.link!.isNotEmpty) {
                              // Handle external link or specific routes if needed
                              if (notif.link!.startsWith('http')) {
                                // You could use url_launcher here if imported
                                debugPrint("Opening link: ${notif.link}");
                              }
                            }
                          },
                          child: _buildNotificationTile(context, notif),
                        ),
                      );
                    },
                  ),
                ),
        ),
      );
    });
  }

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.notifications_none_rounded,
            size: 80,
            color: ThemeColor.slate300,
          ),
          const SizedBox(height: 16),
          Text(
            'No notifications yet',
            style: header4.copyWith(color: ThemeColor.slate400),
          ),
          const SizedBox(height: 8),
          Text(
            'Stay tuned for updates!',
            style: header7.copyWith(color: ThemeColor.slate400),
          ),
        ],
      ),
    );
  }

  Widget _buildNotificationTile(BuildContext context, NotificationModel notif) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    IconData iconData;
    Color iconColor;

    switch (notif.type) {
      case 'order':
      case 'order_updated':
        iconData = Icons.local_shipping_rounded;
        iconColor = ThemeColor.indigo500;
        break;
      case 'promo':
        iconData = Icons.local_offer_rounded;
        iconColor = ThemeColor.pink500;
        break;
      case 'payment':
        iconData = Icons.check_circle_rounded;
        iconColor = ThemeColor.success;
        break;
      case 'alert':
        iconData = Icons.warning_rounded;
        iconColor = ThemeColor.amber500;
        break;
      default:
        iconData = Icons.notifications_rounded;
        iconColor = ThemeColor.slate500;
    }

    // Format relative time
    final String timeStr = _formatTime(notif.createdAt);

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: !notif.isRead
            ? (isDark ? const Color(0xFF1E297B) : const Color(0xFFEDF2FF))
            : theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: !notif.isRead
              ? ThemeColor.indigo500.withOpacity(0.3)
              : (isDark
                    ? ThemeColor.white.withOpacity(0.1)
                    : ThemeColor.slate100),
          width: !notif.isRead ? 1.5 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: !notif.isRead
                ? ThemeColor.indigo500.withOpacity(0.05)
                : ThemeColor.black.withOpacity(0.02),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: iconColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(iconData, size: 20, color: iconColor),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        notif.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: header5.copyWith(
                          color: theme.colorScheme.onSurface,
                          fontWeight: !notif.isRead
                              ? FontWeight.bold
                              : FontWeight.normal,
                        ),
                      ),
                    ),
                    if (!notif.isRead)
                      Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                          color: ThemeColor.indigo500,
                          shape: BoxShape.circle,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  notif.message,
                  style: header6.copyWith(
                    color: isDark ? ThemeColor.slate400 : ThemeColor.slate500,
                    height: 1.4,
                  ),
                ),
                if (notif.imageUrl != null && notif.imageUrl!.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: CachedNetworkImage(
                      imageUrl: notif.imageUrl!,
                      placeholder: (context, url) => Container(
                        height: 150,
                        decoration: BoxDecoration(
                          color: isDark ? Colors.white10 : Colors.black.withOpacity(0.03),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Center(
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(ThemeColor.primary),
                          ),
                        ),
                      ),
                      errorWidget: (context, url, error) => const SizedBox.shrink(),
                      fit: BoxFit.cover,
                      width: double.infinity,
                    ),
                  ),
                ],
                const SizedBox(height: 8),
                Text(
                  timeStr,
                  style: header8.copyWith(color: ThemeColor.slate400),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _formatTime(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);

    if (difference.inMinutes < 1) {
      return 'Just now';
    } else if (difference.inMinutes < 60) {
      return '${difference.inMinutes} mins ago';
    } else if (difference.inHours < 24) {
      return '${difference.inHours} hours ago';
    } else if (difference.inDays < 7) {
      return '${difference.inDays} days ago';
    } else {
      return DateFormat('MMM dd, yyyy').format(dateTime);
    }
  }
}
