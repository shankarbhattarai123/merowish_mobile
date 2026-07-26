import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:flutter_network_library/flutter_network_library.dart';
import 'package:merowish/core/auth/controller/auth_controller.dart';
import 'package:merowish/core/profile/controller/image_picker_controller.dart';
import 'package:merowish/core/profile/widgets/image_bottom_sheet.dart';
import 'package:merowish/utils/styles.dart';
import 'package:merowish/utils/theme_colors.dart';
import 'package:animate_do/animate_do.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final AuthController authController = Get.find<AuthController>();
  final ImagePickerController imagePickerController = Get.put(ImagePickerController());
  late TextEditingController _nameController;
  late TextEditingController _emailController;
  late TextEditingController _phoneController;
  late TextEditingController _dobController;
  String _selectedGender = 'Male';

  @override
  void initState() {
    super.initState();
    final user = authController.user.value;
    _nameController = TextEditingController(text: user?.fullName ?? '');
    _emailController = TextEditingController(text: user?.email ?? '');
    _phoneController = TextEditingController(text: user?.mobileNumber ?? '');
    _dobController = TextEditingController(text: user?.dateOfBirth ?? '');
    _selectedGender = user?.gender ?? 'Male';
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _dobController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: theme.scaffoldBackgroundColor,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded, color: theme.colorScheme.onSurface, size: 20),
          onPressed: () => Get.back(),
        ),
        title: Text(
          'Edit Profile',
          style: header3.copyWith(color: theme.colorScheme.onSurface),
        ),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            children: [
              const SizedBox(height: 32),
              
              // Profile Picture
              FadeInDown(
                child: Center(
                  child: Stack(
                    children: [
                      Obx(() => Container(
                        width: 120,
                        height: 120,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: ThemeColor.indigo500, width: 3),
                          gradient: const LinearGradient(
                            colors: [ThemeColor.indigo500, ThemeColor.pink500],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          image: (imagePickerController.fileName.value != null || (authController.user.value?.profilePictureUrl?.isNotEmpty ?? false))
                              ? DecorationImage(
                                  image: imagePickerController.fileName.value != null
                                      ? FileImage(imagePickerController.fileName.value!) as ImageProvider
                                      : CachedNetworkImageProvider(authController.user.value!.profilePictureUrl!),
                                  fit: BoxFit.cover,
                                )
                              : null,
                        ),
                        child: (imagePickerController.fileName.value == null && (authController.user.value?.profilePictureUrl?.isEmpty ?? true))
                            ? Center(
                                child: Text(
                                  _nameController.text.isNotEmpty 
                                    ? _nameController.text.split(' ').map((e) => e[0]).take(2).join('').toUpperCase()
                                    : 'JD',
                                  style: header1.copyWith(color: ThemeColor.white, fontSize: 32),
                                ),
                              )
                            : null,
                      )),
                      Positioned(
                        bottom: 0,
                        right: 0,
                        child: GestureDetector(
                          onTap: () {
                            showModalBottomSheet(
                              context: context,
                              backgroundColor: Colors.transparent,
                              builder: (context) => ImageBottomSheet(
                                onCamera: () {
                                  Get.back();
                                  imagePickerController.pickImageFromCamera();
                                },
                                onGallery: () {
                                  Get.back();
                                  imagePickerController.pickImageFromGallery();
                                },
                              ),
                            );
                          },
                          child: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: const BoxDecoration(
                              color: ThemeColor.indigo600,
                              shape: BoxShape.circle,
                            ),
                            child: Obx(() => imagePickerController.isUploading 
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                                )
                              : const Icon(Icons.camera_alt_rounded, color: Colors.white, size: 18),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              
              const SizedBox(height: 40),
              
              // Form Fields
              FadeInUp(
                child: Column(
                  children: [
                    _buildTextField(
                      label: 'Full Name',
                      controller: _nameController,
                      icon: Icons.person_outline_rounded,
                    ),
                    const SizedBox(height: 20),
                    _buildTextField(
                      label: 'Email Address',
                      controller: _emailController,
                      icon: Icons.email_outlined,
                      keyboardType: TextInputType.emailAddress,
                    ),
                    const SizedBox(height: 20),
                    _buildTextField(
                      label: 'Phone Number',
                      controller: _phoneController,
                      icon: Icons.phone_outlined,
                      keyboardType: TextInputType.phone,
                    ),
                    const SizedBox(height: 20),
                    _buildTextField(
                      label: 'Date of Birth',
                      controller: _dobController,
                      icon: Icons.calendar_today_outlined,
                      onTap: () async {
                        DateTime? pickedDate = await showDatePicker(
                          context: context,
                          initialDate: DateTime(1992, 5, 15),
                          firstDate: DateTime(1950),
                          lastDate: DateTime.now(),
                        );
                        if (pickedDate != null) {
                          setState(() {
                            _dobController.text = "${pickedDate.year}-${pickedDate.month.toString().padLeft(2, '0')}-${pickedDate.day.toString().padLeft(2, '0')}";
                          });
                        }
                      },
                    ),
                    const SizedBox(height: 20),
                    _buildGenderSelector(),
                  ],
                ),
              ),
              
              const SizedBox(height: 50),
              
              // Save Button
              FadeInUp(
                delay: const Duration(milliseconds: 200),
                child: _buildSaveButton(),
              ),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTextField({
    required String label,
    required TextEditingController controller,
    required IconData icon,
    bool enabled = true,
    TextInputType? keyboardType,
    VoidCallback? onTap,
  }) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: header6.copyWith(color: theme.colorScheme.onSurface.withOpacity(0.7)),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: controller,
          enabled: enabled,
          onTap: onTap,
          readOnly: onTap != null,
          keyboardType: keyboardType,
          style: header6.copyWith(color: theme.colorScheme.onSurface),
          decoration: InputDecoration(
            prefixIcon: Icon(icon, color: ThemeColor.indigo500, size: 20),
            filled: true,
            fillColor: isDark ? const Color(0xFF1E293B) : ThemeColor.slate50,
            disabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(color: theme.dividerColor.withOpacity(0.5)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(color: theme.dividerColor),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(color: ThemeColor.indigo500, width: 2),
            ),
            contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          ),
        ),
      ],
    );
  }



  Widget _buildGenderSelector() {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Gender',
          style: header6.copyWith(color: theme.colorScheme.onSurface.withOpacity(0.7)),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            _buildGenderOption('Male'),
            const SizedBox(width: 16),
            _buildGenderOption('Female'),
            const SizedBox(width: 16),
            _buildGenderOption('Other'),
          ],
        ),
      ],
    );
  }

  Widget _buildGenderOption(String gender) {
    final isSelected = _selectedGender == gender;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _selectedGender = gender),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            color: isSelected 
              ? ThemeColor.indigo500 
              : (isDark ? const Color(0xFF1E293B) : ThemeColor.slate50),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isSelected ? ThemeColor.indigo500 : theme.dividerColor,
            ),
          ),
          child: Center(
            child: Text(
              gender,
              style: header6.copyWith(
                color: isSelected ? Colors.white : theme.colorScheme.onSurface,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSaveButton() {
    return Container(
      width: double.infinity,
      height: 60,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [ThemeColor.indigo500, ThemeColor.pink500],
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: ThemeColor.indigo500.withOpacity(0.3),
            blurRadius: 15,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.transparent,
          shadowColor: Colors.transparent,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
        onPressed: () async {
          final newPhone = _phoneController.text.trim();
          final currentPhone =
              authController.user.value?.mobileNumber?.trim() ?? '';

          String sanitizedNew = newPhone.replaceAll(RegExp(r'\D'), '');
          String sanitizedCurrent = currentPhone.replaceAll(RegExp(r'\D'), '');
          if (sanitizedNew.length > 10) {
            sanitizedNew =
                sanitizedNew.substring(sanitizedNew.length - 10);
          }
          if (sanitizedCurrent.length > 10) {
            sanitizedCurrent =
                sanitizedCurrent.substring(sanitizedCurrent.length - 10);
          }

          final bool isPhoneChanged = sanitizedNew.isNotEmpty &&
              sanitizedCurrent.isNotEmpty &&
              sanitizedNew != sanitizedCurrent;

          if (isPhoneChanged) {
            EasyLoading.show(status: 'Sending OTP...');
            RESTExecutor(
              domain: 'auth',
              label: 'phone-confirmation-request',
              method: 'POST',
              successCallback: (res) {
                EasyLoading.dismiss();
                final Map? responseData =
                    res.data is Map ? res.data['data'] : null;
                String? registrationToken =
                    responseData?['registration_token'];
                int? resendAvailableIn =
                    responseData?['resend_available_in'];
                int? expiresIn = responseData?['expires_in'];

                Get.toNamed('/otp-verification', arguments: {
                  'mobileNumber': newPhone,
                  'flow': 'changePhone',
                  'registrationToken': registrationToken,
                  'resendAvailableIn': resendAvailableIn,
                  'expiresIn': expiresIn,
                  'pendingProfileData': {
                    'fullName': _nameController.text,
                    'mobileNumber': newPhone,
                    'email': _emailController.text,
                    'dateOfBirth': _dobController.text,
                    'gender': _selectedGender,
                    'profileImage': imagePickerController.fileName.value,
                  },
                });
              },
              errorCallback: (err) {
                EasyLoading.dismiss();
                final msg = err.error?['message'] ??
                    'Failed to send OTP to new phone number';
                Get.snackbar(
                  'OTP Error',
                  msg.toString(),
                  backgroundColor: const Color(0xFFFEF2F2),
                  colorText: const Color(0xFF991B1B),
                  snackPosition: SnackPosition.BOTTOM,
                );
              },
            ).execute(data: {'mobileNumber': newPhone});
            return;
          }

          EasyLoading.show(status: 'Updating profile...');
          try {
            await authController.updateProfile(
              fullName: _nameController.text,
              mobileNumber: _phoneController.text,
              email: _emailController.text,
              dateOfBirth: _dobController.text,
              gender: _selectedGender,
              profileImage: imagePickerController.fileName.value,
            );
            await authController.fetchUserData();
            imagePickerController.clearPickedImage();
            EasyLoading.dismiss();
            Get.back();
            Get.snackbar(
              'Success',
              'Profile updated successfully',
              backgroundColor: const Color(0xFFDCFCE7),
              colorText: const Color(0xFF15803D),
              icon: const Icon(Icons.check_circle_rounded,
                  color: Color(0xFF15803D)),
              snackPosition: SnackPosition.BOTTOM,
              margin: const EdgeInsets.all(20),
            );
          } catch (e) {
            EasyLoading.dismiss();
            final errorMsg = authController.extractErrorMessage(
              e,
              defaultMsg: 'Could not update profile. Please try again.',
            );
            Get.snackbar(
              'Update Failed',
              errorMsg,
              backgroundColor: const Color(0xFFFEF2F2),
              colorText: const Color(0xFF991B1B),
              icon: const Icon(Icons.error_outline_rounded,
                  color: Color(0xFF991B1B)),
              snackPosition: SnackPosition.BOTTOM,
              margin: const EdgeInsets.all(20),
              duration: const Duration(seconds: 4),
            );
          }
        },
        child: Text(
          'Save Changes',
          style: header4.copyWith(color: Colors.white, fontWeight: FontWeight.bold),
        ),
      ),
    );
  }

  String _getMonthName(int month) {
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return months[month - 1];
  }
}
