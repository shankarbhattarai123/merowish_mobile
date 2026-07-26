import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Renders a store/brand logo from a URL, handling both SVG and raster formats.
/// Falls back to showing the first letter of [fallbackLabel] if loading fails.
class StoreLogo extends StatelessWidget {
  final String logoUrl;
  final String fallbackLabel;
  final double size;
  final Color fallbackBgColor;
  final bool shapeCircle;
  final Border? fallbackBorder;

  const StoreLogo({
    super.key,
    required this.logoUrl,
    required this.fallbackLabel,
    this.size = 56,
    this.fallbackBgColor = const Color(0xFFE2E8F0),
    this.shapeCircle = false,
    this.fallbackBorder,
  });

  bool get _isSvg {
    final lower = logoUrl.toLowerCase();
    return lower.endsWith('.svg') || lower.contains('.svg?');
  }

  Widget _fallback() => Container(
    decoration: BoxDecoration(
      shape: shapeCircle ? BoxShape.circle : BoxShape.rectangle,
      color: fallbackBgColor,
      border: fallbackBorder,
    ),
    child: Center(
      child: Text(
        fallbackLabel.isNotEmpty ? fallbackLabel[0].toUpperCase() : '?',
        style: TextStyle(
          fontSize: size * 0.4,
          fontWeight: FontWeight.bold,
          color: Colors.grey[600],
        ),
      ),
    ),
  );

  Widget _placeholder() => Container(
    decoration: BoxDecoration(
      shape: shapeCircle ? BoxShape.circle : BoxShape.rectangle,
      color: fallbackBgColor,
      border: fallbackBorder,
    ),
  );

  @override
  Widget build(BuildContext context) {
    if (logoUrl.isEmpty) return _fallback();

    if (_isSvg) {
      return SvgPicture.network(
        logoUrl,
        width: size,
        height: size,
        fit: BoxFit.contain,
        placeholderBuilder: (_) => _placeholder(),
      );
    }

    return CachedNetworkImage(
      imageUrl: logoUrl,
      width: size,
      height: size,
      fit: BoxFit.contain,
      placeholder: (context, url) => _placeholder(),
      errorWidget: (context, url, error) => _fallback(),
    );
  }
}
