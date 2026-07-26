import 'package:flutter_network_library/flutter_network_library.dart';
import 'package:get/get.dart';
import 'package:merowish/models/notification_model.dart';

class NotificationController extends GetxController {
  final RxList<NotificationModel> notifications = <NotificationModel>[].obs;
  final RxBool isLoading = false.obs;

  @override
  void onInit() {
    super.onInit();
    fetchNotifications();
  }

  Future<void> fetchNotifications() async {
    try {
      isLoading.value = true;
      final response = await RESTExecutor(
        domain: 'notifications',
        label: 'index',
      ).execute();

      if (response.statusCode == 200) {
        final List data = response.data['data'] ?? [];
        notifications.value = data
            .map((json) => NotificationModel.fromJson(json))
            .toList();
      }
    } catch (e) {
      print('Error fetching notifications: $e');
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> markAllAsRead() async {
    try {
      final response = await RESTExecutor(
        domain: 'notifications',
        label: 'mark-all-read',
        method: 'POST',
      ).execute();

      if (response.statusCode == 200) {
        // Update all locally
        notifications.value = notifications.map((n) => n.copyWith(isRead: true)).toList();
      }
    } catch (e) {
      print('Error marking all as read: $e');
    }
  }

  Future<void> markAsRead(String id) async {
    // If already read, do nothing
    final index = notifications.indexWhere((n) => n.id == id);
    if (index == -1 || notifications[index].isRead) return;

    try {
      final response = await RESTExecutor(
        domain: 'notifications',
        label: 'mark-read',
        identifiers: [id],
        method: 'PATCH',
      ).execute();

      if (response.statusCode == 200) {
        // Update locally
        notifications[index] = notifications[index].copyWith(isRead: true);
      }
    } catch (e) {
      print('Error marking notification as read: $e');
    }
  }
}
