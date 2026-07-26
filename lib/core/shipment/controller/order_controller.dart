import 'dart:io';
import 'package:flutter/material.dart';
import 'package:merowish/utils/styles.dart';
import 'package:merowish/utils/theme_colors.dart';
import 'dart:convert';
import 'package:get/get.dart';
import 'dart:async';
import 'package:flutter_network_library/flutter_network_library.dart';
import 'package:merowish/models/order_model.dart';
import 'package:intl/intl.dart' as intl;
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:mime/mime.dart';
import 'package:merowish/core/cart/controller/cart_controller.dart';
import 'package:merowish/utils/order_utils.dart';

class OrderController extends GetxController {
  var orders = <OrderModel>[].obs;
  var isLoading = true.obs;
  var isMoreLoading = false.obs;
  var currentPage = 1.obs;
  var lastPage = 1.obs;
  var selectedFilter = 'All'.obs;
  var searchQuery = ''.obs;
  var isNpr = true.obs;

  void toggleCurrency() {
    isNpr.value = !isNpr.value;
  }

  void setFilter(String filter) {
    selectedFilter.value = filter;
  }

  void setSearch(String query) {
    searchQuery.value = query;
  }

  List<OrderModel> get filteredOrders {
    final filter = selectedFilter.value.toLowerCase().trim();
    final query = searchQuery.value.toLowerCase().trim();

    return orders.where((order) {
      // 1. Search Filter
      bool matchesSearch = true;
      if (query.isNotEmpty) {
        matchesSearch =
            order.orderCode.toLowerCase().contains(query) ||
            order.items.any((item) => item.toLowerCase().contains(query));
      }
      if (!matchesSearch) return false;

      // 2. Status Filter
      if (filter == 'all') return true;
      final status = order.statusLabel.toLowerCase().trim();

      if (filter == 'delivered')
        return status == 'delivered' || status == 'completed';
      if (filter == 'delivery failed') return status == 'delivery failed';
      if (filter.contains('shipped'))
        return status.contains('shipped') || status.contains('logistic');
      if (filter.contains('nepal')) return status.contains('nepal');
      if (filter.contains('warehouse'))
        return status.contains('warehouse') || status.contains('godown');
      if (filter.contains('approved')) return status.contains('approved');
      if (filter.contains('incoming')) return status.contains('incoming');
      if (filter.contains('created')) return status.contains('created');
      if (filter.contains('cancelled')) return status.contains('cancel');
      if (filter.contains('quotation')) return status.contains('quotation');

      return status.contains(filter);
    }).toList();
  }

  @override
  void onInit() {
    super.onInit();
    fetchOrders();
  }

  Future<void> fetchOrders({
    bool showLoading = true,
    bool isLoadMore = false,
  }) async {
    if (showLoading) isLoading.value = true;
    if (!isLoadMore) currentPage.value = 1;

    try {
      final completer = Completer<bool>();

      RESTExecutor(
        domain: 'orders',
        label: 'index',
        method: 'GET',
        params: {'page': currentPage.value.toString(), 'per_page': '50'},
        successCallback: (res) {
          final rawData = res.data;
          List dataList = [];

          if (rawData is Map) {
            if (rawData['data'] is List) dataList = rawData['data'];
            if (rawData['last_page'] != null) {
              lastPage.value =
                  int.tryParse(rawData['last_page'].toString()) ?? 1;
            } else if (rawData['meta']?['last_page'] != null) {
              lastPage.value =
                  int.tryParse(rawData['meta']['last_page'].toString()) ?? 1;
            }
          } else if (rawData is List) {
            dataList = rawData;
            lastPage.value = 1;
          }

          final List<OrderModel> fetched = dataList
              .map((e) {
                if (e is! Map) return null;
                // Resilient numeric parser
                double p(dynamic keyOrKeys) {
                  final keys = keyOrKeys is List ? keyOrKeys : [keyOrKeys];
                  for (var key in keys) {
                    dynamic val =
                        e['finance']?[key] ??
                        e['breakdown']?[key] ??
                        e['costs']?[key] ??
                        e['meta']?[key] ??
                        e[key];
                    if (val != null) {
                      if (val is num) return val.toDouble();
                      final s = val
                          .toString()
                          .replaceAll('NPR', '')
                          .replaceAll('रु', '')
                          .replaceAll('₹', '')
                          .replaceAll('Rs.', '')
                          .replaceAll(',', '')
                          .replaceAll(' ', '')
                          .trim();
                      final parsed = double.tryParse(s);
                      if (parsed != null) return parsed;
                    }
                  }
                  return 0;
                }

                final priceNpr = p(['price_npr', 'product_price']);
                final priceInr = p(['price_inr', 'product_price_inr']);
                final double orderRate = (priceNpr > 0 && priceInr > 0)
                    ? (priceNpr / priceInr)
                    : 1.6;

                return OrderModel(
                  id: int.tryParse(e['id']?.toString() ?? '0') ?? 0,
                  orderCode: e['order_code']?.toString() ?? 'N/A',
                  status: e['status']?.toString() ?? '0',
                  statusLabel: e['status_label']?.toString() ?? 'Unknown',
                  subtitle: e['subtitle']?.toString(),
                  productLink: e['product_link']?.toString(),
                  orderDate: e['order_date']?.toString() ?? 'N/A',
                  thumbnailUrl:
                      e['product_image_url']?.toString() ??
                      'https://via.placeholder.com/150',
                  items: List<String>.from(
                    e['item_names'] ??
                        [e['display_product_name'] ?? 'Merowish Order'],
                  ),
                  estArrival: e['estimated_arrival_date']?.toString(),

                  totalNpr: p([
                    'final_amount',
                    'total_npr',
                    'grand_total',
                    'total',
                  ]),
                  advanceNpr: p(['advance_payment', 'advance_npr']),
                  dueCodNpr: p(['pending_payment', 'due_cod_npr', 'due_npr', 'cod_npr']) != 0
                      ? p(['pending_payment', 'due_cod_npr', 'due_npr', 'cod_npr'])
                      : (p([
                              'final_amount',
                              'total_npr',
                              'grand_total',
                              'total',
                            ]) -
                            p(['advance_payment', 'advance_npr'])),
                  productPriceNpr: priceNpr,
                  shippingNpr: p([
                    'shipping_charge',
                    'shipping_npr',
                    'shipping',
                  ]),
                  customsNpr: p([
                    'import_duty',
                    'customs_npr',
                    'customs',
                    'import_tax',
                  ]),
                  serviceChargeNpr: p([
                    'service_fee',
                    'service_charge_npr',
                    'service_charge',
                  ]),
                  taxNpr: p(['vat', 'tax_npr', 'tax']),
                  subtotalNpr:
                      p([
                            'gross_total',
                            'subtotal_npr',
                            'sub_total',
                            'subtotal',
                          ]) !=
                          0
                      ? p([
                          'gross_total',
                          'subtotal_npr',
                          'sub_total',
                          'subtotal',
                        ])
                      : (p(['price_npr', 'product_price']) +
                            p([
                              'service_fee',
                              'service_charge_npr',
                              'service_charge',
                            ]) +
                            p([
                              'import_duty',
                              'customs_npr',
                              'customs',
                              'import_tax',
                            ]) +
                            p(['vat', 'tax_npr', 'tax'])),

                  totalInr: p(['total_inr', 'grand_total_inr']) != 0
                      ? p(['total_inr', 'grand_total_inr'])
                      : (p([
                              'final_amount',
                              'total_npr',
                              'grand_total',
                              'total',
                            ]) /
                            orderRate),

                  productPriceInr: priceInr != 0
                      ? priceInr
                      : (priceNpr / orderRate),
                  shippingInr: p(['shipping_charge_inr', 'shipping_inr']) != 0
                      ? p(['shipping_charge_inr', 'shipping_inr'])
                      : (p(['shipping_charge', 'shipping_npr', 'shipping']) /
                            orderRate),
                  customsInr: p(['import_duty_inr', 'customs_inr']) != 0
                      ? p(['import_duty_inr', 'customs_inr'])
                      : (p([
                              'import_duty',
                              'customs_npr',
                              'customs',
                              'import_tax',
                            ]) /
                            orderRate),
                  serviceChargeInr:
                      p(['service_fee_inr', 'service_charge_inr']) != 0
                      ? p(['service_fee_inr', 'service_charge_inr'])
                      : (p([
                              'service_fee',
                              'service_charge_npr',
                              'service_charge',
                            ]) /
                            orderRate),
                  taxInr: p(['vat_inr', 'tax_inr']) != 0
                      ? p(['vat_inr', 'tax_inr'])
                      : (p(['vat', 'tax_npr', 'tax']) / orderRate),

                  discountNpr: () {
                    final totalD = p(['total_discount', 'all_discounts']);
                    final diamondD = p([
                      'diamond_discount',
                      'additional_diamond_discount',
                      'diamond_member_discount',
                      'diamond_amount',
                      'diamond_discount_amount',
                      'dst_amount',
                      'dst_npr',
                      'dst_discount',
                      'dst',
                      'diamond',
                    ]);
                    double onlyForYou = p([
                      'discount_npr',
                      'base_discount_amount',
                      'only_for_you',
                      'only_for_you_amount',
                      'discount_amount',
                      'discount',
                      'coupon_discount',
                    ]);

                    // If onlyForYou is equal to totalD or discount_amount, it likely includes diamond discount
                    if (diamondD > 0 &&
                        onlyForYou >= diamondD &&
                        (onlyForYou == totalD ||
                            onlyForYou == p('discount_amount') ||
                            onlyForYou == p('discount_npr'))) {
                      return onlyForYou - diamondD;
                    }
                    return onlyForYou;
                  }(),

                  discountInr: () {
                    final diamondD = p([
                      'diamond_discount_inr',
                      'additional_diamond_discount_inr',
                      'diamond_member_discount_inr',
                      'diamond_amount_inr',
                      'diamond_discount_amount_inr',
                      'dst_amount_inr',
                      'dst_inr',
                      'dst_discount_inr',
                    ]);
                    double onlyForYou = p([
                      'discount_inr',
                      'only_for_you_inr',
                      'only_for_you_amount_inr',
                      'discount_amount_inr',
                      'coupon_discount_inr',
                    ]);
                    if (diamondD > 0 && onlyForYou >= diamondD) {
                      return onlyForYou - diamondD;
                    }
                    return onlyForYou;
                  }(),

                  dstNpr: p([
                    'additional_discount_amount',
                    'diamond_discount',
                    'additional_diamond_discount',
                    'diamond_member_discount',
                    'diamond_amount',
                    'diamond_discount_amount',
                    'dst_amount',
                    'dst_npr',
                    'dst_discount',
                    'dst',
                    'diamond',
                  ]),
                  dstInr: p([
                    'diamond_discount_inr',
                    'additional_diamond_discount_inr',
                    'diamond_member_discount_inr',
                    'diamond_amount_inr',
                    'diamond_discount_amount_inr',
                    'dst_amount_inr',
                    'dst_inr',
                    'dst_discount_inr',
                    'dst_inr',
                    'diamond_inr',
                  ]),

                  subtotalInr: p(['gross_total_inr', 'subtotal_inr']) != 0
                      ? p(['gross_total_inr', 'subtotal_inr'])
                      : ((p([
                                      'gross_total',
                                      'subtotal_npr',
                                      'sub_total',
                                      'subtotal',
                                    ]) !=
                                    0
                                ? p([
                                    'gross_total',
                                    'subtotal_npr',
                                    'sub_total',
                                    'subtotal',
                                  ])
                                : (p(['price_npr', 'product_price']) +
                                      p([
                                        'service_fee',
                                        'service_charge_npr',
                                        'service_charge',
                                      ]) +
                                      p([
                                        'import_duty',
                                        'customs_npr',
                                        'customs',
                                        'import_tax',
                                      ]) +
                                      p(['vat', 'tax_npr', 'tax']))) /
                            orderRate),

                  trackingId:
                      e['tracking']?['shipping_label_number']?.toString() ??
                      e['tracking_number']?.toString() ??
                      e['tracking_id']?.toString() ??
                      e['tracking_no']?.toString() ??
                      e['tracking']?['number']?.toString() ??
                      e['meta']?['shipping_label_number']?.toString() ??
                      e['meta']?['tracking_number']?.toString() ??
                      e['meta']?['tracking_id']?.toString() ??
                      e['meta']?['tracking_no']?.toString() ??
                      e['shipping']?['shipping_label_number']?.toString() ??
                      e['shipping']?['tracking_number']?.toString() ??
                      e['shipping']?['tracking_id']?.toString() ??
                      e['shipping']?['tracking_no']?.toString() ??
                      e['delivery']?['shipping_label_number']?.toString() ??
                      e['delivery']?['tracking_number']?.toString() ??
                      e['delivery']?['tracking_id']?.toString() ??
                      e['delivery']?['tracking_no']?.toString(),
                  trackingLink:
                      e['tracking']?['link']?.toString() ??
                      e['tracking_link']?.toString() ??
                      e['meta']?['tracking_link']?.toString() ??
                      e['shipping']?['tracking_link']?.toString() ??
                      e['delivery']?['tracking_link']?.toString(),
                  shippingPartner:
                      e['shipping_partner']?.toString() ??
                      e['shipping_carrier']?.toString() ??
                      e['carrier']?.toString() ??
                      e['meta']?['shipping_partner']?.toString() ??
                      e['shipping']?['partner']?.toString(),
                  tracking:
                      ((e['status_history'] as List?) ??
                              (e['statusHistory'] as List?) ??
                              (e['history'] as List?) ??
                              (e['logs'] as List?) ??
                              (e['status_logs'] as List?) ??
                              (e['order_logs'] as List?) ??
                              (e['shipment_updates'] as List?) ??
                              (e['timeline'] as List?) ??
                              [])
                          .map((log) {
                            if (log is! Map) return null;
                            String rawDate =
                                log['created_at']?.toString() ??
                                log['date']?.toString() ??
                                log['updated_at']?.toString() ??
                                '';
                            String displayDate = rawDate;
                            try {
                              if (rawDate.isNotEmpty) {
                                DateTime dt = DateTime.parse(rawDate);
                                displayDate = intl.DateFormat(
                                  'MMM dd, yyyy EEEE',
                                ).format(dt);
                              }
                            } catch (_) {}

                            // NEW: resilient reason lookup, since the admin panel's
                            // cancellation reason could be saved under any of these
                            // key names depending on which flow wrote the log entry.
                            String? reason;
                            for (var key in [
                              'reason',
                              'cancellation_reason',
                              'cancel_reason',
                              'note',
                              'notes',
                              'remark',
                              'remarks',
                              'comment',
                              'description',
                            ]) {
                              final val = log[key];
                              if (val != null &&
                                  val.toString().trim().isNotEmpty) {
                                reason = val.toString().trim();
                                break;
                              }
                            }

                            return TrackingStep(
                              status:
                                  log['status_label']?.toString() ??
                                  log['label']?.toString() ??
                                  log['status']?.toString() ??
                                  'Update',
                              date: displayDate,
                              isCompleted: true,
                              reason: reason,
                            );
                          })
                          .whereType<TrackingStep>()
                          .toList(),
                  serviceChargePercent: p('service_fee_percent'),
                  importPercent: p('import_percent'),
                  vatPercent: p('vat_percent'),
                  weight: p(['chargeable_weight', 'weight']),
                  payable:
                      e['can_checkout'] ??
                      e['payable'] ??
                      (e['status_label']?.toString().toLowerCase().contains(
                            'quotation',
                          ) ??
                          false),
                  canCheckout: e['can_checkout'] ?? false,
                  hasAdvancePayment:
                      e['finance']?['has_advance_payment'] ??
                      e['has_advance_payment'] ??
                      e['is_paid'] ??
                      (p(['paid_amount', 'total_paid']) >=
                              p(['advance_payment', 'advance_npr']) &&
                          p(['advance_payment', 'advance_npr']) > 0),
                  importSubcategory: () {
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
                      final value =
                          e['finance']?[key] ??
                          e['breakdown']?[key] ??
                          e['costs']?[key] ??
                          e['meta']?[key] ??
                          e[key];
                      if (value != null) {
                        final str = value.toString().trim();
                        if (str.isNotEmpty) return str;
                      }
                    }
                    return null;
                  }(),
                  orderFlow:
                      (e['order_flow'] ??
                              e['flow'] ??
                              e['type'] ??
                              e['order_type'])
                          ?.toString(),
                  orderBy:
                      (e['order_by'] ??
                              e['orderBy'] ??
                              e['ordered_by'] ??
                              e['order_by_name'] ??
                              e['order_by_label'])
                          ?.toString(),
                  showFinanceSummary: e['show_finance_summary'] == null
                      ? true
                      : (e['show_finance_summary'] is bool
                            ? e['show_finance_summary'] as bool
                            : (e['show_finance_summary']
                                      ?.toString()
                                      .toLowerCase() ==
                                  'true')),
                  isPriceCalculationPending:
                      e['is_price_calculation_pending'] == true ||
                      (e['is_price_calculation_pending']
                              ?.toString()
                              .toLowerCase() ==
                          'true'),
                  showBreakdown: e['show_breakdown'] == null
                      ? true
                      : (e['show_breakdown'] == true ||
                          e['show_breakdown']?.toString().toLowerCase() ==
                              'true'),
                  canCancelFromApi: e['can_cancel'] is bool
                      ? e['can_cancel'] as bool
                      : null,
                );
              })
              .whereType<OrderModel>()
              .toList();

          if (!isLoadMore) {
            orders.assignAll(fetched);
          } else {
            orders.addAll(fetched);
          }
          completer.complete(true);
        },
        errorCallback: (err) {
          completer.complete(false);
        },
      ).execute();

      await completer.future;
    } catch (e) {
      debugPrint('Error fetching orders: $e');
    } finally {
      isLoading.value = false;
      isMoreLoading.value = false;
    }
  }

  Future<void> loadMoreOrders() async {
    if (currentPage.value < lastPage.value && !isMoreLoading.value) {
      isMoreLoading.value = true;
      currentPage.value++;
      await fetchOrders(showLoading: false, isLoadMore: true);
    }
  }

  Future<void> openWhatsAppHelp(OrderModel order) async {
    final message =
        "Hello Merowish Support,\nOrder Number: ${order.orderCode}\nOrder Date: ${order.orderDate}\nCurrent Status: ${order.statusLabel}\nProduct: ${order.items.join(', ')}${order.productLink != null && order.productLink!.isNotEmpty ? "\nProduct Link: ${order.productLink}" : ""}";

    final String phone = OrderUtils.getWhatsAppNumber();
    final url = "https://wa.me/$phone?text=${Uri.encodeComponent(message)}";
    final whatsappUrl =
        "whatsapp://send?phone=$phone&text=${Uri.encodeComponent(message)}";

    try {
      // Try HTTPS first as it's more universal
      bool launched = await launchUrl(
        Uri.parse(url),
        mode: LaunchMode.externalApplication,
      );

      if (!launched) {
        // Fallback to direct WhatsApp scheme
        await launchUrl(
          Uri.parse(whatsappUrl),
          mode: LaunchMode.externalApplication,
        );
      }
    } catch (e) {
      debugPrint('Error launching WhatsApp: $e');
      try {
        // Final fallback: platform default (browser or app)
        await launchUrl(Uri.parse(url), mode: LaunchMode.platformDefault);
      } catch (e2) {
        debugPrint('Final fallback failed: $e2');
      }
    }
  }

  Future<void> cancelOrder(int orderId) async {
    EasyLoading.show();
    await RESTExecutor(
      domain: 'orders',
      label: 'cancel',
      method: 'POST',
      identifiers: [orderId.toString()],
      successCallback: (_) {
        EasyLoading.showSuccess('Cancelled');
        final index = orders.indexWhere((o) => o.id == orderId);
        if (index != -1) {
          orders[index] = orders[index].copyWith(
            status: 'cancelled',
            statusLabel: 'Order Cancelled',
            payable: false,
            canCheckout: false,
          );
          orders.refresh();
        }
        fetchOrders(showLoading: false);
      },
      errorCallback: (_) => EasyLoading.showError('Failed'),
    ).execute();
  }

  Future<void> createSelfOrder({
    required String productLink,
    required String productName,
    required double priceInr,
    required int quantity,
    required String trackingNumber,
    required String sellerOrderNumber,
    required double weight,
    required String trackingLink,
    String? comment,
    required File proofImage,
  }) async {
    EasyLoading.show(status: 'Submitting...');
    try {
      final url = Uri.parse(
        'https://merowish.com.np/api/v1/me/orders/self-order',
      );
      var request = http.MultipartRequest('POST', url);

      final token = NetworkRequestMaker.authenticator?.getAccessToken();
      if (token != null) {
        request.headers['Authorization'] = 'Bearer $token';
      }
      request.headers['Accept'] = 'application/json';

      // Truncate product name to prevent DB overflow
      final String truncatedName = productName.length > 190
          ? '${productName.substring(0, 187)}...'
          : productName;

      request.fields['product_link'] = productLink;
      request.fields['product_name'] = truncatedName;
      request.fields['price_inr'] = priceInr.toString();
      request.fields['quantity'] = quantity.toString();
      request.fields['tracking_number'] = trackingNumber;
      request.fields['seller_order_number'] = sellerOrderNumber;
      request.fields['weight'] = weight.toString();
      request.fields['tracking_link'] = trackingLink;
      if (comment != null && comment.isNotEmpty) {
        request.fields['comment'] = comment;
      }

      final mimeType = lookupMimeType(proofImage.path);
      final contentType = mimeType != null
          ? MediaType.parse(mimeType)
          : MediaType('image', 'jpeg');

      request.files.add(
        await http.MultipartFile.fromPath(
          'proof_image',
          proofImage.path,
          contentType: contentType,
        ),
      );

      var response = await request.send();
      var responseBody = await response.stream.bytesToString();

      if (response.statusCode == 200 || response.statusCode == 201) {
        EasyLoading.showSuccess('Order submitted!');
        fetchOrders(showLoading: true);
        Get.back();
      } else {
        dynamic errorMsg = 'Failed to submit';
        try {
          final decoded = json.decode(responseBody);
          errorMsg = decoded['message'] ?? errorMsg;
        } catch (_) {}
        EasyLoading.showError(errorMsg.toString());
      }
    } catch (e) {
      EasyLoading.showError('Error: $e');
    }
  }

  Future<void> createBuyForMeOrder({
    required String productLink,
    required String productName,
    required double priceInr,
    required int quantity,
    required String comment,
  }) async {
    EasyLoading.show(status: 'Creating Order...');

    // Truncate product name to prevent DB overflow
    final String truncatedName = productName.length > 190
        ? '${productName.substring(0, 187)}...'
        : productName;

    await RESTExecutor(
      domain: 'orders',
      label: 'buy-for-me',
      method: 'POST',
      successCallback: (res) {
        EasyLoading.dismiss();
        Get.dialog(
          Dialog(
            backgroundColor: const Color(0xFF1E293B).withOpacity(0.95),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.green.withOpacity(0.1),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.check_circle_rounded,
                      color: Colors.green,
                      size: 48,
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'Order Created Successfully!',
                    textAlign: TextAlign.center,
                    style: header3.copyWith(color: Colors.white),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Final Quotation Pricing will be updated soon, You can check the details on Shipment Page.',
                    textAlign: TextAlign.center,
                    style: header7.copyWith(
                      color: Colors.white.withOpacity(0.6),
                      fontSize: 10,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );

        Future.delayed(const Duration(seconds: 3), () {
          if (Get.isDialogOpen ?? false) Get.back();
          Get.back(); // Close WebView after dialog dismisses
        });

        fetchOrders(showLoading: true);
        if (Get.isRegistered<CartController>()) {
          Get.find<CartController>().fetchCart(showLoading: false);
        }
      },
      errorCallback: (err) {
        final msg = err.error['message'] ?? 'Failed to create order';
        EasyLoading.showError(msg.toString());
      },
    ).execute(
      data: {
        'product_link': productLink,
        'product_name': truncatedName,
        'price_inr': priceInr,
        'quantity': quantity,
        'comment': comment,
      },
    );
  }
}
