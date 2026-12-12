import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import '../config/app_config.dart';
import 'auth_service.dart';
import 'http_client_factory.dart';
import 'six_visual_assets_cache.dart';
import 'visual_asset_sync_service.dart';
import 'web_visual_asset_cache.dart';

/// Fetch only while connected. The blocker must never depend on the network.
class ConnectionArt {
  static final instance = ConnectionArt();
  Uint8List? bytes;
  StreamSubscription<void>? _changes;
  int _version = 0;

  void clear() {
    _version++;
    bytes = null;
    _changes?.cancel();
    _changes = null;
  }

  void bind(String? company) {
    clear();
    if (company == null) return;
    final sync = VisualAssetSyncService.instance;
    _changes = sync.changes.listen((_) => _load(company));
    unawaited(sync.initialize());
    unawaited(_load(company));
  }

  Future<void> _load(String company) async {
    final version = ++_version;
    final client = createHttpClient();
    try {
      final auth = AuthService();
      final token = await auth.getAccessToken();
      if (token == null ||
          version != _version ||
          await auth.getEmpresaId() != company) {
        return;
      }
      final response = await client
          .get(
            Uri.parse(
              '${AppConfig.baseUrl}/private/api/pdv/selecao/assets/connection?plataforma=${kIsWeb ? "WEB" : "MOBILE"}',
            ),
            headers: {
              'Authorization': 'Bearer $token',
              'idUnicoDaEmpresa': company,
            },
          )
          .timeout(const Duration(seconds: 10));
      if (version != _version || response.statusCode != 200) return;
      final url = jsonDecode(response.body)['OFFLINE'] as String?;
      if (url == null) {
        bytes = null;
        return;
      }
      final uri = Uri.parse(url);
      if (uri.scheme != 'https' &&
          !(uri.scheme == 'http' &&
              ['localhost', '127.0.0.1'].contains(uri.host))) {
        return;
      }
      final data =
          kIsWeb
              ? await loadWebVisualAsset(url)
              : await (await SixVisualAssetsCache.instance.getSingleFile(
                url,
              )).readAsBytes();
      if (version == _version) bytes = data;
    } catch (_) {
      // Optional illustration. Keep the embedded icon available.
    } finally {
      client.close();
    }
  }
}
