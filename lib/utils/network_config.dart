import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_network_library/authenticator.dart';
import 'package:flutter_network_library/config.dart';

final config = NetworkConfig(
  scheme: NetworkScheme.https,
  host: 'merowish.com.np',
  clearCacheOnLogout: true,
  cacheForSeconds: kIsWeb ? 0 : 10,
  timeoutSeconds: 60,
  authHeaderFormatter: (accessToken) {
    return {
      'Authorization': 'Bearer $accessToken',
      'Accept': 'application/json',
      'X-Requested-With': 'XMLHttpRequest',
    };
  },
  authDomain: 'auth',
  loginLabel: 'login',
  authResponseFormatter: (data) =>
      AuthTokenObject(accessToken: data['access_token']),
);
