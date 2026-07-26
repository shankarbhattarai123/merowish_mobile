import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:merowish/utils/theme_colors.dart';
import 'package:merowish/utils/styles.dart';
import 'package:merowish/core/common/widgets/web_view_screen.dart';
import 'package:webview_flutter/webview_flutter.dart';

class SearchResultsScreen extends StatefulWidget {
  final String query;
  const SearchResultsScreen({super.key, required this.query});

  @override
  State<SearchResultsScreen> createState() => _SearchResultsScreenState();
}

class _SearchResultsScreenState extends State<SearchResultsScreen> {
  late final WebViewController _webController;
  late final TextEditingController _searchTextController;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _searchTextController = TextEditingController(text: widget.query);
    _webController = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: (_) => setState(() => _isLoading = true),
          onPageFinished: (_) => setState(() => _isLoading = false),
          onNavigationRequest: (request) {
            final url = request.url;
            final lowerUrl = url.toLowerCase();

            String host = '';
            try {
              host = Uri.parse(url).host.toLowerCase();
            } catch (_) {}

            // Google Custom Search Engine loads various scripts, iframes, and ads.
            // We should only intercept actual product links and let Google CSE internals navigate normally.
            // We also filter out static media hosts/CDNs (like media-amazon) from being treated as products.
            final isGoogleOrAd = host.contains('google') ||
                host.contains('doubleclick') ||
                host.contains('googlesyndication') ||
                host.contains('gstatic') ||
                host.contains('adtrafficquality') ||
                host.endsWith('.goog') ||
                host.contains('pagead') ||
                host.contains('google-analytics') ||
                host.contains('adservice') ||
                host.contains('media-amazon') ||
                host.contains('images-amazon') ||
                host.contains('ssl-images-amazon') ||
                host.contains('cdn') ||
                host.contains('assets') ||
                host.contains('analytics');

            final isProductLink = (lowerUrl.startsWith('http://') || lowerUrl.startsWith('https://')) &&
                !isGoogleOrAd &&
                host.isNotEmpty;

            if (isProductLink) {
              Get.to(
                () => WebViewScreen(
                  url: url,
                  title: 'Product Details',
                  isQuickOrder: true,
                ),
              );
              return NavigationDecision.prevent;
            }
            return NavigationDecision.navigate;
          },
        ),
      )
      ..loadRequest(
        Uri.parse(
          'https://cse.google.com/cse?cx=f5204c9b50ae04b1f&q=${Uri.encodeComponent(widget.query)}',
        ),
      );
  }

  void _handleNewSearch(String val) {
    if (val.trim().isNotEmpty) {
      _webController.loadRequest(
        Uri.parse(
          'https://cse.google.com/cse?cx=f5204c9b50ae04b1f&q=${Uri.encodeComponent(val)}',
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text('Global Search Results', style: header4),
        centerTitle: true,
        elevation: 0,
        backgroundColor: Colors.white,
      ),
      body: Stack(
        children: [
          WebViewWidget(controller: _webController),
          if (_isLoading)
            const Center(
              child: CircularProgressIndicator(color: ThemeColor.primary),
            ),
        ],
      ),
    );
  }
}
