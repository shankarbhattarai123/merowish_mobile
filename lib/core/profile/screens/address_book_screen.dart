import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:merowish/core/profile/controller/address_controller.dart';
import 'package:merowish/core/profile/screens/add_edit_address_screen.dart';
import 'package:merowish/models/address_model.dart';
import 'package:merowish/utils/theme_colors.dart';
import 'package:merowish/utils/styles.dart';

class AddressBookScreen extends StatelessWidget {
  const AddressBookScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final addressController = Get.isRegistered<AddressController>()
        ? Get.find<AddressController>()
        : Get.put(AddressController());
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
          'Address Book',
          style: header2.copyWith(
            color: isDark ? Colors.white : ThemeColor.slate900,
          ),
        ),
        centerTitle: true,
      ),
      body: Obx(() {
        if (addressController.isLoading.value) {
          return const Center(child: CircularProgressIndicator());
        }

        if (addressController.addresses.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.location_off_rounded,
                  size: 64,
                  color: ThemeColor.slate300,
                ),
                const SizedBox(height: 16),
                Text(
                  'No addresses found',
                  style: header4.copyWith(color: ThemeColor.slate500),
                ),
                const SizedBox(height: 24),
                ElevatedButton(
                  onPressed: () => Get.to(() => const AddEditAddressScreen()),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: ThemeColor.indigo500,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    'Add New Address',
                    style: TextStyle(color: Colors.white),
                  ),
                ),
              ],
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: addressController.addresses.length,
          itemBuilder: (context, index) {
            final addr = addressController.addresses[index];
            return Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: _buildFullAddressCard(context, addr, addressController),
            );
          },
        );
      }),
      floatingActionButton: FloatingActionButton(
        onPressed: () => Get.to(() => const AddEditAddressScreen()),
        backgroundColor: ThemeColor.indigo500,
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }

  Widget _buildFullAddressCard(
    BuildContext context,
    AddressModel addr,
    AddressController controller,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final type = addr.addressType;
    final name = addr.name;
    final phone = addr.phoneNumber;
    final isDefault = addr.defaultAddress;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: isDark
                      ? const Color(0xFF0F172A)
                      : const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  type.toUpperCase().contains('WORK')
                      ? Icons.business_center_rounded
                      : Icons.home_rounded,
                  size: 20,
                  color: ThemeColor.indigo500,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  type,
                  style: header4.copyWith(
                    color: isDark ? Colors.white : ThemeColor.slate900,
                  ),
                ),
              ),
              if (isDefault)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF5A3FFF),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    'DEFAULT',
                    style: header8.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          Text(name, style: header5.copyWith(color: ThemeColor.slate500)),
          const SizedBox(height: 4),
          Text(
            addr.fullAddress,
            style: header4.copyWith(
              color: isDark ? ThemeColor.slate300 : ThemeColor.slate800,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Phone: $phone',
            style: header5.copyWith(color: ThemeColor.slate400),
          ),
          const SizedBox(height: 16),
          const Divider(),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton.icon(
                onPressed: () =>
                    Get.to(() => AddEditAddressScreen(address: addr)),
                icon: const Icon(Icons.edit_rounded, size: 18),
                label: const Text('Edit'),
                style: TextButton.styleFrom(
                  foregroundColor: ThemeColor.indigo500,
                ),
              ),
              const SizedBox(width: 8),
              TextButton.icon(
                onPressed: () => _showDeleteDialog(context, addr, controller),
                icon: const Icon(Icons.delete_outline_rounded, size: 18),
                label: const Text('Remove'),
                style: TextButton.styleFrom(foregroundColor: Colors.redAccent),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _showDeleteDialog(
    BuildContext context,
    AddressModel addr,
    AddressController controller,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    Get.dialog(
      AlertDialog(
        backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Delete Address'),
        content: const Text('Are you sure you want to remove this address?'),
        actions: [
          TextButton(onPressed: () => Get.back(), child: const Text('Cancel')),
          TextButton(
            onPressed: () {
              controller.deleteAddress(addr.id);
              Get.back();
            },
            child: const Text(
              'Delete',
              style: TextStyle(color: Colors.redAccent),
            ),
          ),
        ],
      ),
    );
  }
}
