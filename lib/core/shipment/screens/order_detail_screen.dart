import 'package:flutter/material.dart';
import 'package:merowish/models/order_model.dart';
import 'package:merowish/utils/styles.dart';
import 'package:merowish/utils/theme_colors.dart';
import 'package:animate_do/animate_do.dart';
import 'package:cached_network_image/cached_network_image.dart';

class OrderDetailScreen extends StatelessWidget {
  final OrderModel order;
  const OrderDetailScreen({super.key, required this.order});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text('Shipment Detail', style: header4),
        centerTitle: true,
        backgroundColor: Colors.transparent,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Status Summary Card
            _buildStatusCard(isDark),
            const SizedBox(height: 24),

            // Tracking Timeline
            Text('Tracking History', style: header4.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            _buildTimeline(isDark),
            const SizedBox(height: 24),

            // Order Items
            Text('Items in this shipment', style: header4.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            _buildItemsList(isDark),
            const SizedBox(height: 24),

            // Price Details
            if (order.isPriceCalculationPending)
              _buildPendingPriceSummary(isDark)
            else
              _buildPriceSummary(isDark),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusCard(bool isDark) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [ThemeColor.indigo500, ThemeColor.primary],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: ThemeColor.indigo500.withOpacity(0.3),
            blurRadius: 15,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Order ID: #${order.orderCode}',
                    style: header6.copyWith(color: Colors.white70),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    order.status.toUpperCase(),
                    style: header2.copyWith(color: Colors.white, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(Icons.local_shipping_rounded, color: Colors.white, size: 30),
              ),
            ],
          ),
          const SizedBox(height: 20),
          const Divider(color: Colors.white24),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildInfoItem('Est. Delivery', order.estArrival ?? 'TBD'),
              _buildInfoItem('Tracking ID', order.trackingId ?? 'Generating...'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildInfoItem(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: header8.copyWith(color: Colors.white70)),
        const SizedBox(height: 4),
        Text(value, style: header6.copyWith(color: Colors.white, fontWeight: FontWeight.bold)),
      ],
    );
  }

  Widget _buildTimeline(bool isDark) {
    final steps = order.tracking.isEmpty 
      ? [
          TrackingStep(status: 'Order Placed', date: order.orderDate, isCompleted: true),
          TrackingStep(status: order.status, date: 'In progress', isCompleted: false),
        ] 
      : order.tracking;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? ThemeColor.slate800 : Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: isDark ? Colors.white12 : ThemeColor.slate100),
      ),
      child: ListView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: steps.length,
        itemBuilder: (context, index) {
          final step = steps[index];
          final isLast = index == steps.length - 1;
          return IntrinsicHeight(
            child: Row(
              children: [
                Column(
                  children: [
                    Container(
                      width: 20,
                      height: 20,
                      decoration: BoxDecoration(
                        color: step.isCompleted ? ThemeColor.primary : Colors.transparent,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: step.isCompleted ? ThemeColor.primary : ThemeColor.slate300,
                          width: 2,
                        ),
                      ),
                      child: step.isCompleted 
                        ? const Icon(Icons.check, size: 12, color: Colors.white)
                        : null,
                    ),
                    if (!isLast)
                      Expanded(
                        child: Container(
                          width: 2,
                          color: step.isCompleted ? ThemeColor.primary : ThemeColor.slate200,
                        ),
                      ),
                  ],
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          step.status,
                          style: header5.copyWith(
                            fontWeight: FontWeight.bold,
                            color: step.isCompleted ? (isDark ? Colors.white : ThemeColor.black) : ThemeColor.slate400,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          step.date,
                          style: header7.copyWith(color: ThemeColor.slate400),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildItemsList(bool isDark) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? ThemeColor.slate800 : Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: isDark ? Colors.white12 : ThemeColor.slate100),
      ),
      child: ListView.separated(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: order.items.length,
        separatorBuilder: (context, index) => const Divider(height: 24),
        itemBuilder: (context, index) {
          return Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: CachedNetworkImage(
                  imageUrl: order.thumbnailUrl,
                  width: 50,
                  height: 50,
                  fit: BoxFit.cover,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Text(
                  order.items[index],
                  style: header6.copyWith(fontWeight: FontWeight.w500),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildPendingPriceSummary(bool isDark) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? ThemeColor.slate800 : ThemeColor.slate50,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: const Color(0xFFFDE68A),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: const BoxDecoration(
              color: Color(0xFFFFEDD5),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.access_time_rounded,
              size: 20,
              color: Color(0xFFB45309),
            ),
          ),
          const SizedBox(width: 12),
          Text(
            'Price Calculation Pending',
            style: header5.copyWith(
              color: const Color(0xFFB45309),
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPriceSummary(bool isDark) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? ThemeColor.slate800 : ThemeColor.slate50,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        children: [
          _buildPriceRow('Total Amount', 'NPR ${order.totalNpr.toStringAsFixed(2)}', isDark),
          const SizedBox(height: 12),
          _buildPriceRow('Advance Paid', 'NPR ${order.advanceNpr.toStringAsFixed(2)}', isDark),
          const SizedBox(height: 12),
          const Divider(),
          const SizedBox(height: 12),
          _buildPriceRow(
            'Remaining (COD)', 
            'NPR ${order.dueCodNpr.toStringAsFixed(2)}', 
            isDark,
            isTotal: true,
          ),
        ],
      ),
    );
  }

  Widget _buildPriceRow(String label, String value, bool isDark, {bool isTotal = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: isTotal 
            ? header5.copyWith(fontWeight: FontWeight.bold)
            : header6.copyWith(color: ThemeColor.slate500),
        ),
        Text(
          value,
          style: isTotal 
            ? header4.copyWith(color: ThemeColor.primary, fontWeight: FontWeight.bold)
            : header6.copyWith(fontWeight: FontWeight.bold),
        ),
      ],
    );
  }
}
