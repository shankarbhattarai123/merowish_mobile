import 'package:merowish/utils/styles.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:animate_do/animate_do.dart';
import 'package:merowish/core/auth/controller/auth_controller.dart';
import 'package:merowish/core/global/controller/theme_controller.dart';
import 'package:merowish/models/user_model.dart';
import 'package:merowish/widgets/custom_app_bar.dart';
import 'package:merowish/core/notification/screens/notification_screen.dart';
import 'package:merowish/utils/theme_colors.dart';
import 'package:merowish/models/address_model.dart';

import 'package:skeletonizer/skeletonizer.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:merowish/core/profile/screens/edit_profile_screen.dart';
import 'package:merowish/core/profile/screens/refer_and_earn_screen.dart';
import 'package:merowish/core/profile/controller/address_controller.dart';
import 'package:merowish/core/profile/screens/add_edit_address_screen.dart';
import 'package:merowish/core/profile/screens/premium_membership_screen.dart';
import 'package:merowish/core/profile/screens/help_support_screen.dart';
import 'package:merowish/core/profile/screens/address_book_screen.dart';
import 'package:merowish/core/shipment/controller/order_controller.dart';
import 'package:merowish/core/main/controller/main_controller.dart';
import 'package:merowish/core/profile/controller/membership_controller.dart';
import 'package:merowish/core/profile/controller/image_picker_controller.dart';
import 'package:merowish/core/wishlist/controller/wishlist_controller.dart';
import 'package:merowish/core/wishlist/screens/wishlist_screen.dart';
import 'package:merowish/core/common/widgets/web_view_screen.dart';
import 'package:merowish/models/wishlist_model.dart';
import 'package:merowish/core/profile/screens/password_security_screen.dart';
import 'package:url_launcher/url_launcher.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    // Proactively fetch user data if missing but logged in
    final authController = Get.find<AuthController>();
    if (authController.isLoggedIn.value && authController.user.value == null) {
      authController.fetchUserData();
    }

    Future.delayed(const Duration(seconds: 1), () {
      if (mounted) setState(() => _isLoading = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<AuthController>();
    final themeController = Get.find<ThemeController>();
    Get.put(AddressController());
    final membershipController = Get.put(MembershipController());
    final imagePickerController = Get.put(ImagePickerController());
    return Obx(() {
      final user = controller.user.value;
      if (user == null) return const Center(child: CircularProgressIndicator());

      return Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        body: Skeletonizer(
          enabled: _isLoading,
          child: Column(
            children: [
              const CustomAppBar(),
              Expanded(
                child: RefreshIndicator(
                  onRefresh: () async {
                    await controller.refresh();
                    await membershipController.fetchMembershipInfo();
                    await membershipController.fetchWarehouseAddress();
                  },
                  color: ThemeColor.indigo500,
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    child: Column(
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 20,
                          ),
                          child: Column(
                            children: [
                              FadeInUp(
                                delay: const Duration(milliseconds: 200),
                                child: _buildOverviewCard(
                                  context,
                                  user,
                                  imagePickerController,
                                ),
                              ),
                              const SizedBox(height: 16),
                              FadeInUp(
                                delay: const Duration(milliseconds: 300),
                                child: _buildPersonalInfoSection(context, user),
                              ),
                              const SizedBox(height: 16),
                              FadeInUp(
                                delay: const Duration(milliseconds: 400),
                                child: _buildAddressBookSection(context, user),
                              ),
                              const SizedBox(height: 16),
                              FadeInUp(
                                delay: const Duration(milliseconds: 500),
                                child: _buildMembershipSection(context, user),
                              ),
                              const SizedBox(height: 16),
                              const SizedBox(height: 16),
                              Obx(
                                () => Column(
                                  children: [
                                    FadeInUp(
                                      delay: const Duration(milliseconds: 600),
                                      child: _buildWarehouseSection(
                                        context,
                                        user,
                                        membershipController,
                                      ),
                                    ),
                                    const SizedBox(height: 16),
                                  ],
                                ),
                              ),
                              FadeInUp(
                                delay: const Duration(milliseconds: 700),
                                child: _buildRecentOrdersSection(context),
                              ),
                              const SizedBox(height: 16),
                              FadeInUp(
                                delay: const Duration(milliseconds: 750),
                                child: _buildWishlistSection(context),
                              ),
                              const SizedBox(height: 16),
                              FadeInUp(
                                delay: const Duration(milliseconds: 800),
                                child: _buildSettingsSection(
                                  context,
                                  controller,
                                  themeController,
                                ),
                              ),
                              const SizedBox(height: 40),
                              _buildFooterLinks(context),
                              const SizedBox(height: 120),
                            ],
                          ),
                        ),
                      ],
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

  Widget _buildOverviewCard(
    BuildContext context,
    UserModel user,
    ImagePickerController imagePickerController,
  ) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF121B2B) : theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: ThemeColor.black.withOpacity(isDark ? 0.4 : 0.03),
            blurRadius: 30,
            offset: const Offset(0, 15),
          ),
        ],
      ),
      child: Column(
        children: [
          Stack(
            children: [
              Container(
                width: 100,
                height: 100,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [ThemeColor.indigo500, ThemeColor.pink500],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  shape: BoxShape.circle,
                ),
                child:
                    (imagePickerController.fileName.value != null ||
                        (user.profilePictureUrl?.isNotEmpty ?? false))
                    ? ClipOval(
                        child: imagePickerController.fileName.value != null
                            ? Image.file(
                                imagePickerController.fileName.value!,
                                fit: BoxFit.cover,
                              )
                            : CachedNetworkImage(
                                imageUrl:
                                    "${user.profilePictureUrl!}?v=${DateTime.now().millisecondsSinceEpoch}",
                                fit: BoxFit.cover,
                                placeholder: (context, url) => const Center(
                                  child: CircularProgressIndicator(
                                    color: Colors.white,
                                    strokeWidth: 2,
                                  ),
                                ),
                                errorWidget: (context, url, error) => Center(
                                  child: Text(
                                    user.name
                                        .split(' ')
                                        .map((e) => e[0])
                                        .take(2)
                                        .join('')
                                        .toUpperCase(),
                                    style: header1.copyWith(
                                      color: ThemeColor.white,
                                    ),
                                  ),
                                ),
                              ),
                      )
                    : Center(
                        child: Text(
                          user.name
                              .split(' ')
                              .map((e) => e[0])
                              .take(2)
                              .join('')
                              .toUpperCase(),
                          style: header1.copyWith(color: ThemeColor.white),
                        ),
                      ),
              ),
              Positioned(
                bottom: 4,
                right: 4,
                child: Container(
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    color: ThemeColor.success,
                    shape: BoxShape.circle,
                    border: Border.all(color: ThemeColor.white, width: 4),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Text(
            user.name,
            style: header1.copyWith(color: theme.colorScheme.onSurface),
          ),
          const SizedBox(height: 4),
          if (user.userCode != null &&
              user.userCode!.isNotEmpty &&
              user.userCode != 'string')
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.fingerprint_rounded,
                  size: 16,
                  color: ThemeColor.indigo500,
                ),
                const SizedBox(width: 4),
                Text(
                  'ID: ${user.userCode!}',
                  style: header5.copyWith(color: ThemeColor.slate500),
                ),
              ],
            ),
          const SizedBox(height: 24),
          GestureDetector(
            onTap: () => Get.to(() => const EditProfileScreen()),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              decoration: BoxDecoration(
                color: isDark
                    ? ThemeColor.indigo500.withOpacity(0.15)
                    : ThemeColor.indigo50,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.edit_note_rounded,
                    size: 18,
                    color: ThemeColor.indigo500,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Edit Profile',
                    style: header5.copyWith(color: ThemeColor.indigo500),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 32),
          Obx(() {
            final orderController = Get.isRegistered<OrderController>()
                ? Get.find<OrderController>()
                : Get.put(OrderController());
            final addressController = Get.isRegistered<AddressController>()
                ? Get.find<AddressController>()
                : Get.put(AddressController());
            final wishlistController = Get.isRegistered<WishlistController>()
                ? Get.find<WishlistController>()
                : Get.put(WishlistController());

            return Row(
              children: [
                Expanded(
                  child: _buildStatItem(
                    context,
                    orderController.orders.length.toString(),
                    'ORDERS',
                    const Color(0xFF5A3FFF),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: GestureDetector(
                    onTap: () => Get.to(() => const WishlistScreen()),
                    child: _buildStatItem(
                      context,
                      wishlistController.wishlistItems.length.toString(),
                      'WISHLIST',
                      const Color(0xFFE91E63),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildStatItem(
                    context,
                    addressController.addresses.length.toString(),
                    'ADDRESSES',
                    const Color(0xFF2E7D32),
                  ),
                ),
              ],
            );
          }),
        ],
      ),
    );
  }

  Widget _buildStatItem(
    BuildContext context,
    String value,
    String label,
    Color color,
  ) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 20),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF0F172A) : Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: isDark ? Colors.white10 : const Color(0xFFF1F5F9),
        ),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: header1.copyWith(
              color: color,
              fontWeight: FontWeight.bold,
              fontSize: 28,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            style: header8.copyWith(
              color: const Color(0xFF94A3B8),
              letterSpacing: 1.2,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPersonalInfoSection(BuildContext context, UserModel user) {
    return _buildSectionCard(
      context: context,
      title: 'Personal Information',
      icon: Icons.person_rounded,
      trailing: GestureDetector(
        onTap: () => Get.to(() => const EditProfileScreen()),
        child: const Icon(
          Icons.edit_rounded,
          size: 18,
          color: ThemeColor.indigo500,
        ),
      ),
      content: Column(
        children: [
          if (user.email.isNotEmpty && user.email != 'string')
            _buildInfoTile(context, Icons.email_rounded, 'EMAIL', user.email),
          if (user.mobileNumber != null &&
              user.mobileNumber!.isNotEmpty &&
              user.mobileNumber != 'string')
            _buildInfoTile(
              context,
              Icons.phone_rounded,
              'PHONE',
              user.mobileNumber!,
            ),
          if (user.dateOfBirth != null &&
              user.dateOfBirth!.isNotEmpty &&
              user.dateOfBirth != 'string')
            _buildInfoTile(
              context,
              Icons.calendar_today_rounded,
              'DATE OF BIRTH',
              user.dateOfBirth!,
            ),
          if (user.gender != null &&
              user.gender!.isNotEmpty &&
              user.gender != 'string')
            _buildInfoTile(context, Icons.wc_rounded, 'GENDER', user.gender!),
        ],
      ),
    );
  }

  Widget _buildAddressBookSection(BuildContext context, UserModel user) {
    final addressController = Get.find<AddressController>();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return _buildSectionCard(
      context: context,
      title: 'Address Book',
      icon: Icons.location_on_rounded,
      iconColor: ThemeColor.pink,
      content: Obx(() {
        if (addressController.isLoading.value) {
          return const Center(child: CircularProgressIndicator());
        }

        if (addressController.addresses.isEmpty) {
          return Column(
            children: [
              Icon(
                Icons.location_off_rounded,
                size: 48,
                color: ThemeColor.slate300,
              ),
              const SizedBox(height: 12),
              Text(
                'No addresses yet',
                style: header6.copyWith(color: ThemeColor.slate400),
              ),
              const SizedBox(height: 16),
              TextButton.icon(
                onPressed: () => Get.to(() => const AddressBookScreen()),
                icon: const Icon(
                  Icons.add_circle_outline_rounded,
                  color: ThemeColor.indigo500,
                ),
                label: Text(
                  'Add Address',
                  style: header5.copyWith(
                    color: ThemeColor.indigo500,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          );
        }

        return Column(
          children: [
            ...addressController.addresses
                .take(2)
                .map(
                  (addr) => Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: _buildAddressCard(context, addr),
                  ),
                ),
            const SizedBox(height: 8),
            Center(
              child: TextButton(
                onPressed: () => Get.to(() => const AddressBookScreen()),
                child: Text(
                  'Manage addresses',
                  style: header5.copyWith(
                    color: ThemeColor.indigo500,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ],
        );
      }),
    );
  }

  Widget _buildAddressCard(
    BuildContext context,
    AddressModel addr, {
    VoidCallback? onEdit,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final type = addr.addressType ?? 'HOME';
    final name = addr.name ?? 'N/A';
    final phone = addr.phoneNumber ?? 'N/A';
    final isDefault = addr.defaultAddress ?? false;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: isDark ? Colors.white10 : ThemeColor.slate100,
        ),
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
                      ? const Color(0xFF1E293B)
                      : const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  type.toUpperCase().contains('WORK')
                      ? Icons.business_center_rounded
                      : Icons.home_rounded,
                  size: 18,
                  color: isDark ? Colors.white70 : const Color(0xFF64748B),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  type,
                  style: header3.copyWith(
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
                    borderRadius: BorderRadius.circular(12),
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
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.only(left: 46),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: header5.copyWith(
                    color: ThemeColor.slate400,
                    fontSize: 11,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  addr.fullAddress,
                  style: header4.copyWith(
                    color: isDark ? ThemeColor.slate300 : ThemeColor.slate700,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Phone: $phone',
                  style: header5.copyWith(color: ThemeColor.slate400),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAddressAction(
    IconData icon,
    String label, {
    VoidCallback? onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Row(
        children: [
          Icon(icon, size: 14, color: ThemeColor.indigo500),
          const SizedBox(width: 6),
          Text(label, style: header6.copyWith(color: ThemeColor.indigo500)),
        ],
      ),
    );
  }

  Widget _buildMembershipSection(BuildContext context, UserModel user) {
    final membershipController = Get.find<MembershipController>();
    return Obx(() {
      final current = membershipController.currentMembership;
      final bool hasActivePlan =
          current.isNotEmpty && current['status'] == 'ACTIVE';
      final String expiryDate = current['expires_on']?.toString() ?? 'N/A';
      final String status = current['status']?.toString() ?? 'INACTIVE';
      final String planName =
          current['name']?.toString() ?? user.membership ?? 'FREE';

      return _buildSectionCard(
        context: context,
        title: 'Membership Plan',
        icon: Icons.workspace_premium_rounded,
        iconColor: ThemeColor.amber400,
        trailing: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: hasActivePlan ? ThemeColor.amber100 : ThemeColor.slate200,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            status.toUpperCase(),
            style: header8.copyWith(
              color: hasActivePlan ? ThemeColor.amber800 : ThemeColor.slate600,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        content: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Current Plan',
              style: header7.copyWith(color: ThemeColor.slate400),
            ),
            const SizedBox(height: 8),
            Text(
              planName.toUpperCase(),
              style: header1.copyWith(
                color: Theme.of(context).colorScheme.onSurface,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            if (hasActivePlan)
              Text(
                'Expires: $expiryDate',
                style: header7.copyWith(color: ThemeColor.slate500),
              )
            else
              Text(
                'Upgrade your membership today!',
                style: header7.copyWith(color: ThemeColor.slate500),
              ),
            const SizedBox(height: 24),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: ThemeColor.indigo600,
                foregroundColor: ThemeColor.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 14,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                elevation: 0,
              ),
              onPressed: () => Get.to(() => const PremiumMembershipScreen()),
              child: Text(
                hasActivePlan ? 'Manage Plan' : 'Upgrade Plan',
                style: header6.copyWith(
                  color: ThemeColor.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      );
    });
  }

  Widget _buildWarehouseSection(
    BuildContext context,
    UserModel user,
    MembershipController membershipController,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (membershipController.isFetchingWarehouse.value) {
      return Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1E293B) : Colors.white,
          borderRadius: BorderRadius.circular(24),
        ),
        child: const Center(child: CircularProgressIndicator()),
      );
    }

    if (membershipController.isWarehouseLocked.value) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1E293B) : Colors.white,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(isDark ? 0.3 : 0.02),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          children: [
            Row(
              children: [
                Icon(
                  Icons.warehouse_rounded,
                  color: isDark ? Colors.blueAccent : Colors.blue,
                  size: 24,
                ),
                const SizedBox(width: 12),
                Text(
                  'Warehouse India Address',
                  style: header3.copyWith(
                    color: isDark ? Colors.white : ThemeColor.slate900,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
              decoration: BoxDecoration(
                color: isDark
                    ? const Color(0xFF0F172A)
                    : const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isDark ? Colors.white10 : const Color(0xFFF1F5F9),
                ),
              ),
              child: Column(
                children: [
                  const Icon(
                    Icons.lock_outline_rounded,
                    color: Colors.amber,
                    size: 40,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    membershipController.warehouseMessage.value.isNotEmpty
                        ? membershipController.warehouseMessage.value
                        : 'Upgrade membership to use the Indian warehouse address.',
                    textAlign: TextAlign.center,
                    style: header6.copyWith(
                      color: isDark ? Colors.white70 : ThemeColor.slate600,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 20),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: ThemeColor.indigo600,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 12,
                      ),
                    ),
                    onPressed: () =>
                        Get.to(() => const PremiumMembershipScreen()),
                    child: Text(
                      'Upgrade Plan',
                      style: header6.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    final address = membershipController.warehouseAddress;
    final String name = address['name']?.toString() ?? '';
    final String addr = address['address']?.toString() ?? '';
    final String landmark = address['landmark']?.toString() ?? '';
    final String cityStatePincode = address['city_state']?.toString() ?? '';
    final String mobileNumber = address['mobile_number']?.toString() ?? '';

    return _buildSectionCard(
      context: context,
      title: 'Warehouse India Address',
      icon: Icons.warehouse_rounded,
      iconColor: Colors.blue,
      content: Column(
        children: [
          if (name.isNotEmpty) _buildWarehouseField(context, 'Name', name),
          if (addr.isNotEmpty) _buildWarehouseField(context, 'Address', addr),
          if (landmark.isNotEmpty)
            _buildWarehouseField(context, 'Landmark', landmark),
          if (cityStatePincode.isNotEmpty)
            _buildWarehouseField(
              context,
              'City / State / Pincode',
              cityStatePincode,
            ),
          if (mobileNumber.isNotEmpty)
            _buildWarehouseField(context, 'Mobile Number', mobileNumber),
          const SizedBox(height: 12),
          Text(
            'Use this address when shopping from Indian stores',
            style: header8.copyWith(color: ThemeColor.slate500, fontSize: 11),
          ),
        ],
      ),
    );
  }

  Widget _buildWarehouseField(
    BuildContext context,
    String label,
    String value,
  ) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF0F172A) : theme.scaffoldBackgroundColor,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: header8.copyWith(
                    color: ThemeColor.slate500,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: header4.copyWith(
                    color: isDark
                        ? theme.colorScheme.onSurface
                        : ThemeColor.slate800,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          GestureDetector(
            onTap: () {
              Clipboard.setData(ClipboardData(text: value)).then((_) {
                Get.snackbar(
                  'Copied to clipboard',
                  '$label: $value',
                  snackPosition: SnackPosition.BOTTOM,
                  backgroundColor: isDark
                      ? const Color(0xFF1E293B)
                      : ThemeColor.white,
                  colorText: isDark ? ThemeColor.white : ThemeColor.slate900,
                  margin: const EdgeInsets.all(20),
                  duration: const Duration(seconds: 1),
                  icon: const Icon(
                    Icons.check_circle_rounded,
                    color: ThemeColor.success,
                  ),
                  boxShadows: [
                    BoxShadow(
                      color: ThemeColor.black.withOpacity(0.1),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                );
              });
            },
            child: Icon(
              Icons.copy_rounded,
              size: 18,
              color: Colors.blue.withOpacity(0.8),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecentOrdersSection(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final orderController = Get.put(OrderController(), tag: 'profile_orders');

    return _buildSectionCard(
      context: context,
      title: 'Recent Orders',
      icon: Icons.shopping_bag_rounded,
      iconColor: ThemeColor.pink500,
      trailing: GestureDetector(
        onTap: () {
          Get.find<MainController>().changeIndex(2);
          Get.back();
        },
        child: Text(
          'View All →',
          style: header6.copyWith(
            color: ThemeColor.indigo500,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      content: Obx(() {
        if (orderController.isLoading.value) {
          return const Center(child: CircularProgressIndicator());
        }
        final orders = orderController.orders.take(3).toList();
        if (orders.isEmpty) {
          return Column(
            children: [
              Icon(
                Icons.shopping_bag_outlined,
                size: 48,
                color: ThemeColor.slate300,
              ),
              const SizedBox(height: 12),
              Text(
                'No orders yet',
                style: header6.copyWith(color: ThemeColor.slate400),
              ),
            ],
          );
        }
        return Column(
          children: orders.map((order) {
            // Use statusLabel for display/logic, NOT the raw status code
            final displayStatus = order.statusLabel;
            final isDelivered =
                displayStatus.toLowerCase().contains('deliver') &&
                !displayStatus.toLowerCase().contains('fail');
            final isFailed =
                displayStatus.toLowerCase().contains('fail') ||
                displayStatus.toLowerCase().contains('cancel');
            final statusColor = isDelivered
                ? ThemeColor.green800
                : isFailed
                ? Colors.red[800]!
                : ThemeColor.amber800;
            final statusBg = isDelivered
                ? ThemeColor.green500.withOpacity(0.15)
                : isFailed
                ? Colors.red.withOpacity(0.12)
                : ThemeColor.amber500.withOpacity(0.15);

            final hasLink =
                order.productLink != null && order.productLink!.isNotEmpty;

            return GestureDetector(
              onTap: () {
                if (hasLink) {
                  Get.to(
                    () => WebViewScreen(
                      url: order.productLink!,
                      title: order.items.isNotEmpty
                          ? order.items.first
                          : 'Merowish Order',
                    ),
                  );
                }
              },
              child: Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: isDark
                      ? const Color(0xFF0F172A)
                      : theme.scaffoldBackgroundColor,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          child: CachedNetworkImage(
                            imageUrl: order.thumbnailUrl,
                            width: 44,
                            height: 44,
                            fit: BoxFit.cover,
                            placeholder: (context, url) => Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: isDark
                                    ? ThemeColor.indigo500.withOpacity(0.1)
                                    : ThemeColor.indigo50,
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: const Center(
                                child: SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                ),
                              ),
                            ),
                            errorWidget: (context, url, error) => Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: isDark
                                    ? ThemeColor.indigo500.withOpacity(0.1)
                                    : ThemeColor.indigo50,
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: const Icon(
                                Icons.shopping_bag_rounded,
                                size: 18,
                                color: ThemeColor.indigo500,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                order.items.isNotEmpty
                                    ? order.items.first
                                    : 'Merowish Order',
                                style: header5.copyWith(
                                  color: theme.colorScheme.onSurface,
                                  fontWeight: FontWeight.bold,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${order.orderCode} • ${order.orderDate}',
                                style: header7.copyWith(
                                  color: ThemeColor.slate500,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (hasLink)
                          const Icon(
                            Icons.arrow_forward_ios_rounded,
                            size: 14,
                            color: ThemeColor.slate300,
                          ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'रु. ${order.totalNpr.toStringAsFixed(0)}',
                          style: header4.copyWith(
                            color: theme.colorScheme.onSurface,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: statusBg,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            displayStatus,
                            style: header8.copyWith(
                              color: statusColor,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        );
      }),
    );
  }

  Widget _buildWishlistSection(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final wishlistController = Get.put(WishlistController());

    return _buildSectionCard(
      context: context,
      title: 'My Wishlist',
      icon: Icons.favorite_rounded,
      iconColor: ThemeColor.primary,
      trailing: GestureDetector(
        onTap: () => Get.to(() => const WishlistScreen()),
        child: Text(
          'Show All →',
          style: header6.copyWith(
            color: ThemeColor.indigo500,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      content: Obx(() {
        final items = wishlistController.wishlistItems.take(2).toList();
        if (items.isEmpty) {
          return Column(
            children: [
              Icon(
                Icons.favorite_border_rounded,
                size: 48,
                color: ThemeColor.slate300,
              ),
              const SizedBox(height: 12),
              Text(
                'No saved items yet',
                style: header6.copyWith(color: ThemeColor.slate400),
              ),
            ],
          );
        }
        return Column(
          children: items.map((item) {
            return GestureDetector(
              onTap: () => Get.to(
                () => WebViewScreen(
                  url: item.productUrl,
                  title: item.title,
                  isQuickOrder: true,
                ),
              ),
              child: Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: isDark
                      ? const Color(0xFF0F172A)
                      : theme.scaffoldBackgroundColor,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: isDark ? Colors.white10 : ThemeColor.slate100,
                  ),
                ),
                child: Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: CachedNetworkImage(
                        imageUrl: item.imageUrl,
                        width: 50,
                        height: 50,
                        fit: BoxFit.cover,
                        placeholder: (context, url) =>
                            Container(color: ThemeColor.slate100),
                        errorWidget: (context, url, err) => Container(
                          color: ThemeColor.slate100,
                          child: const Icon(
                            Icons.image_not_supported_outlined,
                            size: 20,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.title,
                            style: header6.copyWith(
                              fontWeight: FontWeight.w500,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            item.price == 'TBD'
                                ? 'Price: TBD'
                                : '₹ ${item.price}',
                            style: header7.copyWith(
                              color: ThemeColor.primary,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.arrow_forward_ios,
                      size: 14,
                      color: ThemeColor.slate300,
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        );
      }),
    );
  }

  Widget _buildSettingsSection(
    BuildContext context,
    AuthController controller,
    ThemeController themeController,
  ) {
    return _buildSectionCard(
      context: context,
      title: 'Settings',
      icon: Icons.settings_rounded,
      content: Column(
        children: [
          _buildSettingsTile(
            context,
            Icons.notifications_rounded,
            'Notifications',
            onTap: () => Get.to(() => const NotificationScreen()),
          ),
          _buildDivider(context),
          _buildSettingsTile(
            context,
            Icons.security_rounded,
            'Password & Security',
            onTap: () => Get.to(() => const PasswordSecurityScreen()),
          ),
          _buildDivider(context),
          _buildSettingsTile(
            context,
            Icons.card_giftcard_rounded,
            'Refer & Earn',
            onTap: () => Get.to(() => const ReferAndEarnScreen()),
          ),
          _buildDivider(context),
          _buildSettingsTile(
            context,
            Icons.dark_mode_rounded,
            'Dark Mode',
            trailing: Obx(
              () => Switch(
                value: themeController.isDarkMode,
                onChanged: (v) => themeController.switchTheme(),
                activeTrackColor: ThemeColor.indigo500,
              ),
            ),
          ),
          _buildDivider(context),
          _buildSettingsTile(
            context,
            Icons.help_outline_rounded,
            'Help & Support',
            onTap: () => Get.to(() => const HelpSupportScreen()),
          ),
          _buildDivider(context),
          _buildSettingsTile(
            context,
            Icons.logout_rounded,
            'Logout',
            isDestructive: true,
            onTap: () => controller.logout(),
          ),
          _buildDivider(context),
          _buildSettingsTile(
            context,
            Icons.delete_forever_rounded,
            'Delete Account',
            isDestructive: true,
            onTap: () => controller.deleteAccount(),
          ),
        ],
      ),
    );
  }

  Widget _buildDivider(BuildContext context) {
    return Divider(
      height: 1,
      thickness: 1,
      color: Theme.of(context).brightness == Brightness.dark
          ? ThemeColor.white.withOpacity(0.05)
          : Theme.of(context).dividerColor.withOpacity(0.5),
    );
  }

  Widget _buildSettingsTile(
    BuildContext context,
    IconData icon,
    String label, {
    Widget? trailing,
    bool isDestructive = false,
    VoidCallback? onTap,
  }) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final color = isDestructive ? ThemeColor.error : ThemeColor.indigo500;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: isDestructive
                    ? ThemeColor.white
                    : (isDark
                          ? ThemeColor.indigo500.withOpacity(0.1)
                          : ThemeColor.indigo50),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, size: 20, color: color),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                label,
                style: header4.copyWith(
                  color: isDestructive ? color : theme.colorScheme.onSurface,
                  fontWeight: isDestructive ? FontWeight.bold : FontWeight.w500,
                ),
              ),
            ),
            trailing ??
                const Icon(
                  Icons.chevron_right_rounded,
                  size: 20,
                  color: ThemeColor.slate300,
                ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionCard({
    required BuildContext context,
    required String title,
    required IconData icon,
    Color? iconColor,
    Widget? trailing,
    required Widget content,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark
            ? const Color(0xFF121B2B)
            : Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: ThemeColor.black.withOpacity(isDark ? 0.3 : 0.03),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(
                    icon,
                    size: 20,
                    color: iconColor ?? ThemeColor.indigo500,
                  ),
                  const SizedBox(width: 12),
                  Text(
                    title,
                    style: header3.copyWith(
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                ],
              ),
              trailing ?? const SizedBox(),
            ],
          ),
          const SizedBox(height: 24),
          content,
        ],
      ),
    );
  }

  Widget _buildInfoTile(
    BuildContext context,
    IconData icon,
    String label,
    String value,
  ) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: isDark
                  ? const Color(0xFF0F172A)
                  : theme.scaffoldBackgroundColor,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(icon, size: 20, color: ThemeColor.indigo500),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: header8.copyWith(
                    color: isDark ? ThemeColor.slate400 : ThemeColor.slate500,
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: header4.copyWith(
                    color: isDark
                        ? theme.colorScheme.onSurface
                        : ThemeColor.slate800,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFooterLinks(BuildContext context) {
    return Column(
      children: [
        _buildFooterLink(
          'Terms & Conditions',
          () => launchUrl(
            Uri.parse('https://merowish.com.np/termsofuse'),
            mode: LaunchMode.externalApplication,
          ),
        ),
        _buildFooterLink(
          'Privacy Policy',
          () => launchUrl(
            Uri.parse('https://merowish.com.np/privacypolicy'),
            mode: LaunchMode.externalApplication,
          ),
        ),
        _buildFooterLink(
          'Return Policy',
          () => launchUrl(
            Uri.parse('https://merowish.com.np/returnpolicy'),
            mode: LaunchMode.externalApplication,
          ),
        ),
        _buildFooterLink(
          'About us',
          () => launchUrl(
            Uri.parse('https://merowish.com.np/aboutus'),
            mode: LaunchMode.externalApplication,
          ),
        ),
        _buildFooterLink(
          'Blogs',
          () => launchUrl(
            Uri.parse('https://merowish.com.np/blog'),
            mode: LaunchMode.externalApplication,
          ),
        ),
        _buildFooterLink(
          'Collaboration',
          () => launchUrl(
            Uri.parse('https://merowish.com.np/collaboration'),
            mode: LaunchMode.externalApplication,
          ),
        ),
      ],
    );
  }

  Widget _buildFooterLink(String label, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Text(
          label,
          style: header7.copyWith(
            color: ThemeColor.indigo500,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }
}
