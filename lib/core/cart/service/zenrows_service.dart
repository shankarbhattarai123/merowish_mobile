import 'dart:convert';
import 'package:http/http.dart' as http;

class ZenrowsService {
  final String apiKey;

  ZenrowsService({required this.apiKey});

  Future<Map<String, dynamic>?> scrapeProduct(String url) async {
    final baseUrl = 'https://api.zenrows.com/v1/';
    final cleanUrl = url.toLowerCase();
    final needsJs = cleanUrl.contains('myntra') ||
        cleanUrl.contains('ajio') ||
        cleanUrl.contains('meesho') ||
        cleanUrl.contains('nykaa');

    final params = {
      'apikey': apiKey,
      'url': url,
      'autoparse': 'true',
      'premium_proxy': 'true',
      if (needsJs) ...{
        'js_render': 'true',
        'wait': '2000',
      },
    };

    try {
      final uri = Uri.parse(baseUrl).replace(queryParameters: params);
      final response = await http.get(uri);

      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        print('Zenrows Error: ${response.statusCode} - ${response.body}');
        return null;
      }
    } catch (e) {
      print('Zenrows Exception: $e');
      return null;
    }
  }
}
