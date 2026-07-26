import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:merowish/models/wishlist_model.dart';

class WishlistController extends GetxController {
final _storage = GetStorage();
final String _storageKey = 'wishlist_items';

final RxList<WishlistItem> wishlistItems = <WishlistItem>[].obs;

@override
void onInit() {
  super.onInit();
  _loadWishlist();
}

void _loadWishlist() {
  final storedData = _storage.read<List>(_storageKey);
  if (storedData != null) {
    wishlistItems.assignAll(
      storedData.map((e) => WishlistItem.fromJson(Map<String, dynamic>.from(e))).toList(),
    );
  }
}

void _saveWishlist() {
  _storage.write(_storageKey, wishlistItems.map((e) => e.toJson()).toList());
}

void toggleWishlist({
  required String title,
  required String imageUrl,
  required String price,
  String? originalPrice,
  String? discount,
  required String productUrl,
}) {
  final existingIndex = wishlistItems.indexWhere((item) => _normalizeUrl(item.productUrl) == _normalizeUrl(productUrl));

  if (existingIndex != -1) {
    wishlistItems.removeAt(existingIndex);
  } else {
    wishlistItems.insert(0, WishlistItem(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      title: title,
      imageUrl: imageUrl,
      price: price,
      originalPrice: originalPrice,
      discount: discount,
      productUrl: productUrl,
      addedAt: DateTime.now(),
    ));
  }
  _saveWishlist();
}

bool isWishlisted(String url) {
  return wishlistItems.any((item) => _normalizeUrl(item.productUrl) == _normalizeUrl(url));
}

void removeItem(String id) {
  wishlistItems.removeWhere((item) => item.id == id);
  _saveWishlist();
}

String _normalizeUrl(String url) {
  // Remove query params if any for better matching
  return url.split('?').first;
}
}
