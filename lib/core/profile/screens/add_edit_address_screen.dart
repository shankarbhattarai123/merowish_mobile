import 'package:animate_do/animate_do.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:merowish/core/global/widgets/app_button.dart';
import 'package:merowish/core/profile/controller/address_controller.dart';
import 'package:merowish/core/auth/controller/auth_controller.dart';
import 'package:merowish/models/address_model.dart';
import 'package:merowish/utils/styles.dart';
import 'package:merowish/utils/theme_colors.dart';
import 'package:merowish/core/common/widgets/search_selection_screen.dart';

class AddEditAddressScreen extends StatefulWidget {
  final AddressModel? address;
  final VoidCallback? onSaved;
  const AddEditAddressScreen({super.key, this.address, this.onSaved});

  @override
  State<AddEditAddressScreen> createState() => _AddEditAddressScreenState();
}

class _AddEditAddressScreenState extends State<AddEditAddressScreen> {
  final _formKey = GlobalKey<FormState>();
  late AddressController addressController;

  late TextEditingController nameController;
  late TextEditingController phoneController;
  late TextEditingController pinCodeController;
  late TextEditingController addressLine1Controller;
  late TextEditingController addressLine2Controller;
  late TextEditingController landmarkController;
  late TextEditingController cityController;
  late TextEditingController stateController;

  String _addressType = 'HOME';
  bool _isDefault = false;
  bool _isSaving = false;

  RegionModel? _selectedRegion;
  CityModel? _selectedCity;
  AreaModel? _selectedArea;
  @override
  void initState() {
    super.initState();
    addressController = Get.isRegistered<AddressController>()
        ? Get.find<AddressController>()
        : Get.put(AddressController());

    final user = Get.isRegistered<AuthController>()
        ? Get.find<AuthController>().user.value
        : null;

    nameController = TextEditingController(
      text: widget.address?.name ?? user?.fullName ?? '',
    );
    phoneController = TextEditingController(
      text: widget.address?.phoneNumber ?? user?.mobileNumber ?? '',
    );
    pinCodeController = TextEditingController(
      text: widget.address?.pinCode ?? '',
    );
    addressLine1Controller = TextEditingController(
      text: widget.address?.addressLine1 ?? '',
    );
    addressLine2Controller = TextEditingController(
      text: widget.address?.addressLine2 ?? '',
    );
    landmarkController = TextEditingController(
      text: widget.address?.landmark ?? '',
    );
    cityController = TextEditingController(
      text: widget.address?.cityName ?? '',
    );
    stateController = TextEditingController(
      text: widget.address?.regionName ?? '',
    );

    _addressType = (widget.address?.addressType ?? 'HOME').toUpperCase();
    _isDefault = widget.address?.defaultAddress ?? false;

    // Regions already preloaded by controller, skip re-fetching
    if (addressController.regions.isEmpty) {
      addressController.fetchRegions().then((_) => _restoreEditAddress());
    } else {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _restoreEditAddress(),
      );
    }
  }

  void _restoreEditAddress() {
    if (widget.address == null) {
      setState(() {});
      return;
    }
    try {
      _selectedRegion = addressController.regions.firstWhereOrNull(
        (r) =>
            (widget.address!.regionId != null &&
                r.id == widget.address!.regionId) ||
            r.name == widget.address!.regionName,
      );
      if (_selectedRegion != null) {
        stateController.text = _selectedRegion!.name;

        void restoreArea() {
          try {
            _selectedArea = addressController.combinedAreas.firstWhereOrNull(
              (a) =>
                  (widget.address!.areaId != null &&
                      a.id == widget.address!.areaId) ||
                  a.name == widget.address!.areaName,
            );
            if (_selectedArea != null) {
              _selectedCity = CityModel(
                id: _selectedArea!.cityId ?? widget.address!.cityId ?? 0,
                name: _selectedArea!.cityName ?? widget.address!.cityName,
              );
              cityController.text = _selectedCity!.name;
              if (_selectedArea!.pinCode?.isNotEmpty == true) {
                pinCodeController.text = _selectedArea!.pinCode!;
              }
            }
          } catch (_) {}
          if (mounted) setState(() {});
        }

        // Check if combinedAreas already belongs to this region
        final alreadyLoaded =
            addressController.combinedAreas.isNotEmpty &&
            addressController.combinedAreas.any(
              (a) => a.regionId == _selectedRegion!.id,
            );

        if (alreadyLoaded) {
          restoreArea();
        } else {
          // Fetch areas for the correct region
          addressController
              .fetchAllAreasForRegion(_selectedRegion!.id)
              .then((_) => restoreArea());
        }
      }
    } catch (_) {
      if (mounted) setState(() {});
    }
  }

  @override
  void dispose() {
    nameController.dispose();
    phoneController.dispose();
    cityController.dispose();
    stateController.dispose();
    pinCodeController.dispose();
    super.dispose();
  }

  Future<void> _saveAddress() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);

    final data = {
      'name': nameController.text,
      'phone_number': phoneController.text,
      'pin_code': pinCodeController.text,
      'address_line_1': addressLine1Controller.text,
      'address_line_2': addressLine2Controller.text,
      'landmark': landmarkController.text,
      'city_id': _selectedCity?.id,
      'area_id': _selectedArea?.id,
      'region_id': _selectedRegion?.id,
      'city': _selectedCity?.id, // Backend expects city as integer (ID)
      'area': _selectedArea?.id, // Usually area also expects ID
      'region': _selectedRegion?.id,
      'city_name': _selectedCity?.name ?? cityController.text,
      'area_name': _selectedArea?.name ?? '',
      'region_name': _selectedRegion?.name ?? stateController.text,
      'state': _selectedRegion?.name ?? stateController.text,
      'state_name': _selectedRegion?.name ?? stateController.text,
      'country': 'Nepal',
      'address_type': _addressType.toUpperCase(),
      'addressType': _addressType
          .toUpperCase(), // Error specifically asked for addressType
      'default_address': _isDefault ? 1 : 0,
    };

    try {
      if (widget.address == null) {
        await addressController.addAddress(data);
        Get.back();
        Get.snackbar(
          'Success',
          'Address added successfully',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: ThemeColor.success,
          colorText: Colors.white,
        );
        widget.onSaved?.call();
      } else {
        await addressController.updateAddress(widget.address!.id, data);
        Get.back();
        Get.snackbar(
          'Success',
          'Address updated successfully',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: ThemeColor.success,
          colorText: Colors.white,
        );
      }
    } catch (e) {
      Get.snackbar(
        'Error',
        'Failed to save address',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: ThemeColor.error,
        colorText: Colors.white,
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0F172A) : ThemeColor.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back_ios_new_rounded,
            color: isDark ? Colors.white : ThemeColor.slate900,
            size: 20,
          ),
          onPressed: () => Get.back(),
        ),
        title: Text(
          widget.address == null ? 'Add New Address' : 'Edit Address',
          style: header2.copyWith(
            color: isDark ? Colors.white : ThemeColor.slate900,
          ),
        ),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FadeInDown(
                duration: const Duration(milliseconds: 400),
                child: _buildSectionTitle('Contact Details'),
              ),
              const SizedBox(height: 16),
              FadeInDown(
                duration: const Duration(milliseconds: 500),
                child: _buildTextField(
                  label: 'Full Name',
                  hint: 'Enter your full name',
                  controller: nameController,
                  validator: (val) => val!.isEmpty ? 'Name is required' : null,
                ),
              ),
              const SizedBox(height: 16),
              FadeInDown(
                duration: const Duration(milliseconds: 600),
                child: _buildTextField(
                  label: 'Phone Number',
                  hint: 'Enter mobile number',
                  controller: phoneController,
                  keyboardType: TextInputType.phone,
                  validator: (val) =>
                      val!.isEmpty ? 'Phone number is required' : null,
                ),
              ),
              const SizedBox(height: 32),
              FadeInUp(
                duration: const Duration(milliseconds: 400),
                child: _buildSectionTitle('Address Details'),
              ),
              const SizedBox(height: 16),
              FadeInUp(
                duration: const Duration(milliseconds: 500),
                child: Obx(
                  () => _buildSearchableSelector<RegionModel>(
                    label: 'State / Region',
                    hint: addressController.isLoadingRegions.value
                        ? 'Loading States...'
                        : 'Select State',
                    value: _selectedRegion,
                    items: addressController.regions,
                    itemAsString: (item) => item.name,
                    onSelected: (val) {
                      setState(() {
                        _selectedRegion = val;
                        _selectedCity = null;
                        _selectedArea = null;
                      });
                      if (val != null) {
                        addressController.fetchAllAreasForRegion(val.id);
                      }
                    },
                    validator: (val) =>
                        val == null ? 'State is required' : null,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              FadeInUp(
                duration: const Duration(milliseconds: 600),
                child: Obx(() {
                  final isLoading =
                      addressController.isLoadingCombinedAreas.value;
                  return _buildSearchableSelector<AreaModel>(
                    label: 'City / Area',
                    hint: _selectedRegion == null
                        ? 'Select State / Region first'
                        : (isLoading
                              ? 'Loading Cities & Areas...'
                              : 'Search city / area'),
                    value: _selectedArea,
                    items: addressController.combinedAreas,
                    itemAsString: (item) => '${item.cityName} - ${item.name}',
                    onSelected: (val) {
                      setState(() {
                        _selectedArea = val;
                        if (val != null) {
                          _selectedCity = CityModel(
                            id: val.cityId ?? 0,
                            name: val.cityName ?? '',
                          );
                          if (val.pinCode != null && val.pinCode!.isNotEmpty) {
                            pinCodeController.text = val.pinCode!;
                          }
                        } else {
                          _selectedCity = null;
                        }
                      });
                    },
                    validator: (val) =>
                        val == null ? 'City / Area is required' : null,
                  );
                }),
              ),
              const SizedBox(height: 16),
              FadeInUp(
                duration: const Duration(milliseconds: 700),
                child: _buildTextField(
                  label: 'Address Line 1',
                  hint: 'House No, Building, Street',
                  controller: addressLine1Controller,
                  validator: (val) =>
                      val!.isEmpty ? 'Address is required' : null,
                ),
              ),
              const SizedBox(height: 16),
              FadeInUp(
                duration: const Duration(milliseconds: 800),
                child: _buildTextField(
                  label: 'Address Line 2 (Optional)',
                  hint: 'Area, Colony, Sector',
                  controller: addressLine2Controller,
                ),
              ),
              const SizedBox(height: 16),
              FadeInUp(
                duration: const Duration(milliseconds: 900),
                child: _buildTextField(
                  label: 'Landmark (Optional)',
                  hint: 'E.g. Near Apollo Hospital',
                  controller: landmarkController,
                ),
              ),
              const SizedBox(height: 32),
              FadeInUp(
                duration: const Duration(milliseconds: 1000),
                child: _buildSectionTitle('Address Type'),
              ),
              const SizedBox(height: 16),
              FadeInUp(
                duration: const Duration(milliseconds: 1100),
                child: Row(
                  children: [
                    _buildTypeChip('HOME', Icons.home_rounded),
                    const SizedBox(width: 12),
                    _buildTypeChip('WORK', Icons.business_rounded),
                    const SizedBox(width: 12),
                    _buildTypeChip('OTHER', Icons.location_on_rounded),
                  ],
                ),
              ),
              const SizedBox(height: 32),
              FadeInUp(
                duration: const Duration(milliseconds: 1200),
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: isDark
                        ? Colors.white.withOpacity(0.05)
                        : Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: isDark
                          ? Colors.white.withOpacity(0.1)
                          : ThemeColor.slate100,
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Set as Default',
                            style: header5.copyWith(
                              color: isDark
                                  ? Colors.white
                                  : ThemeColor.slate800,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Use this as primary address',
                            style: header7.copyWith(color: ThemeColor.slate500),
                          ),
                        ],
                      ),
                      Switch.adaptive(
                        value: _isDefault,
                        onChanged: (val) => setState(() => _isDefault = val),
                        activeColor: ThemeColor.indigo500,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 40),
              FadeInUp(
                duration: const Duration(milliseconds: 1300),
                child: AppButton(
                  label: widget.address == null
                      ? 'Save Address'
                      : 'Update Address',
                  onTap: _isSaving ? null : _saveAddress,
                  isLoading: _isSaving,
                  icon: Icon(
                    widget.address == null
                        ? Icons.add_location_alt_rounded
                        : Icons.edit_location_rounded,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
              ),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Text(
      title,
      style: header4.copyWith(
        color: isDark ? Colors.white : ThemeColor.slate900,
        fontWeight: FontWeight.w900,
        letterSpacing: -0.5,
      ),
    );
  }

  Widget _buildDropdown<T>({
    required String label,
    required String hint,
    required T? value,
    required List<T> items,
    required void Function(T?) onChanged,
    required Widget Function(T) itemBuilder,
    String? Function(T?)? validator,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: header6.copyWith(
            color: ThemeColor.slate800,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            color: isDark ? Colors.white.withOpacity(0.05) : Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isDark
                  ? Colors.white.withOpacity(0.1)
                  : ThemeColor.slate100,
            ),
          ),
          child: DropdownButtonFormField<T>(
            initialValue: value,
            items: items.map((item) {
              return DropdownMenuItem<T>(value: item, child: itemBuilder(item));
            }).toList(),
            onChanged: onChanged,
            validator: validator,
            style: header5.copyWith(
              color: isDark ? Colors.white : ThemeColor.slate800,
            ),
            dropdownColor: isDark ? const Color(0xFF1E293B) : Colors.white,
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: header5.copyWith(color: ThemeColor.slate400),
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 20,
                vertical: 18,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSearchableSelector<T>({
    required String label,
    required String hint,
    required T? value,
    required List<T> items,
    required String Function(T) itemAsString,
    required void Function(T?) onSelected,
    String? Function(T?)? validator,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return FormField<T>(
      validator: validator,
      initialValue: value,
      builder: (state) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: header6.copyWith(
                color: ThemeColor.slate800,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            GestureDetector(
              onTap: () async {
                final selected = await Get.to(
                  () => SearchSelectionScreen<T>(
                    title: 'Select $label',
                    items: items,
                    itemAsString: itemAsString,
                    selectedItem: value,
                  ),
                );
                if (selected != null) {
                  onSelected(selected);
                  state.didChange(selected);
                }
              },
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 18,
                ),
                decoration: BoxDecoration(
                  color: isDark ? Colors.white.withOpacity(0.05) : Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: state.hasError
                        ? Colors.red
                        : (isDark
                              ? Colors.white.withOpacity(0.1)
                              : ThemeColor.slate100),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        value != null ? itemAsString(value) : hint,
                        style: header5.copyWith(
                          color: value != null
                              ? (isDark ? Colors.white : ThemeColor.slate800)
                              : ThemeColor.slate400,
                        ),
                      ),
                    ),
                    const Icon(
                      Icons.arrow_drop_down,
                      color: ThemeColor.slate400,
                    ),
                  ],
                ),
              ),
            ),
            if (state.hasError)
              Padding(
                padding: const EdgeInsets.only(top: 8, left: 16),
                child: Text(
                  state.errorText!,
                  style: header8.copyWith(color: Colors.red),
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _buildTextField({
    required String label,
    required String hint,
    required TextEditingController controller,
    TextInputType keyboardType = TextInputType.text,
    String? Function(String?)? validator,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: header6.copyWith(
            color: ThemeColor.slate800,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            color: isDark ? Colors.white.withOpacity(0.05) : Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isDark
                  ? Colors.white.withOpacity(0.1)
                  : ThemeColor.slate100,
            ),
          ),
          child: TextFormField(
            controller: controller,
            keyboardType: keyboardType,
            validator: validator,
            style: header5.copyWith(
              color: isDark ? Colors.white : ThemeColor.slate800,
            ),
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: header5.copyWith(color: ThemeColor.slate400),
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 20,
                vertical: 18,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTypeChip(String label, IconData icon) {
    final isSelected = _addressType == label;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _addressType = label),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: isSelected
                ? ThemeColor.indigo500
                : (isDark ? Colors.white.withOpacity(0.05) : Colors.white),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isSelected
                  ? ThemeColor.indigo500
                  : (isDark
                        ? Colors.white.withOpacity(0.1)
                        : ThemeColor.slate200),
            ),
          ),
          child: Column(
            children: [
              Icon(
                icon,
                color: isSelected ? Colors.white : ThemeColor.slate500,
                size: 20,
              ),
              const SizedBox(height: 4),
              Text(
                label,
                style: header7.copyWith(
                  color: isSelected ? Colors.white : ThemeColor.slate500,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
