import 'package:merowish/utils/styles.dart';
import 'package:merowish/core/common/widgets/search_selection_screen.dart';
import 'package:flutter/material.dart';
import 'package:merowish/widgets/custom_app_bar.dart';
import 'package:merowish/utils/theme_colors.dart';
import 'package:get/get.dart';
import 'package:skeletonizer/skeletonizer.dart';
import 'package:merowish/core/common/widgets/web_view_screen.dart';
import 'package:merowish/core/calculator/controller/calculator_controller.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:merowish/core/auth/controller/auth_controller.dart';

class CalculatorScreen extends StatefulWidget {
  const CalculatorScreen({super.key});

  @override
  State<CalculatorScreen> createState() => _CalculatorScreenState();
}

class _CalculatorScreenState extends State<CalculatorScreen> {
  final CalculatorController controller = Get.put(CalculatorController());
  final TextEditingController _priceController = TextEditingController();
  final TextEditingController _widthController = TextEditingController();
  final TextEditingController _heightController = TextEditingController();
  final TextEditingController _lengthController = TextEditingController();

  CategoryModel? _selectedCategory;
  SubcategoryModel? _selectedSubcategory;
  double _manualWeight = 0.5;

  double get _volumetricWeight {
    final w = double.tryParse(_widthController.text) ?? 0;
    final h = double.tryParse(_heightController.text) ?? 0;
    final l = double.tryParse(_lengthController.text) ?? 0;
    return (w * h * l) / 4000;
  }

  double get _effectiveWeight =>
      _manualWeight > _volumetricWeight ? _manualWeight : _volumetricWeight;

  void _onDimensionChanged() => setState(() {});

  @override
  void initState() {
    super.initState();
    _widthController.addListener(_onDimensionChanged);
    _heightController.addListener(_onDimensionChanged);
    _lengthController.addListener(_onDimensionChanged);
  }

  @override
  void dispose() {
    _widthController.removeListener(_onDimensionChanged);
    _heightController.removeListener(_onDimensionChanged);
    _lengthController.removeListener(_onDimensionChanged);
    _priceController.dispose();
    _widthController.dispose();
    _heightController.dispose();
    _lengthController.dispose();
    super.dispose();
  }

  void _incrementWeight() => setState(() => _manualWeight += 0.5);
  void _decrementWeight() {
    if (_manualWeight > 0.5) setState(() => _manualWeight -= 0.5);
  }

  void _showResult() {
    final double itemPrice = double.tryParse(_priceController.text) ?? 0;
    if (itemPrice == 0) {
      Get.snackbar(
        'Required',
        'Please enter an item price',
        backgroundColor: Colors.amber.withOpacity(0.1),
        snackPosition: SnackPosition.BOTTOM,
      );
      return;
    }

    if (_selectedSubcategory == null &&
        _selectedCategory != null &&
        _selectedCategory!.subcategories.isNotEmpty) {
      Get.snackbar(
        'Required',
        'Please select a subcategory',
        backgroundColor: Colors.amber.withOpacity(0.1),
        snackPosition: SnackPosition.BOTTOM,
      );
      return;
    }

    // Volumetric Weight Calculation
    final double width = double.tryParse(_widthController.text) ?? 0;
    final double height = double.tryParse(_heightController.text) ?? 0;
    final double length = double.tryParse(_lengthController.text) ?? 0;
    final double volumetricWeight = (width * height * length) / 4000;
    final double chargeableWeight = _effectiveWeight;

    // Calculation settings
    final settings = controller.settings.value;
    final double itemPriceNpr = double.parse(
      (itemPrice * settings.inrRate).toStringAsFixed(2),
    );

    // Tax calculations
    final double importDutyPercent = _selectedSubcategory?.importDuty ?? 0.0;
    final double exciseDutyPercent = _selectedSubcategory?.exciseDuty ?? 0.0;
    final double vatPercent = _selectedSubcategory?.vat ?? 0.0;

    final double importDuty = double.parse(
      (itemPriceNpr * (importDutyPercent / 100)).toStringAsFixed(2),
    );
    final double exciseDuty = double.parse(
      (itemPriceNpr * (exciseDutyPercent / 100)).toStringAsFixed(2),
    );
    final double serviceFee = double.parse(
      ((itemPriceNpr + importDuty + exciseDuty) *
              (settings.serviceFeePercent / 100))
          .toStringAsFixed(2),
    );
    final double vat = double.parse(
      ((itemPriceNpr + importDuty + exciseDuty + serviceFee) *
              (vatPercent / 100))
          .toStringAsFixed(2),
    );

    // Shipping calculation: base_cost + (weight - 0.5) * additional_weight_price
    double internationalShipping = settings.baseCost;
    if (chargeableWeight > 0.5) {
      internationalShipping +=
          (chargeableWeight - 0.5) * settings.additionalWeightPrice;
    }
    internationalShipping = double.parse(
      internationalShipping.toStringAsFixed(2),
    );

    final double homeDelivery = double.parse(
      settings.homeDeliveryPrice.toStringAsFixed(2),
    );

    final double total = double.parse(
      (itemPriceNpr +
              importDuty +
              exciseDuty +
              serviceFee +
              vat +
              internationalShipping +
              homeDelivery)
          .toStringAsFixed(2),
    );

    final double discountPercent = _selectedSubcategory?.discountPercent ?? 0.0;
    final double regularDiscount = double.parse(
      (itemPriceNpr * (discountPercent / 100)).toStringAsFixed(2),
    );

    // Diamond Member Discount (1% of Product Price)
    final bool isUserDiamond =
        Get.find<AuthController>().user.value?.membership?.toLowerCase() ==
        'diamond';

    final double diamondDiscount = double.parse(
      ((settings.dstEnabled || isUserDiamond)
              ? itemPriceNpr *
                    ((settings.dstPercent > 0 ? settings.dstPercent : 1.0) /
                        100)
              : 0.0)
          .toStringAsFixed(2),
    );

    // For the banner, we show the combined amount (matches Cart's 88.89)
    final double bannerDiscount = double.parse(
      (regularDiscount + diamondDiscount).toStringAsFixed(2),
    );

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _ResultBottomSheet(
        category: _selectedCategory?.name ?? '',
        subcategory: _selectedSubcategory?.name ?? '',
        weight: _manualWeight,
        volumetricWeight: volumetricWeight,
        chargeableWeight: chargeableWeight,
        itemPrice: itemPriceNpr,
        importDuty: importDuty,
        importDutyPercent: importDutyPercent,
        exciseDuty: exciseDuty,
        exciseDutyPercent: exciseDutyPercent,
        serviceFee: serviceFee,
        serviceFeePercent: settings.serviceFeePercent,
        vat: vat,
        vatPercent: vatPercent,
        shipping: internationalShipping,
        homeDelivery: homeDelivery,
        standardHomeDelivery: settings.standardHomeDeliveryPrice,
        total: total,
        discountPercent: discountPercent,
        discountAmount: regularDiscount,
        diamondDiscount: diamondDiscount,
        bannerDiscount: bannerDiscount,
        isUserDiamond: isUserDiamond,
        controller: controller,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final theme = Theme.of(context);
      final isDark = theme.brightness == Brightness.dark;

      if (controller.isLoading.value) {
        return const Scaffold(body: Center(child: CircularProgressIndicator()));
      }

      if (_selectedCategory == null && controller.categories.isNotEmpty) {
        _selectedCategory = controller.categories.first;
        if (_selectedCategory!.subcategories.isNotEmpty) {
          _selectedSubcategory = _selectedCategory!.subcategories.first;
        }
      }

      return Scaffold(
        backgroundColor: theme.scaffoldBackgroundColor,
        body: Column(
          children: [
            const CustomAppBar(),
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: Column(
                  children: [
                    const SizedBox(height: 20),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Container(
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.surface,
                          borderRadius: BorderRadius.circular(30),
                          boxShadow: [
                            BoxShadow(
                              color: ThemeColor.black.withOpacity(
                                isDark ? 0.2 : 0.04,
                              ),
                              blurRadius: 20,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Cost Calculator', style: header3),
                            const SizedBox(height: 8),
                            Text(
                              'Estimate your total landed cost including shipping, customs & taxes',
                              style: header6.copyWith(
                                color: ThemeColor.slate400,
                                height: 1.5,
                              ),
                            ),
                            const SizedBox(height: 32),
                            _buildCategoryDropdown(),
                            if (_selectedCategory != null &&
                                _selectedCategory!
                                    .subcategories
                                    .isNotEmpty) ...[
                              const SizedBox(height: 16),
                              _buildSubcategoryDropdown(),
                            ],
                            const SizedBox(height: 16),
                            _buildWeightPicker(context),
                            const SizedBox(height: 16),
                            _buildInputField(
                              context: context,
                              label: 'Price (INR)',
                              controller: _priceController,
                              prefix: '₹ ',
                              keyboardType: TextInputType.number,
                              placeholder: '1000',
                            ),
                            const SizedBox(height: 24),
                            Text('Dimensions (cm)', style: header5),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: _buildInputField(
                                    context: context,
                                    label: 'Width',
                                    controller: _widthController,
                                    placeholder: '0',
                                    isSmallLabel: true,
                                    keyboardType: TextInputType.number,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: _buildInputField(
                                    context: context,
                                    label: 'Height',
                                    controller: _heightController,
                                    placeholder: '0',
                                    isSmallLabel: true,
                                    keyboardType: TextInputType.number,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: _buildInputField(
                                    context: context,
                                    label: 'Length',
                                    controller: _lengthController,
                                    placeholder: '0',
                                    isSmallLabel: true,
                                    keyboardType: TextInputType.number,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 32),
                            _buildCalculateButton(),
                            const SizedBox(height: 24),
                            _buildReferenceLink(),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 120),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    });
  }

  Widget _buildCategoryDropdown() {
    return _buildLabelAndContainer(
      'Category',
      GestureDetector(
        onTap: () async {
          final selected = await Get.to(
            () => SearchSelectionScreen<CategoryModel>(
              title: 'Select Category',
              items: controller.categories,
              itemAsString: (c) => c.name,
              selectedItem: _selectedCategory,
            ),
          );
          if (selected != null) {
            setState(() {
              _selectedCategory = selected;
              if (selected.subcategories.isNotEmpty) {
                _selectedSubcategory = selected.subcategories.first;
              } else {
                _selectedSubcategory = null;
              }
            });
          }
        },
        behavior: HitTestBehavior.opaque,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(_selectedCategory?.name ?? 'Select', style: header5),
            ),
            const Icon(Icons.arrow_drop_down, color: ThemeColor.slate400),
          ],
        ),
      ),
    );
  }

  Widget _buildSubcategoryDropdown() {
    return _buildLabelAndContainer(
      'Subcategory',
      GestureDetector(
        onTap: () async {
          final selected = await Get.to(
            () => SearchSelectionScreen<SubcategoryModel>(
              title: 'Select Subcategory',
              items: _selectedCategory?.subcategories ?? [],
              itemAsString: (s) => s.name,
              selectedItem: _selectedSubcategory,
            ),
          );
          if (selected != null) {
            setState(() => _selectedSubcategory = selected);
          }
        },
        behavior: HitTestBehavior.opaque,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                _selectedSubcategory?.name ?? 'Select',
                style: header5,
              ),
            ),
            const Icon(Icons.arrow_drop_down, color: ThemeColor.slate400),
          ],
        ),
      ),
    );
  }

  Widget _buildLabelAndContainer(String label, Widget child) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: header5),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          decoration: BoxDecoration(
            color: isDark ? theme.scaffoldBackgroundColor : ThemeColor.slate50,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: theme.dividerColor),
          ),
          child: child,
        ),
      ],
    );
  }

  Widget _buildReferenceLink() {
    return Center(
      child: GestureDetector(
        onTap: () => Get.to(
          () => WebViewScreen(
            url: controller.referenceLink.value,
            title: 'Department of Customs',
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.description_outlined,
              size: 16,
              color: ThemeColor.indigo600,
            ),
            const SizedBox(width: 8),
            Text(
              'Further reference check, here',
              style: header5.copyWith(
                color: ThemeColor.indigo600,
                decoration: TextDecoration.underline,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCalculateButton() {
    return SizedBox(
      width: double.infinity,
      height: 60,
      child: ElevatedButton(
        onPressed: _showResult,
        style: ElevatedButton.styleFrom(
          backgroundColor: ThemeColor.indigo600,
          foregroundColor: ThemeColor.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.calculate_outlined,
              color: ThemeColor.white,
              size: 20,
            ),
            const SizedBox(width: 12),
            Text(
              'Calculate Total Price',
              style: header4.copyWith(color: ThemeColor.white),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInputField({
    required BuildContext context,
    required String label,
    required TextEditingController controller,
    String? prefix,
    TextInputType? keyboardType,
    String? placeholder,
    bool isSmallLabel = false,
  }) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: header5),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          keyboardType: keyboardType,
          style: header6.copyWith(color: theme.colorScheme.onSurface),
          decoration: InputDecoration(
            hintText: placeholder,
            hintStyle: header5.copyWith(color: ThemeColor.slate400),
            prefixIcon: prefix != null
                ? Container(
                    padding: const EdgeInsets.only(left: 16, right: 8),
                    child: Text(
                      prefix,
                      style: header6.copyWith(color: ThemeColor.slate400),
                    ),
                  )
                : null,
            prefixIconConstraints: const BoxConstraints(
              minWidth: 0,
              minHeight: 0,
            ),
            filled: true,
            fillColor: isDark
                ? theme.scaffoldBackgroundColor
                : ThemeColor.slate50,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 16,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(color: theme.dividerColor),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(color: theme.dividerColor),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(
                color: ThemeColor.indigo600,
                width: 1.5,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildWeightPicker(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Weight (kg)', style: header5),
        const SizedBox(height: 8),
        Container(
          height: 60,
          decoration: BoxDecoration(
            color: isDark ? theme.scaffoldBackgroundColor : ThemeColor.slate50,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: theme.dividerColor),
          ),
          child: Row(
            children: [
              IconButton(
                onPressed: _decrementWeight,
                icon: const Icon(Icons.remove, color: ThemeColor.indigo600),
              ),
              Expanded(
                child: Center(
                  child: Text(
                    _effectiveWeight.toStringAsFixed(
                      _volumetricWeight > _manualWeight ? 2 : 1,
                    ),
                    style: header5,
                  ),
                ),
              ),
              IconButton(
                onPressed: _incrementWeight,
                icon: const Icon(Icons.add, color: ThemeColor.indigo600),
              ),
            ],
          ),
        ),
        if (_volumetricWeight > _manualWeight)
          Padding(
            padding: const EdgeInsets.only(top: 4, left: 4),
            child: Text(
              '* Dimensional weight applied (${_volumetricWeight.toStringAsFixed(2)} kg)',
              style: header8.copyWith(color: ThemeColor.indigo600),
            ),
          ),
      ],
    );
  }
}

class _ResultBottomSheet extends StatelessWidget {
  final String category;
  final String subcategory;
  final double weight;
  final double volumetricWeight;
  final double chargeableWeight;
  final double itemPrice;
  final double importDuty;
  final double importDutyPercent;
  final double exciseDuty;
  final double exciseDutyPercent;
  final double serviceFee;
  final double serviceFeePercent;
  final double vat;
  final double vatPercent;
  final double shipping;
  final double homeDelivery;
  final double standardHomeDelivery;
  final double total;
  final double discountPercent;
  final double discountAmount;
  final double diamondDiscount;
  final double bannerDiscount;
  final bool isUserDiamond;
  final CalculatorController controller;

  const _ResultBottomSheet({
    required this.category,
    required this.subcategory,
    required this.weight,
    required this.volumetricWeight,
    required this.chargeableWeight,
    required this.itemPrice,
    required this.importDuty,
    required this.importDutyPercent,
    required this.exciseDuty,
    required this.exciseDutyPercent,
    required this.serviceFee,
    required this.serviceFeePercent,
    required this.vat,
    required this.vatPercent,
    required this.shipping,
    required this.homeDelivery,
    required this.standardHomeDelivery,
    required this.total,
    required this.discountPercent,
    required this.discountAmount,
    required this.diamondDiscount,
    required this.bannerDiscount,
    required this.isUserDiamond,
    required this.controller,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Obx(() {
      final isApplied = controller.hasDiscount.value;
      final activeDiscount = isApplied
          ? (discountAmount + diamondDiscount)
          : 0.0;
      final finalTotal = total - activeDiscount;

      return Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.9,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 24),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(40)),
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: 30),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Estimated Cost', style: header3),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                    style: IconButton.styleFrom(
                      backgroundColor: theme.scaffoldBackgroundColor,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              _buildRow(
                context,
                'Product Cost (NPR)',
                'NPR ${itemPrice.toStringAsFixed(2)}',
              ),
              _buildRow(
                context,
                'Import Duty',
                'NPR ${importDuty.toStringAsFixed(2)}',
                labelWidget: _buildImportDutyLabel(
                  context,
                  'Import Duty',
                  subcategory,
                  importPercent: importDutyPercent,
                ),
              ),
              if (exciseDutyPercent > 0)
                _buildRow(
                  context,
                  'Excise Duty (${exciseDutyPercent.toStringAsFixed(0)}%)',
                  'NPR ${exciseDuty.toStringAsFixed(2)}',
                ),
              _buildRow(
                context,
                'Service Fee (${serviceFeePercent.toStringAsFixed(0)}%)',
                'NPR ${serviceFee.toStringAsFixed(2)}',
              ),
              _buildRow(
                context,
                'VAT (${vatPercent.toStringAsFixed(0)}%)',
                'NPR ${vat.toStringAsFixed(2)}',
              ),
              _buildRow(
                context,
                'International Shipping',
                'NPR ${shipping.toStringAsFixed(2)}',
              ),
              _buildDeliveryRow(context),
              _buildRow(
                context,
                'Chargeable Weight',
                '${chargeableWeight.toStringAsFixed(2)} kg',
              ),
              if (bannerDiscount > 0) ...[
                const SizedBox(height: 16),
                _buildDiscountBanner(context, isDark, isApplied, bannerDiscount),
                if (isApplied) ...[
                  const SizedBox(height: 16),
                  if (diamondDiscount > 0)
                    _buildRow(
                      context,
                      'Diamond Member Discount (1%)',
                      '-NPR ${diamondDiscount.toStringAsFixed(2)}',
                    ),
                  if (discountAmount > 0)
                    _buildRow(
                      context,
                      'Promo Discount',
                      '-NPR ${discountAmount.toStringAsFixed(2)}',
                    ),
                ],
              ],
              const Divider(height: 32),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Total',
                    style: header3.copyWith(color: ThemeColor.indigo600),
                  ),
                  Text(
                    'NPR ${finalTotal.toStringAsFixed(2)}',
                    style: header3.copyWith(color: ThemeColor.indigo600),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              Center(
                child: GestureDetector(
                  onTap: () => Get.to(
                    () => WebViewScreen(
                      url: controller.referenceLink.value,
                      title: 'Department of Customs',
                    ),
                  ),
                  child: Text(
                    'Further reference check, here',
                    style: header6.copyWith(
                      color: ThemeColor.indigo600,
                      decoration: TextDecoration.underline,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    });
  }

  Widget _buildDiscountBanner(
    BuildContext context,
    bool isDark,
    bool isApplied,
    double discountValue,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF2D2E1A) : const Color(0xFFFFFBEB),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? const Color(0xFF45472A) : const Color(0xFFFEF3C7),
        ),
      ),
      child: Row(
        children: [
          const Icon(Icons.local_offer, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  isApplied ? 'Exclusive Discount Applied!' : 'Only For You',
                  style: header8.copyWith(
                    color: isDark
                        ? const Color(0xFFFDE68A)
                        : const Color(0xFFB45309),
                    fontWeight: isApplied ? FontWeight.bold : FontWeight.normal,
                  ),
                ),
                if (!isApplied)
                  Text(
                    'Discount NPR ${discountValue.toStringAsFixed(2)}',
                    style: header8.copyWith(
                      color: isDark
                          ? const Color(0xFFFDE68A)
                          : const Color(0xFFB45309),
                      fontWeight: FontWeight.bold,
                    ),
                  ),
              ],
            ),
          ),
          if (!isApplied)
            GestureDetector(
              onTap: () {
                controller.hasDiscount.value = true;
              },
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFF59E0B),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'Apply Now',
                  style: header7.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            )
          else
            GestureDetector(
              onTap: () {
                controller.hasDiscount.value = false;
              },
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: Colors.red.shade600,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'Remove',
                  style: header7.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildRow(
    BuildContext context,
    String label,
    String value, {
    Widget? labelWidget,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child:
                labelWidget ??
                Text(
                  label,
                  style: header6.copyWith(color: ThemeColor.slate500),
                ),
          ),
          Text(value, style: header6.copyWith(fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  Widget _buildDeliveryRow(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            'Home Delivery',
            style: header6.copyWith(color: ThemeColor.slate500),
          ),
          if (homeDelivery == 0)
            Row(
              children: [
                Text(
                  'NPR ${standardHomeDelivery.toStringAsFixed(0)}',
                  style: header6.copyWith(
                    color: ThemeColor.slate400,
                    decoration: TextDecoration.lineThrough,
                    decorationColor: ThemeColor.slate400,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  'Free',
                  style: header6.copyWith(
                    color: Colors.green,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            )
          else
            Text(
              'NPR ${homeDelivery.toStringAsFixed(2)}',
              style: header6.copyWith(fontWeight: FontWeight.bold),
            ),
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
}

class _PulseCircle extends StatefulWidget {
  @override
  _PulseCircleState createState() => _PulseCircleState();
}

class _PulseCircleState extends State<_PulseCircle>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 1),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Stack(
          alignment: Alignment.center,
          children: [
            Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(
                color: ThemeColor.success,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: ThemeColor.success.withOpacity(
                      0.7 * (1 - _controller.value),
                    ),
                    spreadRadius: 8 * _controller.value,
                  ),
                ],
              ),
            ),
            Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFF10B981),
                border: Border.all(color: Colors.white, width: 2),
              ),
            ),
          ],
        );
      },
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
