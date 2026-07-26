import 'package:flutter/material.dart';
import 'package:flutter_network_library/flutter_network_library.dart';
import 'package:get/get.dart';

class MembershipController extends GetxController {
  final RxBool isLoading = false.obs;

  bool get hasActiveMembership =>
      currentMembership.isNotEmpty && currentMembership['status'] == 'ACTIVE';

  final RxMap<String, dynamic> summary = <String, dynamic>{}.obs;
  final RxMap<String, dynamic> paymentOptions = <String, dynamic>{}.obs;
  final RxMap<String, dynamic> planDetails = <String, dynamic>{}.obs;

  Future<void> fetchCheckoutSummary(String planId) async {
    isLoading.value = true;

    try {
      await RESTExecutor(
        domain: 'payment',
        label: 'v1.me.membership.plans.checkout',
        method: 'GET',
        identifiers: [planId],
        successCallback: (res) {
          final Map raw = res.data is Map ? res.data as Map : {};
          final Map data = raw.containsKey('data') && raw['data'] is Map
              ? raw['data'] as Map
              : raw;

          if (data.containsKey('payment_options')) {
            paymentOptions.value = Map<String, dynamic>.from(
              data['payment_options'] as Map,
            );
          }
          if (data.containsKey('summary')) {
            summary.value = Map<String, dynamic>.from(data['summary'] as Map);
          }
          if (data.containsKey('plan')) {
            planDetails.value = Map<String, dynamic>.from(data['plan'] as Map);
          }
        },
        errorCallback: (err) {
          final errData = err.error;
          final msg = (errData['message']?.toString() ?? errData.toString());
          Get.snackbar(
            'Error',
            msg,
            backgroundColor: Colors.red.withOpacity(0.1),
            colorText: Colors.red,
          );
        },
      ).execute();
    } finally {
      isLoading.value = false;
    }
  }

  final RxMap<String, dynamic> currentMembership = <String, dynamic>{}.obs;
  final RxMap<String, dynamic> membershipFlags = <String, dynamic>{}.obs;
  final RxList<dynamic> membershipPlans = <dynamic>[].obs;

  final RxBool isFetchingInfo = false.obs;
  
  final RxBool isFetchingWarehouse = false.obs;
  final RxMap<String, dynamic> warehouseAddress = <String, dynamic>{}.obs;
  final RxBool isWarehouseLocked = true.obs;
  final RxString warehouseMessage = ''.obs;
  final RxBool warehouseUpgradeRequired = true.obs;

  @override
  void onInit() {
    super.onInit();
    fetchMembershipInfo();
    fetchWarehouseAddress();
  }

  Future<void> fetchWarehouseAddress() async {
    isFetchingWarehouse.value = true;
    try {
      await RESTExecutor(
        domain: 'warehouse',
        label: 'v1.me.warehouse-address.show',
        method: 'GET',
        successCallback: (res) {
          final Map raw = res.data is Map ? res.data as Map : {};
          final Map data = raw.containsKey('data') && raw['data'] is Map
              ? raw['data'] as Map
              : raw;

          if (data.containsKey('address') && data['address'] is Map) {
            warehouseAddress.value = Map<String, dynamic>.from(
              data['address'] as Map,
            );
          } else {
            warehouseAddress.clear();
          }

          isWarehouseLocked.value = data['locked'] == true;
          warehouseMessage.value = data['message']?.toString() ?? '';
          warehouseUpgradeRequired.value = data['upgrade_required'] == true;
        },
        errorCallback: (err) {
          debugPrint('Failed to fetch warehouse address: ${err.error}');
        },
      ).execute();
    } finally {
      isFetchingWarehouse.value = false;
    }
  }

  Future<void> fetchMembershipInfo() async {
    isFetchingInfo.value = true;
    try {
      await RESTExecutor(
        domain: 'payment',
        label: 'v1.me.membership.show',
        method: 'GET',
        successCallback: (res) {
          final Map raw = res.data is Map ? res.data as Map : {};
          final Map data = raw.containsKey('data') && raw['data'] is Map
              ? raw['data'] as Map
              : raw;

          if (data.containsKey('current') && data['current'] is Map) {
            currentMembership.value = Map<String, dynamic>.from(
              data['current'] as Map,
            );
          }
          if (data.containsKey('flags') && data['flags'] is Map) {
            membershipFlags.value = Map<String, dynamic>.from(
              data['flags'] as Map,
            );
          }
          if (data.containsKey('plans') && data['plans'] is List) {
            membershipPlans.value = List<dynamic>.from(data['plans'] as List);
          }
        },
        errorCallback: (err) {
          debugPrint('Failed to fetch membership info: ${err.error}');
        },
      ).execute();
    } finally {
      isFetchingInfo.value = false;
    }
  }
}
