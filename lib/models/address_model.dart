class AddressModel {
  final int id;
  final String addressType;
  final String addressLine1;
  final String addressLine2;
  final String landmark;
  final String name;
  final String phoneNumber;
  final String pinCode;
  final bool defaultAddress;
  final String cityName;
  final String areaName;
  final String regionName;
  final String countryName;
  final int? regionId;
  final int? cityId;
  final int? areaId;

  AddressModel({
    required this.id,
    required this.addressType,
    required this.addressLine1,
    required this.addressLine2,
    required this.landmark,
    required this.name,
    required this.phoneNumber,
    required this.pinCode,
    required this.defaultAddress,
    required this.cityName,
    required this.areaName,
    required this.regionName,
    required this.countryName,
    this.regionId,
    this.cityId,
    this.areaId,
  });

  factory AddressModel.fromJson(Map<String, dynamic> json) => AddressModel(
    id: json['id'] ?? 0,
    addressType: json['label'] ?? json['address_type'] ?? '',
    addressLine1: json['address_line_1'] ?? '',
    addressLine2: json['address_line_2'] ?? '',
    landmark: json['landmark'] ?? '',
    name: json['name'] ?? '',
    phoneNumber: json['phone'] ?? json['phone_number'] ?? '',
    pinCode: json['pin_code'] ?? '',
    defaultAddress: json['default_address'] ?? false,
    cityName: (json['city'] is Map)
        ? (json['city']['name'] ?? '')
        : (json['city_name'] ?? json['city']?.toString() ?? ''),
    areaName: (json['area'] is Map)
        ? (json['area']['name'] ?? '')
        : (json['area_name'] ?? json['area']?.toString() ?? ''),
    regionName: (json['region'] is Map)
        ? (json['region']['name'] ?? '')
        : (json['region_name'] ??
              json['state_name'] ??
              json['state'] ??
              json['region']?.toString() ??
              ''),
    countryName: (json['country'] is Map)
        ? (json['country']['name'] ?? '')
        : (json['country_name'] ?? json['country']?.toString() ?? ''),
    regionId: (json['region'] is Map)
        ? json['region']['id']
        : int.tryParse(json['region_id']?.toString() ?? ''),
    cityId: (json['city'] is Map)
        ? json['city']['id']
        : int.tryParse(json['city_id']?.toString() ?? ''),
    areaId: (json['area'] is Map)
        ? json['area']['id']
        : int.tryParse(json['area_id']?.toString() ?? ''),
  );

  String get fullAddress {
    final parts = [
      addressLine1,
      addressLine2,
      landmark,
      areaName,
      cityName,
      regionName,
      countryName,
    ];
    return parts.where((p) => p.trim().isNotEmpty && p != 'null').join(', ');
  }
}
