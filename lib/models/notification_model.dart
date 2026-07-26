class NotificationModel {
  final String id;
  final String title;
  final String message;
  final String type;
  final String? link;
  final dynamic data;
  final String? orderId;
  final bool isRead;
  final DateTime createdAt;
  final String? imageUrl;

  NotificationModel({
    required this.id,
    required this.title,
    required this.message,
    required this.type,
    this.link,
    this.data,
    this.orderId,
    required this.isRead,
    required this.createdAt,
    this.imageUrl,
  });

  NotificationModel copyWith({
    String? id,
    String? title,
    String? message,
    String? type,
    String? link,
    dynamic data,
    String? orderId,
    bool? isRead,
    DateTime? createdAt,
    String? imageUrl,
  }) {
    return NotificationModel(
      id: id ?? this.id,
      title: title ?? this.title,
      message: message ?? this.message,
      type: type ?? this.type,
      link: link ?? this.link,
      data: data ?? this.data,
      orderId: orderId ?? this.orderId,
      isRead: isRead ?? this.isRead,
      createdAt: createdAt ?? this.createdAt,
      imageUrl: imageUrl ?? this.imageUrl,
    );
  }

  factory NotificationModel.fromJson(Map<String, dynamic> json) {
    final Map<String, dynamic> payload = (json['data'] is Map) ? Map<String, dynamic>.from(json['data']) : {};
    final Map<String, dynamic> extra = (payload['extra_data'] is Map)
        ? Map<String, dynamic>.from(payload['extra_data'])
        : (payload['data'] is Map)
            ? Map<String, dynamic>.from(payload['data'])
            : {};

    String? extractedOrderId = json['order_id']?.toString() 
        ?? payload['order_id']?.toString() 
        ?? extra['order_id']?.toString()
        ?? extra['type_id']?.toString();

    String title = payload['title']?.toString() ?? json['title']?.toString() ?? 'Notification';
    String message = payload['body']?.toString() ?? payload['message']?.toString() ?? json['body']?.toString() ?? json['message'] ?? '';
    String? link = payload['click_action']?.toString() ?? payload['link']?.toString() ?? json['link']?.toString();

    String? imageUrl = json['image_url']?.toString()
        ?? json['image']?.toString()
        ?? payload['image_url']?.toString()
        ?? payload['image']?.toString()
        ?? extra['image_url']?.toString()
        ?? extra['image']?.toString();

    if (imageUrl != null && imageUrl.isNotEmpty && !imageUrl.startsWith('http')) {
      if (imageUrl.startsWith('/')) {
        imageUrl = 'https://merowish.com.np$imageUrl';
      } else {
        imageUrl = 'https://merowish.com.np/$imageUrl';
      }
    }

    return NotificationModel(
      id: (json['id'] ?? '').toString(),
      title: title,
      message: message,
      type: extra['notification_type']?.toString() ?? extra['type']?.toString() ?? json['type']?.toString() ?? 'system',
      link: link,
      data: json['data'],
      orderId: extractedOrderId,
      isRead: json['read_at'] != null || json['is_read'] == true || json['status'] == 'read',
      createdAt: DateTime.tryParse(json['created_at'] ?? '') ?? DateTime.now(),
      imageUrl: imageUrl,
    );
  }
}
