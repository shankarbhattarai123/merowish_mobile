import 'package:get/get.dart';
import 'package:flutter_network_library/flutter_network_library.dart';

class CalculatorController extends GetxController {
  final RxBool isLoading = true.obs;
  final RxBool hasDiscount = false.obs;
  final RxList<CategoryModel> categories = <CategoryModel>[].obs;
  final Rx<SettingsModel> settings = SettingsModel().obs;
  final RxString referenceLink = 'https://customs.gov.np/'.obs;

  @override
  void onInit() {
    super.onInit();
    fetchConfig();
  }

  Future<void> fetchConfig() async {
    isLoading.value = true;
    await RESTExecutor(
      domain: 'calculator',
      label: 'config',
      method: 'GET',
      successCallback: (res) {
        final data = res.data is Map && res.data.containsKey('data')
            ? res.data['data']
            : res.data;
        if (data != null) {
          if (data['categories'] is List) {
            categories.value = (data['categories'] as List)
                .map((e) => CategoryModel.fromJson(e))
                .toList();
          }
          if (data['settings'] is Map) {
            settings.value = SettingsModel.fromJson(data['settings']);
          }
          if (data['reference_link'] != null) {
            referenceLink.value = data['reference_link'];
          }
        }
      },
    ).execute();
    isLoading.value = false;
  }
}

class CategoryModel {
  final int id;
  final String name;
  final List<SubcategoryModel> subcategories;

  CategoryModel({
    required this.id,
    required this.name,
    required this.subcategories,
  });

  factory CategoryModel.fromJson(Map<String, dynamic> json) => CategoryModel(
    id: json['id'] ?? 0,
    name: json['name'] ?? '',
    subcategories: (json['subcategories'] as List? ?? [])
        .map((e) => SubcategoryModel.fromJson(e))
        .toList(),
  );
}

class SubcategoryModel {
  final int id;
  final String name;
  final double exciseDuty;
  final double importDuty;
  final double vat;
  final double discountPercent;

  SubcategoryModel({
    required this.id,
    required this.name,
    required this.exciseDuty,
    required this.importDuty,
    required this.vat,
    this.discountPercent = 0.0,
  });

  factory SubcategoryModel.fromJson(Map<String, dynamic> json) =>
      SubcategoryModel(
        id: json['id'] ?? 0,
        name: json['name'] ?? '',
        exciseDuty: (json['excise_duty'] ?? 0).toDouble(),
        importDuty: (json['import_duty'] ?? 0).toDouble(),
        vat: (json['vat'] ?? 0).toDouble(),
        discountPercent: (json['discount_percent'] ?? json['discount'] ?? 0)
            .toDouble(),
      );
}

class SettingsModel {
  final double additionalWeightPrice;
  final double baseCost;
  final double codAdvancePercent;
  final bool dstEnabled;
  final double dstPercent;
  final double inrRate;
  final double serviceFeePercent;
  final double homeDeliveryPrice;
  final double standardHomeDeliveryPrice;

  SettingsModel({
    this.additionalWeightPrice = 90,
    this.baseCost = 250,
    this.codAdvancePercent = 0,
    this.dstEnabled = false,
    this.dstPercent = 0,
    this.inrRate = 1.6015,
    this.serviceFeePercent = 2,
    this.homeDeliveryPrice = 0,
    this.standardHomeDeliveryPrice = 110,
  });

  factory SettingsModel.fromJson(Map<String, dynamic> json) => SettingsModel(
    additionalWeightPrice: (json['additional_weight_price'] ?? 90).toDouble(),
    baseCost: (json['base_cost'] ?? 250).toDouble(),
    codAdvancePercent: (json['cod_advance_percent'] ?? 0).toDouble(),
    dstEnabled: json['dst_enabled'] == true ||
        json['dst_enabled'] == 1 ||
        json['dst_enabled'] == '1' ||
        json['dst_enabled'] == 'true',
    dstPercent: (json['dst_percent'] ?? 0).toDouble(),
    inrRate: (json['inr_rate'] ?? 1.6015).toDouble(),
    serviceFeePercent: (json['service_fee_percent'] ?? 2.0).toDouble(),
    homeDeliveryPrice: (json['home_delivery_price'] ?? 0).toDouble(),
    standardHomeDeliveryPrice: (json['standard_home_delivery_price'] ?? 110)
        .toDouble(),
  );
}
