import 'package:merowish/core/auth/controller/auth_controller.dart';
import 'dart:convert';
import 'dart:io';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

class NotificationService extends GetxService {
  final FirebaseMessaging _messaging = FirebaseMessaging.instance;
  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  Future<NotificationService> init() async {
    await _setupNotifications();
    return this;
  }

  Future<String?> getToken() async {
    try {
      return await _messaging.getToken();
    } catch (e) {
      debugPrint("⚠️ [NotificationService] Could not get FCM token: $e");
      return null;
    }
  }

  Future<void> _setupNotifications() async {
    // Request permission for Android 13+
    if (await Permission.notification.isDenied) {
      await Permission.notification.request();
    }

    // Request permissions (especially for iOS)
    NotificationSettings settings = await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
      provisional: false,
    );

    if (settings.authorizationStatus == AuthorizationStatus.authorized) {
      debugPrint('User granted permission');
    } else {
      debugPrint('User declined or has not accepted permission');
    }

    // Get Fcm Token
    String? token = await getToken();
    debugPrint("FCM Token: $token");

    if (token != null) {
      _updateTokenOnServer(token);
    }

    // Listen for token refresh
    _messaging.onTokenRefresh.listen((newToken) {
      debugPrint("FCM Token Refreshed: $newToken");
      _updateTokenOnServer(newToken);
    });

    // Initialize Local Notifications for Foreground
    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    const DarwinInitializationSettings initializationSettingsIOS =
        DarwinInitializationSettings();

    const InitializationSettings initializationSettings =
        InitializationSettings(
          android: initializationSettingsAndroid,
          iOS: initializationSettingsIOS,
        );

    await _localNotifications.initialize(
      settings: initializationSettings,
      onDidReceiveNotificationResponse: (details) {
        // Handle notification tap (Foreground)
        _handleNotificationTap(details.payload);
      },
    );

    // Create Notification Channel for Android 8.0+
    const AndroidNotificationChannel channel = AndroidNotificationChannel(
      'high_importance_channel', // id
      'High Importance Notifications', // title
      description: 'This channel is used for important notifications.',
      importance: Importance.max,
    );

    await _localNotifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.createNotificationChannel(channel);

    // Listen to foreground messages
    FirebaseMessaging.onMessage.listen((RemoteMessage message) async {
      debugPrint(
        "📥 [NotificationService] Foreground Message: ${message.notification?.title}",
      );
      RemoteNotification? notification = message.notification;
      AndroidNotification? android = message.notification?.android;

      if (notification != null && !kIsWeb) {
        String? imageUrl = android?.imageUrl
            ?? message.data['image']?.toString()
            ?? message.data['image_url']?.toString()
            ?? message.data['imageUrl']?.toString();

        if (imageUrl != null && imageUrl.isNotEmpty && !imageUrl.startsWith('http')) {
          if (imageUrl.startsWith('/')) {
            imageUrl = 'https://merowish.com.np$imageUrl';
          } else {
            imageUrl = 'https://merowish.com.np/$imageUrl';
          }
        }

        BigPictureStyleInformation? bigPictureStyle;
        List<DarwinNotificationAttachment>? iosAttachments;

        if (imageUrl != null && imageUrl.isNotEmpty) {
          try {
            final String fileName = 'notification_img_${DateTime.now().millisecondsSinceEpoch}';
            final String filePath = await _downloadAndSaveFile(imageUrl, fileName);
            
            bigPictureStyle = BigPictureStyleInformation(
              FilePathAndroidBitmap(filePath),
              largeIcon: FilePathAndroidBitmap(filePath),
              contentTitle: notification.title,
              summaryText: notification.body,
            );
            
            iosAttachments = [DarwinNotificationAttachment(filePath)];
          } catch (e) {
            debugPrint("⚠️ [NotificationService] Failed to download notification image: $e");
          }
        }

        _localNotifications.show(
          id: notification.hashCode,
          title: notification.title,
          body: notification.body,
          notificationDetails: NotificationDetails(
            android: AndroidNotificationDetails(
              channel.id,
              channel.name,
              channelDescription: channel.description,
              icon: android?.smallIcon,
              importance: Importance.max,
              priority: Priority.high,
              ticker: 'ticker',
              styleInformation: bigPictureStyle,
            ),
            iOS: DarwinNotificationDetails(
              attachments: iosAttachments,
            ),
          ),
          payload: jsonEncode(message.data),
        );
      }
    });

    // Listen to background messages when app is opened from notification
    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      debugPrint("App opened from background notification");
      _handleNotificationTap(jsonEncode(message.data));
    });

    // Handle Terminated state
    RemoteMessage? initialMessage = await _messaging.getInitialMessage();
    if (initialMessage != null) {
      debugPrint("App opened from terminated state notification");
      _handleNotificationTap(jsonEncode(initialMessage.data));
    }
  }

  void _updateTokenOnServer(String token) {
    if (Get.isRegistered<AuthController>()) {
      Get.find<AuthController>().updateFcmToken(token);
    }
  }

  void _handleNotificationTap(String? payload) {
    debugPrint("🔔 [NotificationService] Handling tap. Payload: $payload");

    try {
      if (payload != null && payload.isNotEmpty) {
        final Map<String, dynamic> data = jsonDecode(payload);
        
        // Resiliently find order_id in nested structures
        String? orderId = data['order_id']?.toString() 
            ?? data['type_id']?.toString()
            ?? data['data']?['order_id']?.toString()
            ?? data['data']?['extra_data']?['order_id']?.toString();

        if (orderId != null && orderId.isNotEmpty) {
          Get.offAllNamed('/main', arguments: {'index': 2});
          return;
        }
      }

      debugPrint("🚀 [NotificationService] Navigating to /notifications");
      Get.toNamed('/notifications');
    } catch (e) {
      debugPrint("⚠️ [NotificationService] Error in tap handler: $e");
      Get.toNamed('/notifications');
    }
  }

  Future<String> _downloadAndSaveFile(String url, String fileName) async {
    final Directory directory = await getTemporaryDirectory();
    final String filePath = '${directory.path}/$fileName';
    final http.Response response = await http.get(Uri.parse(url));
    final File file = File(filePath);
    await file.writeAsBytes(response.bodyBytes);
    return filePath;
  }
}
