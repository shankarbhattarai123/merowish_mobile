class WishlistItem {
  final String id;
  final String title;
  final String imageUrl;
  final String price;
  final String? originalPrice;
  final String? discount;
  final String productUrl;
  final DateTime addedAt;

  WishlistItem({
    required this.id,
    required this.title,
    required this.imageUrl,
    required this.price,
    this.originalPrice,
    this.discount,
    required this.productUrl,
    required this.addedAt,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'imageUrl': imageUrl,
        'price': price,
        'originalPrice': originalPrice,
        'discount': discount,
        'productUrl': productUrl,
        'addedAt': addedAt.toIso8601String(),
      };

  factory WishlistItem.fromJson(Map<String, dynamic> json) => WishlistItem(
        id: json['id']?.toString() ?? '',
        title: json['title']?.toString() ?? '',
        imageUrl: json['imageUrl']?.toString() ?? '',
        price: json['price']?.toString() ?? 'TBD',
        originalPrice: json['originalPrice']?.toString(),
        discount: json['discount']?.toString(),
        productUrl: json['productUrl']?.toString() ?? '',
        addedAt: DateTime.parse(json['addedAt']?.toString() ?? DateTime.now().toIso8601String()),
      );
}
