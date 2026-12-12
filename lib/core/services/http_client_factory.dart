import 'connection_client.dart';
import 'connection_monitor.dart';
import 'package:http/http.dart' as http;

import 'http_client_factory_stub.dart'
    if (dart.library.html) 'http_client_factory_web.dart';
import 'session_refreshing_http_client.dart';
import 'billing_http_client.dart';

UnauthorizedTokenRefreshHandler? _unauthorizedTokenRefreshHandler;

void registerUnauthorizedTokenRefreshHandler(
  UnauthorizedTokenRefreshHandler handler,
) {
  _unauthorizedTokenRefreshHandler = handler;
}

http.Client createHttpClient() {
  return BillingHttpClient(
    SessionRefreshingHttpClient(
      inner: ConnectionClient(createPlatformHttpClient(), ConnectionMonitor.instance),
      refreshHandler: () => _unauthorizedTokenRefreshHandler,
    ),
  );
}
