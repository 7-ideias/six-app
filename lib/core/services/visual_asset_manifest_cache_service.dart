import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'six_visual_assets_cache.dart';

class VisualAssetManifestCacheService {
  VisualAssetManifestCacheService._();

  static final VisualAssetManifestCacheService instance =
      VisualAssetManifestCacheService._();

  static const String _prefix = 'six_visual_manifest_v1';

  Future<Map<String, dynamic>?> load({
    required String kind,
    required String companyId,
    required String environment,
    String? assetsVersion,
  }) async {
    try {
      final SharedPreferences preferences =
          await SharedPreferences.getInstance();
      final String? raw = preferences.getString(
        _key(kind, companyId, environment),
      );
      if (raw == null || raw.isEmpty) return null;

      final dynamic decoded = jsonDecode(raw);
      if (decoded is! Map) return null;
      final Map<String, dynamic> envelope = Map<String, dynamic>.from(decoded);
      if (assetsVersion != null && envelope['assetsVersion'] != assetsVersion) {
        return null;
      }
      final dynamic payload = envelope['payload'];
      if (payload is! Map) return null;
      return Map<String, dynamic>.from(payload);
    } catch (error) {
      debugPrint('[VisualAssetsManifest] cache inválido: $error');
      return null;
    }
  }

  Future<bool> prefetchAndSave({
    required String kind,
    required String companyId,
    required String environment,
    required String assetsVersion,
    required Map<String, dynamic> payload,
    required Iterable<String> imageUrls,
    bool Function()? stillCurrent,
  }) async {
    final bool prefetched = await SixVisualAssetsCache.prefetchAll(imageUrls);
    if (!prefetched) return false;

    try {
      final SharedPreferences preferences =
          await SharedPreferences.getInstance();
      final Map<String, dynamic> envelope = <String, dynamic>{
        'environment': environment,
        'assetsVersion': assetsVersion,
        'savedAtUtc': DateTime.now().toUtc().toIso8601String(),
        'payload': payload,
      };
      if (stillCurrent != null && !stillCurrent()) return false;
      await preferences.setString(
        _key(kind, companyId, environment),
        jsonEncode(envelope),
      );
    } catch (error) {
      // Storage quota or private browsing must not block a valid response.
      debugPrint('[VisualAssetsManifest] Falha ao persistir: $error');
    }
    return true;
  }

  Future<void> remove({required String kind, required String companyId}) async {
    final SharedPreferences preferences = await SharedPreferences.getInstance();
    final String prefix =
        '${_prefix}_${kind.toLowerCase()}_'
        '${Uri.encodeComponent(companyId)}_';
    final List<String> keys = preferences
        .getKeys()
        .where((String key) => key.startsWith(prefix))
        .toList(growable: false);
    for (final String key in keys) {
      await preferences.remove(key);
    }
  }

  Future<void> clearCompany(String companyId) async {
    final SharedPreferences preferences = await SharedPreferences.getInstance();
    final String token = '_${Uri.encodeComponent(companyId)}_';
    final List<String> keys = preferences
        .getKeys()
        .where(
          (String key) => key.startsWith('${_prefix}_') && key.contains(token),
        )
        .toList(growable: false);
    for (final String key in keys) {
      await preferences.remove(key);
    }
  }

  String _key(String kind, String companyId, String environment) {
    return '${_prefix}_${kind.toLowerCase()}_'
        '${Uri.encodeComponent(companyId)}_'
        '${environment.toUpperCase()}';
  }
}
