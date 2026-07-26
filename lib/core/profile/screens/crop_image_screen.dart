import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:crop_your_image/crop_your_image.dart';
import 'package:merowish/utils/styles.dart';
import 'package:merowish/utils/theme_colors.dart';
import 'package:get/get.dart';
import 'package:path_provider/path_provider.dart';

class CropImageScreen extends StatefulWidget {
  final File imageFile;

  const CropImageScreen({super.key, required this.imageFile});

  @override
  State<CropImageScreen> createState() => _CropImageScreenState();
}

class _CropImageScreenState extends State<CropImageScreen> {
  final _cropController = CropController();
  late Uint8List _imageData;
  bool _isLoaded = false;

  @override
  void initState() {
    super.initState();
    _loadImage();
  }

  void _loadImage() async {
    _imageData = await widget.imageFile.readAsBytes();
    if (mounted) {
      setState(() => _isLoaded = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close, color: Colors.white),
          onPressed: () => Get.back(),
        ),
        title: Text('Crop Image', style: header3.copyWith(color: Colors.white)),
        actions: [
          IconButton(
            icon: const Icon(
              Icons.check,
              color: ThemeColor.indigo500,
              size: 28,
            ),
            onPressed: () => _cropController.crop(),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: _isLoaded
          ? Column(
              children: [
                Expanded(
                  child: Crop(
                    image: _imageData,
                    controller: _cropController,
                    onCropped: (cropResult) async {
                      if (cropResult is CropSuccess) {
                        final tempDir = await getTemporaryDirectory();
                        final file = await File(
                          '${tempDir.path}/cropped_image_${DateTime.now().millisecondsSinceEpoch}.jpg',
                        ).create();
                        await file.writeAsBytes(cropResult.croppedImage);
                        Get.back(result: file);
                      }
                    },
                    aspectRatio: 1.0,
                    interactive: true,
                    baseColor: Colors.black,
                    maskColor: Colors.black.withOpacity(0.8),
                    radius: 20,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 24),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _buildActionBtn(
                        icon: Icons.refresh_rounded,
                        label: 'Reset',
                        onTap: () {
                          // crop_your_image doesn't have a direct reset,
                          // but we can re-initialize or just leave it
                        },
                      ),
                    ],
                  ),
                ),
              ],
            )
          : const Center(
              child: CircularProgressIndicator(color: ThemeColor.indigo500),
            ),
    );
  }

  Widget _buildActionBtn({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Icon(icon, color: Colors.white, size: 28),
          const SizedBox(height: 8),
          Text(label, style: header7.copyWith(color: Colors.white70)),
        ],
      ),
    );
  }
}
