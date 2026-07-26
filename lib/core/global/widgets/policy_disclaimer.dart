import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:merowish/utils/styles.dart';
import 'package:merowish/utils/theme_colors.dart';
import 'package:merowish/core/common/widgets/web_view_screen.dart';

class PolicyDisclaimer extends StatelessWidget {
  final bool centered;
  const PolicyDisclaimer({super.key, this.centered = true});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textStyle = header7.copyWith(
      color: ThemeColor.slate500,
      fontSize: 8, // Set to 8 for better readability while still being smaller as requested
    );
    final linkStyle = textStyle.copyWith(
      color: ThemeColor.indigo500,
      decoration: TextDecoration.underline,
    );

    return Container(
      width: double.infinity,
      alignment: centered ? Alignment.center : Alignment.centerLeft,
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: RichText(
        textAlign: centered ? TextAlign.center : TextAlign.left,
        text: TextSpan(
          style: textStyle,
          children: [
            const TextSpan(text: "By placing order, you agree to Merowish's "),
            TextSpan(
              text: 'Return Policy',
              style: linkStyle,
              recognizer: TapGestureRecognizer()
                ..onTap = () => Get.to(
                  () => const WebViewScreen(
                    url: 'https://merowish.com.np/returnpolicy',
                    title: 'Return Policy',
                    isGeneral: true,
                  ),
                ),
            ),
            const TextSpan(text: ' & '),
            TextSpan(
              text: 'terms of use',
              style: linkStyle,
              recognizer: TapGestureRecognizer()
                ..onTap = () => Get.to(
                  () => const WebViewScreen(
                    url: 'https://merowish.com.np/termsofuse',
                    title: 'Terms of Use',
                    isGeneral: true,
                  ),
                ),
            ),
            const TextSpan(text: '.'),
          ],
        ),
      ),
    );
  }
}
