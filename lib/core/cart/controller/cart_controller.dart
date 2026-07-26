import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:merowish/utils/theme_colors.dart';
import 'package:get/get.dart';
import 'package:flutter_network_library/flutter_network_library.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:merowish/utils/styles.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:animate_do/animate_do.dart';
import '../../../models/cart_models.dart';
import 'package:merowish/core/auth/controller/auth_controller.dart';
import 'package:merowish/core/auth/screens/login_screen.dart' as merowish_login;

class CartController extends GetxController {
  final RxList<CartItem> cartItems = <CartItem>[].obs;
  final RxBool isLoading = true.obs;
  final RxBool isNprSelected = true.obs;
  final Rx<CartMeta?> cartMeta = Rx<CartMeta?>(null);

  // Discount state
  final RxBool _hasDiscount = false.obs;
  bool get hasDiscount => _hasDiscount.value;

  static const double nprToInrRate = 1.6;

  @override
  void onInit() {
    super.onInit();
    fetchCart();
  }

  // Helper to filter out items pending price correction or not payable
  List<CartItem> get activeCheckoutItems => cartItems.where((item) {
    final status = item.priceCorrectionStatus.toLowerCase();
    final isResolved = status == 'resolved' || status == 'applied';
    if (isResolved) return true;

    return item.quoteState.toLowerCase() != 'correction_pending' &&
        status != 'pending' &&
        item.payable;
  }).toList();

  // Reactive Totals based on API Items (in NPR)
  double get subtotalNpr => activeCheckoutItems.fold(
    0.0,
    (sum, item) => sum + item.breakdown.grossTotal,
  );

  double get totalDiscountNpr {
    if (cartMeta.value?.breakdown != null &&
        cartMeta.value!.breakdown.discountAmount > 0) {
      return cartMeta.value!.breakdown.discountAmount;
    }
    return activeCheckoutItems.fold(
      0.0,
      (sum, item) => sum + item.breakdown.discountAmount,
    );
  }

  double get diamondDiscountNpr => activeCheckoutItems.fold(
    0.0,
    (sum, item) => sum + item.breakdown.dstAmount,
  );

  double get onlyForYouDiscountNpr {
    if (cartMeta.value != null && cartMeta.value!.rawDiscountAmount > 0) {
      return cartMeta.value!.rawDiscountAmount;
    }
    return activeCheckoutItems.fold(
      0.0,
      (sum, item) => sum + item.breakdown.discountAmount,
    );
  }

  double get activeSubtotalNpr => subtotalNpr;

  // Active discount in NPR (when applied)
  double get activeDiscountNpr => hasDiscount ? totalDiscountNpr : 0.0;

  // Active final amount in NPR
  double get activeFinalAmountNpr =>
      hasDiscount ? (subtotalNpr - activeDiscountNpr) : activeSubtotalNpr;

  double get activeGrandTotalNpr => activeSubtotalNpr;

  // Reactive Display Values depending on Currency Toggle (NPR vs INR)
  double get activeSubtotal => isNprSelected.value
      ? activeSubtotalNpr
      : (activeSubtotalNpr / nprToInrRate);

  double get onlyForYouDiscount => isNprSelected.value
      ? onlyForYouDiscountNpr
      : (onlyForYouDiscountNpr / nprToInrRate);

  double get totalDiscount => isNprSelected.value
      ? totalDiscountNpr
      : (totalDiscountNpr / nprToInrRate);

  double get activeDiscount => isNprSelected.value
      ? activeDiscountNpr
      : (activeDiscountNpr / nprToInrRate);

  double get activeTotalDiscount => isNprSelected.value
      ? (hasDiscount ? totalDiscountNpr : 0.0)
      : (hasDiscount ? (totalDiscountNpr / nprToInrRate) : 0.0);

  double get activeFinalAmount => isNprSelected.value
      ? activeFinalAmountNpr
      : (activeFinalAmountNpr / nprToInrRate);

  double get activeGrandTotal => activeSubtotal;

  // Derived Advance & COD Fields
  double get activeAdvance => (activeFinalAmount * 0.25 * 100).floor() / 100;
  double get activeCod => activeFinalAmount - activeAdvance;

  Future<void> fetchCart({bool showLoading = true}) async {
    if (showLoading) isLoading.value = true;
    try {
      await RESTExecutor(
        domain: 'cart',
        label: 'index',
        method: 'GET',
        successCallback: (res) {
          final data = res.data;
          if (data is Map) {
            if (data['data'] is List) {
              cartItems.value = (data['data'] as List)
                  .map((e) => CartItem.fromJson(e))
                  .toList();
            }
            Map<String, dynamic> metaMap = {};
            if (data['meta'] is Map) {
              metaMap.addAll(Map<String, dynamic>.from(data['meta']));
            }
            if (data['breakdown'] is Map) {
              metaMap['breakdown'] = data['breakdown'];
            }
            if (metaMap.isEmpty) {
              metaMap = Map<String, dynamic>.from(data);
            }
            cartMeta.value = CartMeta.fromJson(metaMap);
          }
        },
      ).execute();
    } catch (e) {
      debugPrint('Error fetching cart: $e');
    } finally {
      isLoading.value = false;
    }
  }

  void applyDiscount() {
    _hasDiscount.value = true;
    EasyLoading.showSuccess('Discount Applied!');
  }

  void removeDiscount() {
    _hasDiscount.value = false;
    EasyLoading.showInfo('Discount Removed');
  }

  void incrementQuantity(CartItem item) {
    updateItem(item, item.quantity + 1);
  }

  void decrementQuantity(CartItem item) {
    if (item.quantity > 1) {
      updateItem(item, item.quantity - 1);
    }
  }

  void removeItem(CartItem item) {
    Get.dialog(
      Dialog(
        backgroundColor: Colors.transparent,
        child: FadeInUp(
          duration: const Duration(milliseconds: 300),
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Get.isDarkMode ? const Color(0xFF1E293B) : Colors.white,
              borderRadius: BorderRadius.circular(32),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.2),
                  blurRadius: 20,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: ThemeColor.error.withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    FontAwesomeIcons.trashCan,
                    color: ThemeColor.error,
                    size: 28,
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  'Remove Item?',
                  style: header2.copyWith(
                    color: Get.isDarkMode ? Colors.white : ThemeColor.slate800,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Are you sure you want to remove this item from your cart? This action cannot be undone.',
                  textAlign: TextAlign.center,
                  style: header5.copyWith(
                    color: ThemeColor.slate500,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 32),
                Row(
                  children: [
                    Expanded(
                      child: TextButton(
                        onPressed: () => Get.back(),
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                            side: BorderSide(
                              color: Get.isDarkMode
                                  ? Colors.white10
                                  : const Color(0xFFE5E7EB),
                            ),
                          ),
                        ),
                        child: Text(
                          'Cancel',
                          style: header4.copyWith(color: ThemeColor.slate500),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () {
                          Get.back();
                          _executeRemoveItem(item);
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: ThemeColor.error,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        child: Text(
                          'Remove',
                          style: header4.copyWith(color: Colors.white),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _executeRemoveItem(CartItem item) {
    EasyLoading.show(
      status: 'Removing...',
      maskType: EasyLoadingMaskType.black,
    );
    RESTExecutor(
      domain: 'cart',
      label: 'items-destroy',
      method: 'DELETE',
      identifiers: [item.id.toString()],
      successCallback: (res) {
        fetchCart(showLoading: false);
        EasyLoading.dismiss();
      },
      errorCallback: (err) => EasyLoading.dismiss(),
    ).execute();
  }

  void updateItem(CartItem item, int newQuantity) {
    EasyLoading.show(
      status: 'Updating...',
      maskType: EasyLoadingMaskType.black,
    );
    RESTExecutor(
      domain: 'cart',
      label: 'items-update',
      method: 'PATCH',
      identifiers: [item.id.toString()],
      successCallback: (res) {
        fetchCart(showLoading: false);
        EasyLoading.dismiss();
      },
      errorCallback: (err) => EasyLoading.dismiss(),
    ).execute(data: {'quantity': newQuantity});
  }

  void requestPriceCorrection(CartItem item) {
    item.quoteState = 'correction_pending';
    item.badgeLabel = 'Correction Pending';
    cartItems.refresh();

    EasyLoading.show(
      status: 'Requesting...',
      maskType: EasyLoadingMaskType.black,
    );
    RESTExecutor(
      domain: 'cart',
      label: 'price-correction',
      method: 'POST',
      identifiers: [item.key],
      successCallback: (res) {
        final msg =
            res.data?['message']?.toString() ?? 'Price correction requested';
        EasyLoading.showSuccess(msg);
        fetchCart(showLoading: false);
      },
      errorCallback: (err) {
        final errData = err.error;
        final msg =
            errData['message']?.toString() ??
            'Failed to request price correction';
        EasyLoading.showError(msg);
        fetchCart(showLoading: false);
      },
    ).execute();
  }

  Future<bool> addItem({
    required String productLink,
    required String comment,
    String? productName,
    int quantity = 1,
  }) async {
    final completer = Completer<bool>();

    if (Get.isRegistered<AuthController>()) {
      if (!Get.find<AuthController>().isLoggedIn.value) {
        Get.toNamed('/login') ??
            Get.to(() => const merowish_login.LoginScreen());
        return false;
      }
    }

    EasyLoading.show(
      status: 'Adding to Cart...\nThis may take up to 20s',
      maskType: EasyLoadingMaskType.black,
    );

    // Truncate product name to prevent DB overflow (column limit is usually 191 or 255)
    String? truncatedName;
    if (productName != null) {
      truncatedName = productName.length > 190
          ? '${productName.substring(0, 187)}...'
          : productName;
    }

    RESTExecutor(
      domain: 'cart',
      label: 'items-store',
      method: 'POST',
      successCallback: (res) {
        EasyLoading.showSuccess('Added to cart!');
        fetchCart(showLoading: false);
        completer.complete(true);
      },
      errorCallback: (err) {
        final errData = err.error;
        final statusCode = err.statusCode ?? (errData['statusCode']);

        EasyLoading.dismiss();

        if (statusCode == 401) {
          Get.toNamed('/login') ??
              Get.to(() => const merowish_login.LoginScreen());
        } else {
          final msg = (errData['message']?.toString() ??
              'Unable to fetch product details right now.');
          debugPrint('cartController.addItem error: $msg');
        }
        completer.complete(false);
      },
    ).execute(
      data: {
        "order_flow": "QUICK",
        "comment": comment,
        "product_link": productLink,
        "quantity": quantity,
        "product_name": truncatedName,
      },
    );

    return completer.future;
  }

  Future<String?> processCheckout({
    required List<String> itemKeys,
    bool applyDiscount = true,
  }) async {
    final completer = Completer<String?>();

    if (itemKeys.isEmpty) {
      EasyLoading.showError('Please select items to checkout');
      return null;
    }

    EasyLoading.show(
      status: 'Preparing Checkout...',
      maskType: EasyLoadingMaskType.black,
    );

    try {
      await RESTExecutor(
        domain: 'cart',
        label: 'checkout',
        method: 'POST',
        successCallback: (res) {
          EasyLoading.dismiss();
          final data = (res.data?['data'] ?? {}) as Map;
          final String? checkoutId =
              data['checkout_id']?.toString() ?? data['id']?.toString();

          if (checkoutId == null) {
            EasyLoading.showError('Could not create checkout session.');
            completer.complete(null);
          } else {
            completer.complete(checkoutId);
          }
        },
        errorCallback: (err) {
          EasyLoading.dismiss();
          final errData = err.error;
          final msg = (errData['message']?.toString() ?? 'Checkout failed');
          EasyLoading.showError(msg);
          completer.complete(null);
        },
      ).execute(data: {'apply_discount': applyDiscount, 'item_keys': itemKeys});
    } catch (e) {
      EasyLoading.dismiss();
      completer.complete(null);
    }

    return completer.future;
  }
}
