import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:merowish/models/google_search_model.dart';

class GoogleSearchService {
  final String cx = 'f5204c9b50ae04b1f';
  final String zenRowsKey = '8b6c7234f9f6940132e4f84756d4445cae8ef15c';

  String? _cachedToken;
  DateTime? _tokenFetchedAt;

  bool get _isTokenStale =>
      _cachedToken == null ||
      _tokenFetchedAt == null ||
      DateTime.now().difference(_tokenFetchedAt!).inMinutes > 20;

  // ─────────────────────────────────────────────────────────
  // TOKEN: Fetched directly — no ZenRows needed.
  // The token is embedded in the plain HTML of the CSE page.
  // ─────────────────────────────────────────────────────────
  Future<String?> _fetchToken({bool force = false}) async {
    if (!force && !_isTokenStale) {
      debugPrint('[GSS] Using cached token: $_cachedToken');
      return _cachedToken;
    }

    // These URLs all return the token in plain HTML/JS — no rendering needed
    final candidates = [
      // The CSE widget iframe page — token is always here in a <script>
      'https://cse.google.com/cse?cx=$cx',
      // Alternate: the element JS — sometimes has it without rendering
      'https://cse.google.com/cse/element/v1?rsz=filtered_cse&num=1&hl=en&source=gcsc&cx=$cx&q=a',
    ];

    for (final url in candidates) {
      final token = await _directFetchToken(url);
      if (token != null) {
        _cachedToken = token;
        _tokenFetchedAt = DateTime.now();
        debugPrint('[GSS] Token acquired from $url → $token');
        return token;
      }
    }

    debugPrint('[GSS] Token fetch failed from all sources.');
    return null;
  }

  Future<String?> _directFetchToken(String url) async {
    try {
      debugPrint('[GSS] Fetching token from: $url');

      final response = await http
          .get(
            Uri.parse(url),
            headers: {
              'User-Agent':
                  'Mozilla/5.0 (Windows NT 10.0; Win64; x64) '
                  'AppleWebKit/537.36 (KHTML, like Gecko) '
                  'Chrome/124.0.0.0 Safari/537.36',
              'Accept':
                  'text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8',
              'Accept-Language': 'en-US,en;q=0.9',
              'Referer': 'https://www.google.com/',
            },
          )
          .timeout(const Duration(seconds: 10));

      debugPrint('[GSS] Direct token fetch status: ${response.statusCode}');

      if (response.statusCode != 200) return null;

      final body = response.body;

      // Pattern 1: "cse_token": "abc..."   (JSON style)
      final p1 = RegExp(r'"cse_token"\s*:\s*"([^"]+)"').firstMatch(body);
      if (p1 != null) return p1.group(1);

      // Pattern 2: cse_token: 'abc...'   (JS object style)
      final p2 = RegExp(r"cse_token\s*:\s*'([^']+)'").firstMatch(body);
      if (p2 != null) return p2.group(1);

      // Pattern 3: cse_tok=abc...& (URL query param embedded in HTML/script)
      final p3 = RegExp(
        r'cse_tok[=%3D]+([A-Za-z0-9_\-]{10,})',
      ).firstMatch(body);
      if (p3 != null) return p3.group(1);

      debugPrint(
        '[GSS] No token pattern matched. '
        'Preview: ${body.substring(0, body.length.clamp(0, 500))}',
      );
    } catch (e) {
      debugPrint('[GSS] Direct token fetch error: $e');
    }
    return null;
  }

  // ─────────────────────────────────────────────────────────
  // SEARCH: Uses ZenRows only for the actual search request
  // ─────────────────────────────────────────────────────────
  Future<List<GoogleSearchResult>> search(String query) async {
    final token = await _fetchToken();
    if (token == null) return [];

    final results = await _doSearch(query: query, token: token);

    // null = token rejected → refresh once and retry
    if (results == null) {
      debugPrint('[GSS] Token rejected, refreshing...');
      final fresh = await _fetchToken(force: true);
      if (fresh == null) return [];
      return await _doSearch(query: query, token: fresh) ?? [];
    }

    return results;
  }

  Future<List<GoogleSearchResult>?> _doSearch({
    required String query,
    required String token,
  }) async {
    try {
      final googleUri = Uri.parse('https://cse.google.com/cse/element/v1')
          .replace(
            queryParameters: {
              'rsz': 'filtered_cse',
              'num': '10',
              'hl': 'en',
              'source': 'gcsc',
              'cx': cx,
              'q': query,
              'cse_tok': token,
              'gl': 'in',
              'callback': 'google.search.cse.api',
            },
          );

      // ZenRows only for the search call (bypasses geo/IP restrictions)
      final zenRowsUrl = Uri.parse('https://api.zenrows.com/v1/').replace(
        queryParameters: {
          'apikey': zenRowsKey,
          'url': googleUri.toString(),
          'premium_proxy': 'true',
          'proxy_country': 'in',
          'custom_headers': 'true',
          'js_render': 'false', // JSONP response — no JS rendering needed
        },
      );

      final response = await http
          .get(
            zenRowsUrl,
            headers: {
              'Referer': 'https://cse.google.com/cse?cx=$cx',
              'Accept': 'application/json, text/javascript, */*',
              'User-Agent':
                  'Mozilla/5.0 (Windows NT 10.0; Win64; x64) '
                  'AppleWebKit/537.36 (KHTML, like Gecko) '
                  'Chrome/124.0.0.0 Safari/537.36',
            },
          )
          .timeout(const Duration(seconds: 15));

      debugPrint('[GSS] Search status: ${response.statusCode}');

      if (response.statusCode == 200) {
        String body = response.body.trim();

        // HTML response = bad token
        if (body.toLowerCase().startsWith('<!doctype') ||
            body.startsWith('<html')) {
          debugPrint('[GSS] Got HTML — token likely expired.');
          _cachedToken = null;
          return null;
        }

        // Strip JSONP wrapper
        if (body.startsWith('google.search.cse.api(')) {
          body = body.substring('google.search.cse.api('.length);
          if (body.endsWith(');')) {
            body = body.substring(0, body.length - 2);
          } else if (body.endsWith(')')) {
            body = body.substring(0, body.length - 1);
          }
        }

        final data = json.decode(body) as Map<String, dynamic>;

        if (data.containsKey('error')) {
          debugPrint('[GSS] API error in response: ${data['error']}');
          _cachedToken = null;
          return null;
        }

        final items = data['results'] as List? ?? [];
        debugPrint('[GSS] ${items.length} results for "$query"');
        return items
            .map((e) => GoogleSearchResult.fromJson(e as Map<String, dynamic>))
            .toList();
      } else if (response.statusCode == 403 || response.statusCode == 422) {
        _cachedToken = null;
        return null; // Trigger retry
      }

      return [];
    } catch (e) {
      debugPrint('[GSS] _doSearch exception: $e');
      return [];
    }
  }

  void invalidateToken() {
    _cachedToken = null;
    _tokenFetchedAt = null;
  }
}
