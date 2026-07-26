import 'package:flutter/material.dart';
import 'package:merowish/utils/styles.dart';
import 'package:merowish/utils/theme_colors.dart';

class AppButton extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  final bool isLoading;
  final double height;
  final double? width;
  final double borderRadius;
  final Color? backgroundColor;
  final Gradient? gradient;
  final Color? textColor;
  final Widget? icon;
  final EdgeInsetsGeometry? padding;
  final TextStyle? textStyle;

  const AppButton({
    super.key,
    required this.label,
    required this.onTap,
    this.isLoading = false,
    this.height = 50,
    this.width = double.infinity,
    this.borderRadius = 20,
    this.backgroundColor,
    this.gradient,
    this.textColor,
    this.icon,
    this.padding,
    this.textStyle,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isEnabled = onTap != null && !isLoading;

    final bgColor =
        backgroundColor ??
        (isEnabled
            ? ThemeColor.indigo500
            : (isDark ? const Color(0xFF1E293B) : const Color(0xFFDCE3F2)));

    final txtColor =
        textColor ??
        (isEnabled
            ? Colors.white
            : (isDark ? ThemeColor.slate500 : ThemeColor.slate400));

    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: gradient == null ? bgColor : null,
        gradient: isEnabled ? gradient : null,
        borderRadius: BorderRadius.circular(borderRadius),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: isEnabled ? onTap : null,
          borderRadius: BorderRadius.circular(borderRadius),
          child: Padding(
            padding: padding ?? EdgeInsets.zero,
            child: Center(
              child: isLoading
                  ? SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(txtColor),
                      ),
                    )
                  : Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (icon != null) ...[icon!, const SizedBox(width: 8)],
                        Text(
                          label,
                          style:
                              textStyle ??
                              header4.copyWith(
                                color: txtColor,
                                fontWeight: FontWeight.bold,
                              ),
                        ),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
