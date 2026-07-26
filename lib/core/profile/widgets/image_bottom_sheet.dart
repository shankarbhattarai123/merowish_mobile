import 'package:flutter/material.dart';
import 'package:merowish/utils/theme_colors.dart';
import 'package:merowish/utils/styles.dart';

class ImageBottomSheet extends StatelessWidget {
  const ImageBottomSheet({
    super.key,
    required this.onCamera,
    required this.onGallery,
  });

  final VoidCallback onCamera;
  final VoidCallback onGallery;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "Upload Image",
            style: header4.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Divider(color: Theme.of(context).dividerColor),
          const SizedBox(height: 16),
          Row(
            children: [
              _buildOption(
                context: context,
                label: "Camera",
                icon: Icons.camera_alt_rounded,
                onTap: onCamera,
              ),
              const SizedBox(width: 24),
              _buildOption(
                context: context,
                label: "Gallery",
                icon: Icons.photo_library_rounded,
                onTap: onGallery,
              ),
            ],
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _buildOption({
    required BuildContext context,
    required String label,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: ThemeColor.primary.withOpacity(0.1),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: ThemeColor.primary.withOpacity(0.2)),
            ),
            child: Icon(icon, color: ThemeColor.primary, size: 28),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            style: header6.copyWith(
              color: ThemeColor.primary,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}
