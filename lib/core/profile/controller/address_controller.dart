import 'dart:async';
import 'package:get/get.dart';
import 'package:flutter_network_library/flutter_network_library.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import '../../../models/address_model.dart';

class AddressController extends GetxController {
  final RxBool isLoading = true.obs;
  final RxList<AddressModel> addresses = <AddressModel>[].obs;
  int? lastLoadedRegionId;

  @override
  void onInit() {
    super.onInit();
    fetchAddresses();
    _preloadAreas(); // add this
  }

  Future<void> _preloadAreas() async {
    await fetchRegions();
    if (regions.isNotEmpty) {
      // Preload the first/default region (Bagmati = most common for Nepal)
      final defaultRegion =
          regions.firstWhereOrNull(
            (r) => r.name.toLowerCase().contains('bagmati'),
          ) ??
          regions.first;
      await fetchAllAreasForRegion(defaultRegion.id);
    }
  }

  Future<void> fetchAddresses() async {
    isLoading.value = true;
    await RESTExecutor(
      domain: 'address',
      label: 'index',
      method: 'GET',
      successCallback: (res) {
        final data = res.data is Map && res.data.containsKey('data')
            ? res.data['data']
            : res.data;
        if (data is List) {
          addresses.value = data.map((e) => AddressModel.fromJson(e)).toList();
        }
      },
    ).execute();
    isLoading.value = false;
  }

  Future<AddressModel?> fetchAddress(int id) async {
    final completer = Completer<AddressModel?>();
    RESTExecutor(
      domain: 'address',
      label: 'show',
      method: 'GET',
      identifiers: [id.toString()],
      successCallback: (res) {
        final data = res.data is Map && res.data.containsKey('data')
            ? res.data['data']
            : res.data;
        completer.complete(AddressModel.fromJson(data));
      },
      errorCallback: (err) {
        completer.complete(null);
      },
    ).execute();
    return completer.future;
  }

  Future<void> addAddress(Map<String, dynamic> data) async {
    await RESTExecutor(
      domain: 'address',
      label: 'store',
      method: 'POST',
      successCallback: (res) => fetchAddresses(),
    ).execute(data: data);
  }

  Future<void> updateAddress(int id, Map<String, dynamic> data) async {
    await RESTExecutor(
      domain: 'address',
      label: 'update',
      method: 'PUT',
      identifiers: [id.toString()],
      successCallback: (res) => fetchAddresses(),
    ).execute(data: data);
  }

  Future<void> deleteAddress(int id) async {
    EasyLoading.show(status: 'Removing...');
    await RESTExecutor(
      domain: 'address',
      label: 'destroy',
      method: 'DELETE',
      identifiers: [id.toString()],
      successCallback: (res) {
        EasyLoading.showSuccess('Address removed!');
        fetchAddresses();
      },
      errorCallback: (err) => EasyLoading.showError('Failed to remove address'),
    ).execute();
  }

  final RxList<RegionModel> regions = <RegionModel>[].obs;
  final RxList<CityModel> cities = <CityModel>[].obs;
  final RxList<AreaModel> areas = <AreaModel>[].obs;
  final RxBool isLoadingRegions = false.obs;
  final RxBool isLoadingCities = false.obs;
  final RxBool isLoadingAreas = false.obs;

  Future<void> fetchRegions() async {
    isLoadingRegions.value = true;
    await RESTExecutor(
      domain: 'region',
      label: 'index',
      method: 'GET',
      successCallback: (res) {
        final data = res.data is Map && res.data.containsKey('data')
            ? res.data['data']
            : res.data;
        if (data is List) {
          regions.value = data.map((e) => RegionModel.fromJson(e)).toList();
        }
      },
    ).execute();
    isLoadingRegions.value = false;
  }

  Future<void> fetchCities(int regionId) async {
    isLoadingCities.value = true;
    cities.clear();
    areas.clear();
    await RESTExecutor(
      domain: 'city',
      label: 'index',
      method: 'GET',
      params: {'region_id': regionId.toString()},
      successCallback: (res) {
        final data = res.data is Map && res.data.containsKey('data')
            ? res.data['data']
            : res.data;
        if (data is List) {
          cities.value = data.map((e) => CityModel.fromJson(e)).toList();
        }
      },
    ).execute();
    isLoadingCities.value = false;
  }

  Future<void> fetchAreas(int regionId, int cityId) async {
    isLoadingAreas.value = true;
    areas.clear();
    await RESTExecutor(
      domain: 'area',
      label: 'index',
      method: 'GET',
      params: {'region_id': regionId.toString(), 'city_id': cityId.toString()},
      successCallback: (res) {
        final data = res.data is Map && res.data.containsKey('data')
            ? res.data['data']
            : res.data;
        if (data is List) {
          areas.value = data.map((e) => AreaModel.fromJson(e)).toList();
        }
      },
    ).execute();
    isLoadingAreas.value = false;
  }

  final RxList<AreaModel> combinedAreas = <AreaModel>[].obs;
  final RxBool isLoadingCombinedAreas = false.obs;

  Future<void> fetchAllAreasForRegion(int regionId) async {
    lastLoadedRegionId = regionId; // add this line

    isLoadingCombinedAreas.value = true;
    combinedAreas.clear();

    // 1. Fetch all cities for the region
    await fetchCities(regionId);

    // 2. Fetch areas for each city in parallel
    final List<AreaModel> allAreas = [];
    final List<Future> tasks = [];

    for (final city in cities) {
      tasks.add(
        RESTExecutor(
          domain: 'area',
          label: 'index',
          method: 'GET',
          params: {
            'region_id': regionId.toString(),
            'city_id': city.id.toString(),
          },
          successCallback: (res) {
            final data = res.data is Map && res.data.containsKey('data')
                ? res.data['data']
                : res.data;
            if (data is List) {
              for (var e in data) {
                final map = Map<String, dynamic>.from(e);
                if (map['city_name'] == null) {
                  map['city_name'] = city.name;
                }
                allAreas.add(AreaModel.fromJson(map));
              }
            }
          },
        ).execute(),
      );
    }

    if (tasks.isNotEmpty) {
      await Future.wait(tasks);
    }

    // Sort by city name, then area name
    allAreas.sort((a, b) {
      final cityComp = (a.cityName ?? '').compareTo(b.cityName ?? '');
      if (cityComp != 0) return cityComp;
      return a.name.compareTo(b.name);
    });

    combinedAreas.value = allAreas;
    isLoadingCombinedAreas.value = false;
  }
}

class RegionModel {
  final int id;
  final String name;

  RegionModel({required this.id, required this.name});

  factory RegionModel.fromJson(Map<String, dynamic> json) =>
      RegionModel(id: json['id'] ?? 0, name: json['name'] ?? '');
}

class CityModel {
  final int id;
  final String name;
  final int? regionId;

  CityModel({required this.id, required this.name, this.regionId});

  factory CityModel.fromJson(Map<String, dynamic> json) => CityModel(
    id: json['id'] ?? 0,
    name: json['name'] ?? '',
    regionId: json['region_id'],
  );
}

class AreaModel {
  final int id;
  final String name;
  final int? cityId;
  final String? cityName;
  final String? pinCode;
  final int? regionId;

  AreaModel({
    required this.id,
    required this.name,
    this.cityId,
    this.cityName,
    this.pinCode,
    this.regionId,
  });

  factory AreaModel.fromJson(Map<String, dynamic> json) => AreaModel(
    id: json['id'] ?? 0,
    name: json['name'] ?? '',
    cityId: json['city_id'],
    cityName: json['city_name'],
    pinCode: json['pin_code']?.toString(),
    regionId: json['region_id'],
  );
}
