class OrderModel {
  final int id;
  final String orderCode;
  final String status;
  final String orderDate;
  final String? estArrival;
  final List<String> items;
  final String thumbnailUrl;

  // NPR Values
  final double totalNpr;
  final double advanceNpr;
  final double dueCodNpr;
  final double productPriceNpr;
  final double shippingNpr;
  final double customsNpr;
  final double serviceChargeNpr;
  final double taxNpr;
  final double subtotalNpr;
  final double discountNpr;
  final double dstNpr;

  // INR Values
  final double totalInr;
  final double productPriceInr;
  final double shippingInr;
  final double customsInr;
  final double serviceChargeInr;
  final double taxInr;
  final double subtotalInr;
  final double discountInr;
  final double dstInr;

  final String statusLabel; // For the current display label
  final String? subtitle; // For the current status date/context
  final String? productLink; // Original product URL
  final String? trackingId;
  final String? trackingLink;
  final String? shippingPartner;
  final List<TrackingStep> tracking;

  // Percentage & Weight Info
  final double serviceChargePercent;
  final double importPercent;
  final String? importSubcategory;
  final double vatPercent;
  final double weight;
  final bool payable;
  final bool canCheckout;
  final bool hasAdvancePayment;
  final String? orderFlow;
  final String? orderBy;
  final bool showFinanceSummary;
  final bool isPriceCalculationPending;
  final bool showBreakdown;
  final bool? canCancelFromApi;

  OrderModel({
    required this.id,
    required this.orderCode,
    required this.status,
    required this.statusLabel,
    this.subtitle,
    this.productLink,
    required this.orderDate,
    required this.estArrival,
    required this.items,
    required this.thumbnailUrl,
    required this.totalNpr,
    required this.advanceNpr,
    required this.dueCodNpr,
    this.productPriceNpr = 0,
    this.shippingNpr = 0,
    this.customsNpr = 0,
    this.serviceChargeNpr = 0,
    this.taxNpr = 0,
    this.subtotalNpr = 0,
    this.totalInr = 0,
    this.productPriceInr = 0,
    this.shippingInr = 0,
    this.customsInr = 0,
    this.serviceChargeInr = 0,
    this.taxInr = 0,
    this.subtotalInr = 0,
    this.discountNpr = 0,
    this.discountInr = 0,
    this.dstNpr = 0,
    this.dstInr = 0,
    this.trackingId,
    this.trackingLink,
    this.shippingPartner,
    this.tracking = const [],
    this.serviceChargePercent = 0,
    this.importPercent = 0,
    this.importSubcategory,
    this.vatPercent = 0,
    this.weight = 0,
    this.payable = false,
    this.canCheckout = false,
    this.hasAdvancePayment = false,
    this.orderFlow,
    this.orderBy,
    this.showFinanceSummary = true,
    this.isPriceCalculationPending = false,
    this.showBreakdown = true,
    this.canCancelFromApi,
  });

  OrderModel copyWith({
    int? id,
    String? orderCode,
    String? status,
    String? statusLabel,
    String? subtitle,
    String? productLink,
    String? orderDate,
    String? estArrival,
    List<String>? items,
    String? thumbnailUrl,
    double? totalNpr,
    double? advanceNpr,
    double? dueCodNpr,
    double? productPriceNpr,
    double? shippingNpr,
    double? customsNpr,
    double? serviceChargeNpr,
    double? taxNpr,
    double? subtotalNpr,
    double? totalInr,
    double? productPriceInr,
    double? shippingInr,
    double? customsInr,
    double? serviceChargeInr,
    double? taxInr,
    double? subtotalInr,
    double? discountNpr,
    double? discountInr,
    double? dstNpr,
    double? dstInr,
    String? trackingId,
    String? trackingLink,
    String? shippingPartner,
    List<TrackingStep>? tracking,
    double? serviceChargePercent,
    double? importPercent,
    String? importSubcategory,
    double? vatPercent,
    double? weight,
    bool? payable,
    bool? canCheckout,
    bool? hasAdvancePayment,
    String? orderFlow,
    String? orderBy,
    bool? showFinanceSummary,
    bool? isPriceCalculationPending,
    bool? showBreakdown,
    bool? canCancelFromApi,
  }) {
    return OrderModel(
      id: id ?? this.id,
      orderCode: orderCode ?? this.orderCode,
      status: status ?? this.status,
      statusLabel: statusLabel ?? this.statusLabel,
      subtitle: subtitle ?? this.subtitle,
      productLink: productLink ?? this.productLink,
      orderDate: orderDate ?? this.orderDate,
      estArrival: estArrival ?? this.estArrival,
      items: items ?? this.items,
      thumbnailUrl: thumbnailUrl ?? this.thumbnailUrl,
      totalNpr: totalNpr ?? this.totalNpr,
      advanceNpr: advanceNpr ?? this.advanceNpr,
      dueCodNpr: dueCodNpr ?? this.dueCodNpr,
      productPriceNpr: productPriceNpr ?? this.productPriceNpr,
      shippingNpr: shippingNpr ?? this.shippingNpr,
      customsNpr: customsNpr ?? this.customsNpr,
      serviceChargeNpr: serviceChargeNpr ?? this.serviceChargeNpr,
      taxNpr: taxNpr ?? this.taxNpr,
      subtotalNpr: subtotalNpr ?? this.subtotalNpr,
      totalInr: totalInr ?? this.totalInr,
      productPriceInr: productPriceInr ?? this.productPriceInr,
      shippingInr: shippingInr ?? this.shippingInr,
      customsInr: customsInr ?? this.customsInr,
      serviceChargeInr: serviceChargeInr ?? this.serviceChargeInr,
      taxInr: taxInr ?? this.taxInr,
      subtotalInr: subtotalInr ?? this.subtotalInr,
      discountNpr: discountNpr ?? this.discountNpr,
      discountInr: discountInr ?? this.discountInr,
      dstNpr: dstNpr ?? this.dstNpr,
      dstInr: dstInr ?? this.dstInr,
      trackingId: trackingId ?? this.trackingId,
      trackingLink: trackingLink ?? this.trackingLink,
      shippingPartner: shippingPartner ?? this.shippingPartner,
      tracking: tracking ?? this.tracking,
      serviceChargePercent: serviceChargePercent ?? this.serviceChargePercent,
      importPercent: importPercent ?? this.importPercent,
      importSubcategory: importSubcategory ?? this.importSubcategory,
      vatPercent: vatPercent ?? this.vatPercent,
      weight: weight ?? this.weight,
      payable: payable ?? this.payable,
      canCheckout: canCheckout ?? this.canCheckout,
      hasAdvancePayment: hasAdvancePayment ?? this.hasAdvancePayment,
      orderFlow: orderFlow ?? this.orderFlow,
      orderBy: orderBy ?? this.orderBy,
      showFinanceSummary: showFinanceSummary ?? this.showFinanceSummary,
      isPriceCalculationPending:
          isPriceCalculationPending ?? this.isPriceCalculationPending,
      showBreakdown: showBreakdown ?? this.showBreakdown,
      canCancelFromApi: canCancelFromApi ?? this.canCancelFromApi,
    );
  }
}

class TrackingStep {
  final String status;
  final String date;
  final bool isCompleted;
  final String? reason; // NEW: cancellation/status reason, if provided

  TrackingStep({
    required this.status,
    required this.date,
    this.isCompleted = false,
    this.reason,
  });
}
