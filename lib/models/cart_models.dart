class CartBreakdown {
  final double advancePayment;
  final double chargeableWeight;
  final double discountAmount;
  final double discountPercent;
  final double dstAmount;
  final bool dstEnabled;
  final double dstPercent;
  final double exciseDuty;
  final double excisePercent;
  final double grossTotal;
  final double grandTotal;
  final double importDuty;
  final double importPercent;
  final String? importSubcategory;
  final double finalAmount;
  final double priceNpr;
  final double pendingPayment;
  final double serviceFee;
  final double serviceFeePercent;
  final double shippingCharge;
  final double subtotal;
  final double vat;
  final double vatPercent;
  final double volumetricWeight;
  final bool isVolumetricApplied;

  CartBreakdown({
    required this.advancePayment,
    required this.chargeableWeight,
    required this.discountAmount,
    required this.discountPercent,
    required this.dstAmount,
    required this.dstEnabled,
    required this.dstPercent,
    required this.exciseDuty,
    required this.excisePercent,
    required this.grossTotal,
    required this.grandTotal,
    required this.importDuty,
    required this.importPercent,
    this.importSubcategory,
    required this.finalAmount,
    required this.priceNpr,
    required this.pendingPayment,
    required this.serviceFee,
    required this.serviceFeePercent,
    required this.shippingCharge,
    required this.subtotal,
    required this.vat,
    required this.vatPercent,
    required this.volumetricWeight,
    required this.isVolumetricApplied,
  });

  double get manualGrossTotalNpr {
    final calculatedVat =
        (priceNpr + importDuty + exciseDuty + serviceFee) * (vatPercent / 100);
    return priceNpr + importDuty + exciseDuty + serviceFee + calculatedVat + shippingCharge;
  }

  factory CartBreakdown.fromJson(Map<String, dynamic> json) {
    final double dst =
        (json['additional_discount_amount'] ?? json['dst_amount'] ?? 0)
            .toDouble();

    double discount = 0.0;
    if (json['discount_amount'] != null) {
      discount = (json['discount_amount'] as num).toDouble();
    } else if (json['base_discount_amount'] != null) {
      discount = (json['base_discount_amount'] as num).toDouble();
    }

    return CartBreakdown(
      advancePayment: (json['advance_payment'] ?? 0).toDouble(),
      chargeableWeight: (json['chargeable_weight'] ?? 0).toDouble(),
      discountAmount: discount,
      discountPercent: (json['discount_percent'] ?? 0).toDouble(),
      dstAmount: dst,
      dstEnabled: json['dst_enabled'] ?? false,
      dstPercent: (json['dst_percent'] ?? 0).toDouble(),
      exciseDuty: (json['excise_duty'] ?? 0).toDouble(),
      excisePercent: (json['excise_percent'] ?? 0).toDouble(),
      grossTotal: (json['gross_total'] ?? 0).toDouble(),
      grandTotal: (json['grand_total'] ?? 0).toDouble(),
      importDuty: (json['import_duty'] ?? 0).toDouble(),
      importPercent: (json['import_percent'] ?? 0).toDouble(),
      importSubcategory: _extractImportSubcategory(json),
      finalAmount: (json['final_amount'] ?? 0).toDouble(),
      priceNpr: (json['price_npr'] ?? 0).toDouble(),
      pendingPayment: (json['pending_payment'] ?? 0).toDouble(),
      serviceFee: (json['service_fee'] ?? 0).toDouble(),
      serviceFeePercent: (json['service_fee_percent'] ?? 0).toDouble(),
      shippingCharge: (json['shipping_charge'] ?? 0).toDouble(),
      subtotal: (json['subtotal'] ?? 0).toDouble(),
      vat: (json['vat'] ?? 0).toDouble(),
      vatPercent: (json['vat_percent'] ?? 0).toDouble(),
      volumetricWeight: (json['volumetric_weight'] ?? 0).toDouble(),
      isVolumetricApplied: json['is_volumetric_applied'] ?? false,
    );
  }

  static String? _extractImportSubcategory(Map<String, dynamic> json) {
    final keys = [
      'import_duty_subcategory',
      'import_duty_subcategory_name',
      'customs_subcategory',
      'customs_subcategory_name',
      'customs_category',
      'customs_category_name',
      'subcategory',
      'subcategory_name',
      'sub_category',
      'sub_category_name',
      'category',
      'category_name',
      'import_duty_category',
      'import_category',
      'import_subcategory',
      'import_subcategory_name',
    ];

    for (var key in keys) {
      final value = json[key];
      if (value != null) {
        final str = value.toString().trim();
        if (str.isNotEmpty) return str;
      }
    }
    return null;
  }
}

class CartItem {
  final String key;
  final String name;
  final String imageUrl;
  final String productLink;
  final int quantity;
  final double priceInr;
  final double priceNpr;
  final double weight;
  final String orderFlow;
  String quoteState;
  final String quoteStatusLabel;
  String badgeLabel;
  final bool payable;
  final String priceCorrectionStatus;
  final CartBreakdown breakdown;

  CartItem({
    required this.key,
    required this.name,
    required this.imageUrl,
    required this.productLink,
    required this.quantity,
    required this.priceInr,
    required this.priceNpr,
    required this.weight,
    required this.orderFlow,
    required this.quoteState,
    required this.quoteStatusLabel,
    required this.badgeLabel,
    required this.payable,
    required this.priceCorrectionStatus,
    required this.breakdown,
  });

  factory CartItem.fromJson(Map<String, dynamic> json) {
    final breakdownMap = json['breakdown'] is Map ? json['breakdown'] : {};
    String imageUrl = json['product_image_url'] ?? json['product_image'] ?? '';

    if (imageUrl.isNotEmpty && !imageUrl.startsWith('http')) {
      if (!imageUrl.startsWith('/')) {
        imageUrl = '/$imageUrl';
      }
      imageUrl = 'https://merowish.com.np$imageUrl';
    } else if (imageUrl.startsWith('http://')) {
      imageUrl = imageUrl.replaceFirst('http://', 'https://');
    }

    return CartItem(
      key: json['item_key'] ?? '',
      name: json['product_name'] ?? '',
      imageUrl: imageUrl,
      productLink: json['product_link'] ?? '',
      quantity: json['quantity'] ?? 1,
      priceInr:
          (json['price_inr'] ??
                  (breakdownMap['price_npr'] != null
                      ? (breakdownMap['price_npr'] as num).toDouble() / 1.6
                      : 0))
              .toDouble(),
      priceNpr: (json['price_npr'] ?? breakdownMap['price_npr'] ?? 0)
          .toDouble(),
      weight: (json['weight'] ?? 0).toDouble(),
      orderFlow: json['order_flow'] ?? '',
      quoteState: json['quote_state'] ?? '',
      quoteStatusLabel: json['quote_status_label'] ?? '',
      badgeLabel: json['badge_label'] ?? '',
      payable: json['payable'] ?? false,
      priceCorrectionStatus: json['price_correction_status'] ?? '',
      breakdown: CartBreakdown.fromJson(breakdownMap),
    );
  }

  // Backward compatibility getter
  String get id => key;
  double get totalNpr => breakdown.finalAmount;
}

class CartMeta {
  final int count;
  final CartBreakdown breakdown;
  final double rawDiscountAmount;

  CartMeta({
    required this.count,
    required this.breakdown,
    required this.rawDiscountAmount,
  });

  factory CartMeta.fromJson(Map<String, dynamic> json) {
    final breakdownJson = (json['breakdown'] is Map)
        ? json['breakdown']
        : (json['data'] is Map && json['data']['breakdown'] is Map)
            ? json['data']['breakdown']
            : json;

    double rawDiscount = 0.0;
    if (breakdownJson is Map) {
      rawDiscount = (breakdownJson['discount_amount'] ??
              breakdownJson['base_discount_amount'] ??
              0)
          .toDouble();
    }

    return CartMeta(
      count: json['count'] ?? 0,
      breakdown: CartBreakdown.fromJson(breakdownJson ?? {}),
      rawDiscountAmount: rawDiscount,
    );
  }
}
