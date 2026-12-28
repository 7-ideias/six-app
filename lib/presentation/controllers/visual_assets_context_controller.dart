import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../../core/services/perfil_negocio_change_service.dart';
import '../../core/services/perfil_negocio_service.dart';
import '../../core/services/visual_asset_manifest_cache_service.dart';
import '../../core/services/visual_asset_sync_service.dart';
import '../../providers/empresa_provider.dart';

/// The global version signals a possible change. Only the company-specific
/// response identifies which slots actually changed.
abstract class VisualAssetsContextController<T extends Object>
    extends ChangeNotifier {
  VisualAssetsContextController({
    required this.kind,
    required this.enabled,
    PerfilNegocioService? perfilNegocioService,
    EmpresaProvider? empresaProvider,
    VisualAssetSyncService? visualAssetSyncService,
    VisualAssetManifestCacheService? manifestCacheService,
  }) : service = perfilNegocioService ?? PerfilNegocioService(),
       _company = empresaProvider ?? EmpresaProvider(),
       _sync = visualAssetSyncService ?? VisualAssetSyncService.instance,
       _cache =
           manifestCacheService ?? VisualAssetManifestCacheService.instance;

  final String kind;
  final bool enabled;
  final PerfilNegocioService service;
  final EmpresaProvider _company;
  final VisualAssetSyncService _sync;
  final VisualAssetManifestCacheService _cache;
  StreamSubscription<void>? _versions;
  StreamSubscription<String>? _profiles;
  Object? _previousCompany;
  String? _companyId;
  String? get companyId => _companyId;
  String? _environment;
  int _generation = 0;
  bool _disposed = false;
  T? _assets;
  T? get assets => _assets;
  bool _loading = false;
  bool get loading => _loading;

  Future<T> resolve(String company);
  T decode(Map<String, dynamic> payload);
  Map<String, dynamic> encode(T value);
  Iterable<String> urls(T value);

  void initialize() {
    if (!enabled || _disposed || _versions != null) return;
    _loading = true;
    _previousCompany = _company.empresa;
    _company.addListener(_companyChanged);
    _versions = _sync.changes.listen((_) => unawaited(refresh()));
    _profiles = PerfilNegocioChangeService.instance.changes.listen((id) {
      if (id == _companyId) unawaited(refresh());
    });
    _start();
  }

  void _start() {
    final generation = _generation;
    scheduleMicrotask(() {
      if (!_disposed && generation == _generation) {
        unawaited(_load(restore: true));
      }
    });
  }

  void _companyChanged() {
    final next = _company.empresa;
    if (_disposed || (next != null && identical(next, _previousCompany))) {
      return;
    }
    _previousCompany = next;
    ++_generation;
    _companyId = null;
    _assets = null;
    _loading = next != null;
    notifyListeners();
    if (next != null) _start();
  }

  Future<void> refresh() => _load(restore: false);

  Future<void> _load({required bool restore}) async {
    if (_disposed || !enabled) return;
    final generation = ++_generation;
    bool current() => !_disposed && generation == _generation;
    try {
      final id = await service.empresaAtual();
      if (!current()) return;
      await _sync.restoreLocalState();
      if (!current()) return;
      final env = _sync.environment;
      if (_assets != null && (_companyId != id || _environment != env)) {
        _assets = null;
        _loading = true;
        notifyListeners();
      }
      _companyId = id;
      _environment = env;
      if (restore && env != null) {
        try {
          final saved = await _cache.load(
            kind: kind,
            companyId: id,
            environment: env,
          );
          if (!current()) return;
          if (saved != null) _publish(decode(saved));
        } catch (error) {
          debugPrint('[$kind] Cache indisponível: $error');
        }
      }
      if (!current()) return;
      if (restore) await _sync.initialize();
      if (!current()) return;
      // Reconcile the profile even when the global catalog is unchanged.
      final version = _sync.version;
      final environment = _sync.environment;
      final result = await resolve(id);
      if (!current()) return;
      final previous = _assets;
      final payload = encode(result);
      if (previous != null &&
          jsonEncode(encode(previous)) == jsonEncode(payload)) {
        return;
      }
      _environment = environment;
      if (previous == null) _publish(result);
      if (environment != null && version != null) {
        final known = previous == null ? <String>{} : urls(previous).toSet();
        final ready = await _cache.prefetchAndSave(
          kind: kind,
          companyId: id,
          environment: environment,
          assetsVersion: version,
          payload: payload,
          imageUrls:
              kIsWeb && previous == null
                  ? const []
                  : urls(result).where((url) => !known.contains(url)),
          stillCurrent: current,
        );
        if (!current() ||
            (!ready && previous != null && urls(result).isNotEmpty)) {
          return;
        }
      }
      if (current() && previous != null) _publish(result);
    } catch (error) {
      if (!current()) return;
      debugPrint('[$kind] Falha ao atualizar imagens: $error');
      if (error is PerfilNegocioException &&
          (error.statusCode == 401 ||
              error.statusCode == 403 ||
              error.code == 'CONTEXTO_EMPRESA_ALTERADO')) {
        _assets = null;
        _companyId = null;
      } else if (_assets != null) {
        return;
      }
      _loading = false;
      notifyListeners();
    }
  }

  void _publish(T value) {
    _assets = value;
    _loading = false;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    if (_versions != null) _company.removeListener(_companyChanged);
    _versions?.cancel();
    _profiles?.cancel();
    service.dispose();
    super.dispose();
  }
}
