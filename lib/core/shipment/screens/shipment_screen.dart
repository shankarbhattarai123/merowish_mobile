import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:get/get.dart';

import 'package:merowish/core/shipment/controller/order_controller.dart';
import 'package:merowish/models/order_model.dart';
import 'package:merowish/utils/styles.dart';
import 'package:merowish/utils/theme_colors.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:merowish/core/common/widgets/web_view_screen.dart';
import 'package:merowish/core/payment/screens/payment_screen.dart';

class ShipmentScreen extends StatefulWidget {
  const ShipmentScreen({super.key});

  @override
  State<ShipmentScreen> createState() => _ShipmentScreenState();
}

class _ShipmentScreenState extends State<ShipmentScreen> {
  final OrderController controller = Get.put(OrderController());
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(() {
      if (_scrollController.position.pixels >=
          _scrollController.position.maxScrollExtent - 200) {
        controller.loadMoreOrders();
      }
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  String _formatPrice(double amount) {
    final format = NumberFormat.decimalPattern();
    format.minimumFractionDigits = 0;
    format.maximumFractionDigits = 2;
    return format.format(amount);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: Text(
          'My Shipments',
          style: header2.copyWith(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.white,
        centerTitle: true,
        elevation: 0.5,
      ),
      body: Column(
        children: [
          _buildSearchBar(),
          _buildFilterBar(),
          Expanded(
            child: Obx(() {
              final orders = controller.filteredOrders;
              return RefreshIndicator(
                onRefresh: () async {
                  await controller.fetchOrders(showLoading: false);
                },
                child: (controller.isLoading.value && orders.isEmpty)
                    ? ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        children: [
                          SizedBox(
                            height: MediaQuery.of(context).size.height * 0.3,
                          ),
                          const Center(child: CircularProgressIndicator()),
                        ],
                      )
                    : orders.isEmpty
                    ? _buildEmptyState()
                    : ListView.builder(
                        controller: _scrollController,
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 120),
                        itemCount:
                            orders.length +
                            (controller.isMoreLoading.value ? 1 : 0),
                        itemBuilder: (context, index) {
                          if (index == orders.length) {
                            return const Padding(
                              padding: EdgeInsets.symmetric(vertical: 24),
                              child: Center(child: CircularProgressIndicator()),
                            );
                          }
                          return _buildOrderCard(orders[index]);
                        },
                      ),
              );
            }),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      color: Colors.white,
      child: TextField(
        onChanged: (v) => controller.setSearch(v),
        decoration: InputDecoration(
          hintText: 'Search order number or item...',
          hintStyle: header7.copyWith(color: const Color(0xFF94A3B8)),
          prefixIcon: const Icon(
            FontAwesomeIcons.magnifyingGlass,
            size: 14,
            color: Color(0xFF94A3B8),
          ),
          filled: true,
          fillColor: const Color(0xFFF8FAFC),
          contentPadding: const EdgeInsets.symmetric(horizontal: 16),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(30),
            borderSide: BorderSide.none,
          ),
        ),
      ),
    );
  }

  Widget _buildFilterBar() {
    return Container(
      height: 60,
      padding: const EdgeInsets.symmetric(vertical: 10),
      color: Colors.white,
      child: Obx(() {
        final selected = controller.selectedFilter.value;
        final filters = [
          {'label': 'All', 'icon': FontAwesomeIcons.layerGroup},
          {'label': 'Order Created', 'icon': FontAwesomeIcons.fileLines},
          {
            'label': 'Quotation Received',
            'icon': FontAwesomeIcons.fileSignature,
          },
          {'label': 'Order Approved', 'icon': FontAwesomeIcons.circleCheck},
          {'label': 'Incoming Shipment', 'icon': FontAwesomeIcons.truckFast},
          {
            'label': 'Arrived at Nepal Warehouse',
            'icon': FontAwesomeIcons.warehouse,
          },
          {'label': 'Shipped', 'icon': FontAwesomeIcons.gaugeHigh},
          {'label': 'Delivered', 'icon': FontAwesomeIcons.boxOpen},
          {
            'label': 'Delivery Failed',
            'icon': FontAwesomeIcons.circleExclamation,
          },
          {'label': 'Order Cancelled', 'icon': FontAwesomeIcons.circleXmark},
        ];

        return ListView.builder(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          itemCount: filters.length,
          itemBuilder: (context, index) {
            final filter = filters[index];
            final label = filter['label'] as String;
            final isSelected = selected == label;

            return GestureDetector(
              onTap: () => controller.setFilter(label),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                margin: const EdgeInsets.only(right: 10),
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  color: isSelected
                      ? const Color(0xFF1E293B)
                      : const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Icon(
                      filter['icon'] as IconData,
                      size: 14,
                      color: isSelected
                          ? Colors.white
                          : const Color(0xFF64748B),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      label,
                      style: header7.copyWith(
                        color: isSelected
                            ? Colors.white
                            : const Color(0xFF334155),
                        fontWeight: isSelected
                            ? FontWeight.bold
                            : FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      }),
    );
  }

  Widget _buildOrderCard(OrderModel order) {
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: [
                // Left: Order ID + Order Type badge (Self Order, Buy For Me, Quick Order, etc.)
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          FontAwesomeIcons.hashtag,
                          size: 14,
                          color: Color(0xFF94A3B8),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          order.orderCode,
                          style: header5.copyWith(
                            fontWeight: FontWeight.bold,
                            color: const Color(0xFF1E293B),
                          ),
                        ),
                      ],
                    ),
                    _buildOrderTypeBadge(order),
                  ],
                ),
                // Right or Next Line: Status badge (never squeezed)
                _buildStatusBadge(order.statusLabel),
              ],
            ),
          ),

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 0),
            child: Wrap(
              spacing: 16,
              runSpacing: 4,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      FontAwesomeIcons.calendarDays,
                      size: 12,
                      color: Color(0xFF94A3B8),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Order date: ',
                      style: header7.copyWith(color: const Color(0xFF64748B)),
                    ),
                    Text(
                      order.orderDate,
                      style: header7.copyWith(
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF334155),
                      ),
                    ),
                  ],
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      FontAwesomeIcons.clock,
                      size: 12,
                      color: Color(0xFF94A3B8),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Est. arrival: ',
                      style: header7.copyWith(color: const Color(0xFF64748B)),
                    ),
                    Text(
                      order.estArrival ?? 'TBD',
                      style: header7.copyWith(
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF334155),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          GestureDetector(
            onTap: () async {
              if (order.productLink != null && order.productLink!.isNotEmpty) {
                String urlStr = order.productLink!.trim();
                if (!urlStr.startsWith('http')) {
                  urlStr = 'https://$urlStr';
                }
                Get.to(
                  () => WebViewScreen(
                    url: urlStr,
                    title: 'Order Item',
                    isGeneral: true,
                  ),
                );
              }
            },
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 20),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: CachedNetworkImage(
                      imageUrl: order.thumbnailUrl,
                      width: 60,
                      height: 60,
                      fit: BoxFit.cover,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${order.items.length} item(s)',
                          style: header6.copyWith(
                            fontWeight: FontWeight.bold,
                            color: const Color(0xFF1E293B),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          order.items.join(', '),
                          style: header7.copyWith(
                            color: const Color(0xFF64748B),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          if (order.isPriceCalculationPending)
            Container(
              decoration: const BoxDecoration(
                border: Border.symmetric(
                  horizontal: BorderSide(color: Color(0xFFF1F5F9)),
                ),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: const BoxDecoration(
                      color: Color(0xFFFFEDD5),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      FontAwesomeIcons.clock,
                      size: 14,
                      color: Color(0xFFB45309),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    'Price Calculation Pending',
                    style: header6.copyWith(
                      color: const Color(0xFFB45309),
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            )
          else
            Container(
              decoration: const BoxDecoration(
                border: Border.symmetric(
                  horizontal: BorderSide(color: Color(0xFFF1F5F9)),
                ),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              child: (order.advanceNpr <= 0 || !order.showFinanceSummary)
                  ? Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'DUE COD',
                          style: header7.copyWith(
                            color: const Color(0xFF64748B),
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          'NPR ${_formatPrice(order.dueCodNpr)}',
                          style: header5.copyWith(
                            color: const Color(0xFFB45309),
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    )
                  : Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _buildFinanceColumnItem(
                          'Total',
                          'NPR ${_formatPrice(order.totalNpr)}',
                          const Color(0xFF1E293B),
                        ),
                        _buildFinanceColumnItem(
                          'Advance (${(order.totalNpr > 0 ? (order.advanceNpr / order.totalNpr * 100).toStringAsFixed(0) : '0')}%) ${order.hasAdvancePayment ? "(Paid)" : ""}',
                          'NPR ${_formatPrice(order.advanceNpr)}',
                          const Color(0xFF2563EB),
                        ),
                        _buildFinanceColumnItem(
                          'Due COD (${(order.totalNpr > 0 ? (order.dueCodNpr / order.totalNpr * 100).toStringAsFixed(0) : '0')}%)',
                          'NPR ${_formatPrice(order.dueCodNpr)}',
                          const Color(0xFFB45309),
                        ),
                      ],
                    ),
            ),

          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _buildActionBtn(
                        'Track',
                        FontAwesomeIcons.locationDot,
                        const Color(0xFFF43F5E),
                        isGradient: true,
                        onTap: () => _trackingSheet(context, order),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildActionBtn(
                        'Help',
                        FontAwesomeIcons.whatsapp,
                        const Color(0xFF1E293B),
                        onTap: () => controller.openWhatsAppHelp(order),
                      ),
                    ),
                  ],
                ),
                Builder(
                  builder: (context) {
                    final statusNorm = order.statusLabel.toLowerCase().trim();
                    final rawStatusNorm = order.status.toLowerCase().trim();

                    final isCancelled = statusNorm.contains('cancel') ||
                        rawStatusNorm.contains('cancel');
                    final isDelivered = statusNorm.contains('delivered') ||
                        statusNorm == 'completed' ||
                        rawStatusNorm == 'delivered';
                    final isShipped = statusNorm.contains('shipped') ||
                        rawStatusNorm.contains('shipped');
                    final hasTrackingId = order.trackingId != null &&
                        order.trackingId!.trim().isNotEmpty;

                    final canCancelCalculated = !isCancelled &&
                        !isDelivered &&
                        !isShipped &&
                        !hasTrackingId &&
                        (statusNorm.contains('created') ||
                            statusNorm.contains('approved') ||
                            statusNorm.contains('quotation') ||
                            statusNorm.contains('incoming') ||
                            rawStatusNorm.contains('created') ||
                            rawStatusNorm.contains('approved') ||
                            rawStatusNorm.contains('quotation') ||
                            rawStatusNorm.contains('incoming'));
                    final canCancel = order.canCancelFromApi ?? canCancelCalculated;

                    if (order.isPriceCalculationPending) {
                      if (!isDelivered && !canCancel) {
                        return const SizedBox.shrink();
                      }
                      return Column(
                        children: [
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              if (isDelivered)
                                Expanded(
                                  child: _buildActionBtn(
                                    'Review',
                                    FontAwesomeIcons.star,
                                    Colors.orange,
                                  ),
                                )
                              else if (canCancel)
                                Expanded(
                                  child: _buildActionBtn(
                                    'Cancel',
                                    FontAwesomeIcons.circleXmark,
                                    const Color(0xFF475569),
                                    onTap: () => Get.dialog(
                                      _buildConfirmationDialog(
                                        title: 'Cancel Order',
                                        message:
                                            'Are you sure you want to cancel this order?',
                                        onConfirm: () =>
                                            controller.cancelOrder(order.id),
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ],
                      );
                    }

                    return Column(
                      children: [
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: _buildActionBtn(
                                'Show breakdown',
                                FontAwesomeIcons.listCheck,
                                const Color(0xFF475569),
                                onTap: () => _showBreakdownSheet(context, order),
                              ),
                            ),
                            if (isDelivered || canCancel) ...[
                              const SizedBox(width: 12),
                              if (isDelivered)
                                Expanded(
                                  child: _buildActionBtn(
                                    'Review',
                                    FontAwesomeIcons.star,
                                    Colors.orange,
                                  ),
                                )
                              else if (canCancel)
                                Expanded(
                                  child: _buildActionBtn(
                                    'Cancel',
                                    FontAwesomeIcons.circleXmark,
                                    const Color(0xFF475569),
                                    onTap: () => Get.dialog(
                                      _buildConfirmationDialog(
                                        title: 'Cancel Order',
                                        message:
                                            'Are you sure you want to cancel this order?',
                                        onConfirm: () =>
                                            controller.cancelOrder(order.id),
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ],
                        ),
                      ],
                    );
                  },
                ),
                if (order.payable && !order.hasAdvancePayment) ...[
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: _buildActionBtn(
                      'Pay now',
                      FontAwesomeIcons.creditCard,
                      const Color(0xFFF43F5E),
                      isGradient: true,
                      onTap: () => Get.to(
                        () => PaymentScreen(
                          amount: order.advanceNpr,
                          currency: 'NPR',
                          checkoutId: order.id.toString(),
                          orderId: order.id.toString(),
                          itemsTotal: order.subtotalNpr + order.shippingNpr,
                          discount: order.discountNpr + order.dstNpr,
                          deliveryCharge: 0.0,
                          netTotal: order.totalNpr,
                          advancePercent: (order.totalNpr > 0
                              ? (order.advanceNpr / order.totalNpr * 100)
                                    .round()
                              : 0),
                          items: [
                            PaymentItem(
                              name: order.items.join(', '),
                              imageUrl: order.thumbnailUrl,
                              quantity: 1,
                              weight: order.weight,
                              price: order.totalNpr,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFinanceColumnItem(String label, String value, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: header8.copyWith(
            color: const Color(0xFF94A3B8),
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: header6.copyWith(color: color, fontWeight: FontWeight.bold),
        ),
      ],
    );
  }

  Widget _buildOrderTypeBadge(OrderModel order) {
    final typeLabel = _getOrderTypeLabel(order);
    Color bgColor = const Color(0xFFEFF6FF);
    Color borderColor = const Color(0xFFDBEAFE);
    Color textColor = const Color(0xFF2563EB);

    final upper = typeLabel.toUpperCase();
    if (upper.contains('BUY FOR ME')) {
      bgColor = const Color(0xFFFFF7ED);
      borderColor = const Color(0xFFFFEDD5);
      textColor = const Color(0xFFEA580C);
    } else if (upper.contains('QUICK')) {
      bgColor = const Color(0xFFF3E8FF);
      borderColor = const Color(0xFFE9D5FF);
      textColor = const Color(0xFF7E22CE);
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: borderColor),
      ),
      child: Text(
        typeLabel,
        style: header8.copyWith(
          color: textColor,
          fontWeight: FontWeight.bold,
          fontSize: 9,
        ),
      ),
    );
  }

  String _getOrderTypeLabel(OrderModel order) {
    final raw = (order.orderBy != null && order.orderBy!.trim().isNotEmpty)
        ? order.orderBy!.trim()
        : (order.orderFlow != null && order.orderFlow!.trim().isNotEmpty)
        ? order.orderFlow!.trim()
        : '';

    if (raw.isEmpty) return 'Buy For Me';

    final upper = raw.toUpperCase();
    if (upper == 'SELF' || upper == 'SELF_ORDER' || upper == 'SELF ORDER') {
      return 'Self Order';
    }
    if (upper == 'BUY_FOR_ME' || upper == 'BUY FOR ME' || upper == 'CUSTOM') {
      return 'Buy For Me';
    }
    if (upper == 'QUICK' || upper == 'QUICK_ORDER' || upper == 'QUICK ORDER') {
      return 'Quick Order';
    }

    return raw
        .replaceAll('_', ' ')
        .toLowerCase()
        .split(' ')
        .map(
          (w) => w.isNotEmpty ? '${w[0].toUpperCase()}${w.substring(1)}' : '',
        )
        .join(' ');
  }

  Widget _buildStatusBadge(String status) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFFEFF6FF),
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: const Color(0xFFDBEAFE)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const Icon(
            FontAwesomeIcons.fileLines,
            size: 9,
            color: Color(0xFF2563EB),
          ),
          const SizedBox(width: 4),
          Text(
            status,
            style: header8.copyWith(
              color: const Color(0xFF2563EB),
              fontWeight: FontWeight.bold,
              fontSize: 9,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionBtn(
    String label,
    IconData icon,
    Color color, {
    bool isGradient = false,
    VoidCallback? onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 44,
        decoration: BoxDecoration(
          color: isGradient ? null : const Color(0xFFF1F5F9),
          gradient: isGradient
              ? const LinearGradient(
                  colors: [Color(0xFFF43F5E), Color(0xFFA855F7)],
                )
              : null,
          borderRadius: BorderRadius.circular(30),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 12,
              color: isGradient ? Colors.white : const Color(0xFF475569),
            ),
            const SizedBox(width: 8),
            Text(
              label,
              style: header8.copyWith(
                color: isGradient ? Colors.white : const Color(0xFF475569),
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showBreakdownSheet(BuildContext context, OrderModel order) {
    Get.bottomSheet(
      Obx(() {
        final isNpr = controller.isNpr.value;
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          const Icon(
                            FontAwesomeIcons.fileInvoiceDollar,
                            size: 16,
                            color: Color(0xFF1E293B),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Cost Breakdown',
                            style: header5.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                    _buildCurrencySwitcher(),
                    const SizedBox(width: 8),
                    GestureDetector(
                      onTap: () => Get.back(),
                      child: Container(
                        padding: const EdgeInsets.all(6),
                        decoration: const BoxDecoration(
                          color: Color(0xFFF1F5F9),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.close,
                          size: 18,
                          color: Color(0xFF475569),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                _buildBreakdownRow(
                  'Item Total (INR)',
                  order.productPriceInr,
                  prefix: '₹',
                ),
                _buildBreakdownRow(
                  'NPR Equivalent',
                  order.productPriceNpr,
                  prefix: 'रु ',
                ),
                if (isNpr ? order.customsNpr > 0 : order.customsInr > 0)
                  _buildBreakdownRow(
                    'Import Duty',
                    isNpr ? order.customsNpr : order.customsInr,
                    prefix: isNpr ? 'रु ' : '₹',
                    labelWidget: _buildImportDutyLabel(
                      context,
                      'Import Duty',
                      order.importSubcategory,
                      importPercent: order.importPercent,
                    ),
                  ),
                if (isNpr
                    ? order.serviceChargeNpr > 0
                    : order.serviceChargeInr > 0)
                  _buildBreakdownRow(
                    'Service Charge (${order.serviceChargePercent.toStringAsFixed(0)}%)',
                    isNpr ? order.serviceChargeNpr : order.serviceChargeInr,
                    prefix: isNpr ? 'रु ' : '₹',
                  ),
                if (isNpr ? order.discountNpr != 0 : order.discountInr != 0)
                  _buildBreakdownRow(
                    'Only For You',
                    isNpr ? order.discountNpr.abs() : order.discountInr.abs(),
                    prefix: isNpr ? '- रु ' : '- ₹',
                  ),
                if (isNpr ? order.dstNpr != 0 : order.dstInr != 0)
                  _buildBreakdownRow(
                    'Additional Diamond Discount',
                    isNpr ? order.dstNpr.abs() : order.dstInr.abs(),
                    prefix: isNpr ? '- रु ' : '- ₹',
                  ),
                if (isNpr ? order.taxNpr > 0 : order.taxInr > 0)
                  _buildBreakdownRow(
                    'VAT (${order.vatPercent.toStringAsFixed(0)}%)',
                    isNpr ? order.taxNpr : order.taxInr,
                    prefix: isNpr ? 'रु ' : '₹',
                  ),
                const SizedBox(height: 8),
                const Divider(height: 1, color: Color(0xFFF1F5F9)),
                const SizedBox(height: 12),
                _buildBreakdownRow(
                  'Subtotal',
                  isNpr
                      ? (order.totalNpr - order.shippingNpr)
                      : (order.totalInr - order.shippingInr),
                  prefix: isNpr ? 'रु ' : '₹',
                  isBold: true,
                ),
                if (isNpr ? order.shippingNpr > 0 : order.shippingInr > 0)
                  _buildBreakdownRow(
                    'Shipping(${order.weight.toString() == order.weight.toInt().toString() ? order.weight.toInt().toString() : order.weight.toString()}kg)',
                    isNpr ? order.shippingNpr : order.shippingInr,
                    prefix: isNpr ? 'रु ' : '₹',
                  ),

                const Divider(
                  height: 32,
                  color: Color(0xFFE2E8F0),
                  thickness: 1.5,
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Total Payable',
                      style: header4.copyWith(fontWeight: FontWeight.bold),
                    ),
                    Text(
                      '${isNpr ? 'रु ' : '₹'} ${_formatPrice(isNpr ? order.totalNpr : order.totalInr)}',
                      style: header4.copyWith(
                        fontWeight: FontWeight.bold,
                        color: const Color(0xFF1E293B),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        );
      }),
      isScrollControlled: true,
    );
  }

  Widget _buildCurrencySwitcher() {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _switcherPill('INR', !controller.isNpr.value),
          _switcherPill('NPR', controller.isNpr.value),
        ],
      ),
    );
  }

  Widget _switcherPill(String label, bool isActive) {
    return GestureDetector(
      onTap: () => controller.toggleCurrency(),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: isActive ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(15),
          boxShadow: isActive
              ? [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 4,
                  ),
                ]
              : [],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.network(
              label == 'INR'
                  ? 'https://flagpedia.net/data/flags/mini/in.png'
                  : 'https://flagpedia.net/data/flags/mini/np.png',
              width: 14,
            ),
            const SizedBox(width: 4),
            Text(
              label,
              style: header8.copyWith(
                fontWeight: FontWeight.bold,
                fontSize: 10,
                color: isActive
                    ? const Color(0xFF1E293B)
                    : const Color(0xFF64748B),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBreakdownRow(
    String label,
    double amount, {
    Widget? labelWidget,
    String prefix = 'NPR',
    bool isBold = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child:
                    labelWidget ??
                    Text(
                      label,
                      style: header6.copyWith(
                        color: isBold
                            ? const Color(0xFF1E293B)
                            : const Color(0xFF475569),
                        fontWeight: isBold
                            ? FontWeight.bold
                            : FontWeight.normal,
                      ),
                    ),
              ),
              Text(
                '$prefix ${_formatPrice(amount)}',
                style: header6.copyWith(
                  fontWeight: isBold ? FontWeight.bold : FontWeight.w600,
                  color: const Color(0xFF1E293B),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          const Divider(height: 1, color: Color(0xFFF1F5F9), thickness: 1),
        ],
      ),
    );
  }

  Widget _buildImportDutyLabel(
    BuildContext context,
    String label,
    String? subcategory, {
    double importPercent = 0,
  }) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(
          label,
          style: header6.copyWith(
            color: const Color(0xFF475569),
            fontWeight: FontWeight.normal,
          ),
        ),
        const SizedBox(width: 4),
        _ImportDutyInfoIcon(
          subcategory: subcategory,
          importPercent: importPercent,
          hasInfo: true,
        ),
      ],
    );
  }

  void _trackingSheet(BuildContext context, OrderModel order) {
    final currencySymbol = controller.isNpr.value ? 'रु' : '₹';

    // 2. Generate the tracking steps based on current statusLabel
    List<TrackingStep> trackingToDisplay = [];

    if (order.tracking.isNotEmpty) {
      trackingToDisplay = List<TrackingStep>.from(order.tracking);
    } else {
      trackingToDisplay.add(
        TrackingStep(
          status: 'Order Created',
          date: order.orderDate,
          isCompleted: true,
        ),
      );
    }

    // Ensure the order's current statusLabel (e.g. 'Arrived at India Warehouse')
    // is present as the latest step in trackingToDisplay if missing.
    final currentStatusLabel = order.statusLabel.trim();
    if (currentStatusLabel.isNotEmpty &&
        currentStatusLabel.toLowerCase() != 'unknown') {
      final hasCurrentStatus = trackingToDisplay.any(
        (step) =>
            step.status.trim().toLowerCase() ==
            currentStatusLabel.toLowerCase(),
      );

      if (!hasCurrentStatus) {
        trackingToDisplay.add(
          TrackingStep(
            status: currentStatusLabel,
            date: (order.subtitle != null && order.subtitle!.trim().isNotEmpty)
                ? order.subtitle!
                : order.orderDate,
            isCompleted: true,
          ),
        );
      }
    }

    Get.bottomSheet(
      ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.9,
        ),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        const Icon(FontAwesomeIcons.truckFast, size: 18),
                        const SizedBox(width: 12),
                        Text(
                          'Tracking Timeline',
                          style: header4.copyWith(fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                    const CloseButton(),
                  ],
                ),
                const SizedBox(height: 24),

                // Info Card
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            FontAwesomeIcons.hashtag,
                            size: 16,
                            color: Color(0xFF94A3B8),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            order.orderCode,
                            style: header4.copyWith(
                              fontWeight: FontWeight.bold,
                              fontSize: 18,
                              color: const Color(0xFF1E293B),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      _buildStatusBadge(order.statusLabel),
                      const SizedBox(height: 12),
                      Text(
                        'Items: ${order.items.join(", ")}',
                        style: header6.copyWith(color: const Color(0xFF475569)),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 16),
                      Builder(
                        builder: (context) {
                          final isNpr = controller.isNpr.value;
                          final double orderRate =
                              (order.totalNpr > 0 && order.totalInr > 0)
                              ? (order.totalNpr / order.totalInr)
                              : 1.6;
                          final advanceVal = isNpr
                              ? order.advanceNpr
                              : (order.advanceNpr / orderRate);
                          final dueCodVal = isNpr
                              ? order.dueCodNpr
                              : (order.dueCodNpr / orderRate);
                          final totalVal = isNpr
                              ? order.totalNpr
                              : order.totalInr;

                          return Wrap(
                            spacing: 16,
                            runSpacing: 8,
                            children: [
                              if (!order.showFinanceSummary)
                                _buildTrackFinanceRich(
                                  'Due COD',
                                  dueCodVal,
                                  const Color(0xFFB45309),
                                  currencySymbol,
                                )
                              else ...[
                                _buildTrackFinanceRich(
                                  'Advance',
                                  advanceVal,
                                  const Color(0xFF2563EB),
                                  currencySymbol,
                                ),
                                _buildTrackFinanceRich(
                                  'Due COD',
                                  dueCodVal,
                                  const Color(0xFFB45309),
                                  currencySymbol,
                                ),
                                _buildTrackFinanceRich(
                                  'Total',
                                  totalVal,
                                  const Color(0xFF1E293B),
                                  currencySymbol,
                                ),
                              ],
                            ],
                          );
                        },
                      ),
                      if (order.estArrival != null ||
                          order.trackingId != null) ...[
                        const SizedBox(height: 20),
                        const Divider(height: 1, color: Color(0xFFE2E8F0)),
                        const SizedBox(height: 20),
                        if (order.estArrival != null)
                          _buildInfoRow(
                            FontAwesomeIcons.calendarDay,
                            'Est. arrival',
                            order.estArrival!,
                          ),
                        if (order.trackingId != null &&
                            order.trackingId!.isNotEmpty) ...[
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              const Icon(
                                FontAwesomeIcons.barcode,
                                size: 14,
                                color: Color(0xFF64748B),
                              ),
                              const SizedBox(width: 12),
                              Text(
                                'Tracking ID: ',
                                style: header6.copyWith(
                                  color: const Color(0xFF64748B),
                                ),
                              ),
                              Expanded(
                                child: GestureDetector(
                                  onTap: () async {
                                    if (order.trackingLink != null &&
                                        order.trackingLink!.isNotEmpty) {
                                      final uri = Uri.tryParse(
                                        order.trackingLink!,
                                      );
                                      if (uri != null &&
                                          await canLaunchUrl(uri)) {
                                        await launchUrl(
                                          uri,
                                          mode: LaunchMode.externalApplication,
                                        );
                                      }
                                    }
                                  },
                                  child: Text(
                                    order.trackingId!,
                                    style: header6.copyWith(
                                      color:
                                          (order.trackingLink != null &&
                                              order.trackingLink!.isNotEmpty)
                                          ? const Color(0xFF2563EB)
                                          : const Color(0xFF1E293B),
                                      fontWeight: FontWeight.bold,
                                      decoration:
                                          (order.trackingLink != null &&
                                              order.trackingLink!.isNotEmpty)
                                          ? TextDecoration.underline
                                          : TextDecoration.none,
                                      decorationColor: const Color(0xFF2563EB),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 32),

                Row(
                  children: [
                    const Icon(FontAwesomeIcons.clockRotateLeft, size: 16),
                    const SizedBox(width: 12),
                    Text(
                      'Shipment updates',
                      style: header5.copyWith(fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                ...List.generate(trackingToDisplay.length, (index) {
                  final step = trackingToDisplay[index];
                  final bool isLastStep = index == trackingToDisplay.length - 1;

                  final String orderStatusNorm = order.statusLabel
                      .toLowerCase()
                      .trim();
                  final int currentIndex = trackingToDisplay.indexWhere(
                    (s) => s.status.toLowerCase().trim() == orderStatusNorm,
                  );
                  final bool isCurrentStep = currentIndex >= 0
                      ? index == currentIndex
                      : isLastStep;

                  return IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Column(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: isCurrentStep
                                    ? const Color(0xFFDCFCE7)
                                    : const Color(0xFFEFF6FF),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                _getStatusIcon(step.status),
                                size: 14,
                                color: isCurrentStep
                                    ? const Color(0xFF15803D)
                                    : const Color(0xFF2563EB),
                              ),
                            ),
                            if (!isLastStep)
                              Expanded(
                                child: Container(
                                  width: 2,
                                  color: const Color(0xFFE2E8F0),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Text(
                                    step.status,
                                    style: header5.copyWith(
                                      fontWeight: FontWeight.bold,
                                      color: const Color(0xFF1E293B),
                                    ),
                                  ),
                                  if (isCurrentStep) ...[
                                    const SizedBox(width: 8),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFDCFCE7),
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: const Text(
                                        'current',
                                        style: TextStyle(
                                          color: Color(0xFF15803D),
                                          fontSize: 11,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              if (step.date.isNotEmpty)
                                Padding(
                                  padding: EdgeInsets.only(
                                    top: 4,
                                    bottom: (step.reason?.isNotEmpty ?? false)
                                        ? 6
                                        : 20,
                                  ),
                                  child: Text(
                                    step.date,
                                    style: header7.copyWith(
                                      color: const Color(0xFF64748B),
                                    ),
                                  ),
                                )
                              else
                                const SizedBox(height: 24),
                              if (step.reason != null &&
                                  step.reason!.isNotEmpty)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 20),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 8,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFFEF2F2),
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(
                                        color: const Color(0xFFFECACA),
                                      ),
                                    ),
                                    child: Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        const Icon(
                                          FontAwesomeIcons.circleInfo,
                                          size: 12,
                                          color: Color(0xFFB91C1C),
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            step.reason!,
                                            style: header7.copyWith(
                                              color: const Color(0xFFB91C1C),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                }),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
      isScrollControlled: true,
    );
  }

  IconData _getStatusIcon(String status) {
    status = status.toLowerCase();
    if (status.contains('created')) return FontAwesomeIcons.fileLines;
    if (status.contains('approved')) return FontAwesomeIcons.circleCheck;
    if (status.contains('incoming')) return FontAwesomeIcons.truckFast;
    if (status.contains('warehouse') || status.contains('arrived'))
      return FontAwesomeIcons.warehouse;
    if (status.contains('cleared') || status.contains('custom'))
      return FontAwesomeIcons.passport;
    if (status.contains('shipped')) return FontAwesomeIcons.truckMoving;
    if (status.contains('delivery')) return FontAwesomeIcons.motorcycle;
    if (status.contains('delivered')) return FontAwesomeIcons.boxOpen;
    if (status.contains('failed')) return FontAwesomeIcons.circleExclamation;
    if (status.contains('cancel')) return FontAwesomeIcons.circleXmark;
    return FontAwesomeIcons.clock;
  }

  Widget _buildTrackFinanceRich(
    String label,
    double amount,
    Color color,
    String symbol,
  ) {
    return RichText(
      text: TextSpan(
        style: header6.copyWith(color: color),
        children: [
          TextSpan(
            text: '$label: ',
            style: TextStyle(
              fontWeight: color == const Color(0xFF1E293B)
                  ? FontWeight.bold
                  : FontWeight.normal,
            ),
          ),
          TextSpan(
            text: '$symbol ${_formatPrice(amount)}',
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        SizedBox(height: MediaQuery.of(context).size.height * 0.25),
        Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                FontAwesomeIcons.boxOpen,
                size: 60,
                color: Color(0xFFE2E8F0),
              ),
              const SizedBox(height: 16),
              Text(
                'No orders found',
                style: header4.copyWith(color: const Color(0xFF64748B)),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildConfirmationDialog({
    required String title,
    required String message,
    required VoidCallback onConfirm,
  }) {
    return Dialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.warning_amber_rounded,
              color: Colors.red,
              size: 50,
            ),
            const SizedBox(height: 16),
            Text(title, style: header3),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: header7.copyWith(color: const Color(0xFF64748B)),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Get.back(),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      side: const BorderSide(color: Color(0xFFE2E8F0)),
                    ),
                    child: Text(
                      'No, keep it',
                      style: header7.copyWith(color: const Color(0xFF64748B)),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      Get.back();
                      onConfirm();
                    },
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      backgroundColor: Colors.red,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      elevation: 0,
                    ),
                    child: Text(
                      'Yes, Cancel',
                      style: header7.copyWith(color: Colors.white),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, size: 14, color: const Color(0xFF64748B)),
        const SizedBox(width: 12),
        Text(
          '$label: ',
          style: header6.copyWith(color: const Color(0xFF64748B)),
        ),
        Expanded(
          child: Text(
            value,
            style: header6.copyWith(
              color: const Color(0xFF1E293B),
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ],
    );
  }
}

/// A self-contained info icon that shows a dark styled tooltip bubble
/// with the subcategory name and import duty percentage on tap.
class _ImportDutyInfoIcon extends StatefulWidget {
  final String? subcategory;
  final double importPercent;
  final bool hasInfo;

  const _ImportDutyInfoIcon({
    this.subcategory,
    this.importPercent = 0,
    this.hasInfo = false,
  });

  @override
  State<_ImportDutyInfoIcon> createState() => _ImportDutyInfoIconState();
}

class _ImportDutyInfoIconState extends State<_ImportDutyInfoIcon>
    with SingleTickerProviderStateMixin {
  OverlayEntry? _overlayEntry;
  final GlobalKey _iconKey = GlobalKey();
  late AnimationController _animCtrl;
  late Animation<double> _fadeAnim;

  @override
  void initState() {
    super.initState();
    _animCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 180),
    );
    _fadeAnim = CurvedAnimation(parent: _animCtrl, curve: Curves.easeOut);
  }

  @override
  void dispose() {
    _removeOverlay();
    _animCtrl.dispose();
    super.dispose();
  }

  void _removeOverlay() {
    _overlayEntry?.remove();
    _overlayEntry = null;
  }

  void _toggleTooltip() {
    if (_overlayEntry != null) {
      _animCtrl.reverse().then((_) => _removeOverlay());
      return;
    }

    final renderBox = _iconKey.currentContext?.findRenderObject() as RenderBox?;
    if (renderBox == null) return;

    final offset = renderBox.localToGlobal(Offset.zero);
    final size = renderBox.size;

    final subcategory = widget.subcategory ?? '';
    final percent = widget.importPercent;
    final tooltipLine = subcategory.isNotEmpty
        ? (percent > 0
              ? '$subcategory - Import Duty ${percent.toStringAsFixed(0)}%'
              : subcategory)
        : 'Import Duty ${percent.toStringAsFixed(0)}%';

    final screenWidth = MediaQuery.of(context).size.width;
    double leftPosition =
        offset.dx -
        110 +
        size.width / 2; // Center horizontally assuming tooltip width is 220
    if (leftPosition < 10) {
      leftPosition = 10;
    } else if (leftPosition + 220 > screenWidth - 10) {
      leftPosition = screenWidth - 220 - 10;
    }

    final iconCenterX = offset.dx + size.width / 2;
    final arrowLeft =
        iconCenterX - leftPosition - 4; // 4 is half of arrow width

    _overlayEntry = OverlayEntry(
      builder: (ctx) => Stack(
        children: [
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.translucent,
              onTap: () {
                _animCtrl.reverse().then((_) => _removeOverlay());
              },
            ),
          ),
          Positioned(
            top: offset.dy - 72,
            left: leftPosition,
            child: FadeTransition(
              opacity: _fadeAnim,
              child: Material(
                color: Colors.transparent,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      constraints: const BoxConstraints(maxWidth: 220),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF1E293B),
                        borderRadius: BorderRadius.circular(10),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.25),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text(
                            'Sub-category',
                            style: TextStyle(
                              color: Color(0xFF94A3B8),
                              fontSize: 10,
                              fontWeight: FontWeight.w500,
                              letterSpacing: 0.4,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            tooltipLine,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Positioned(
                      bottom: -4,
                      left: arrowLeft,
                      child: Transform.rotate(
                        angle: 3.14159 / 4,
                        child: Container(
                          width: 8,
                          height: 8,
                          color: const Color(0xFF1E293B),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );

    Overlay.of(context).insert(_overlayEntry!);
    _animCtrl.forward();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      key: _iconKey,
      onTap: _toggleTooltip,
      child: const Icon(
        Icons.info_outline_rounded,
        size: 17,
        color: Color(0xFF94A3B8),
      ),
    );
  }
}
