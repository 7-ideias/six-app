import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../core/services/perfil_negocio_change_service.dart';
import '../core/services/perfil_negocio_service.dart';
import '../core/services/visual_asset_manifest_cache_service.dart';
import '../core/services/visual_asset_sync_service.dart';
import '../data/models/perfil_negocio_model.dart';

class HomeBannersProvider extends ChangeNotifier {
  HomeBannersProvider({
    PerfilNegocioService? service,
    VisualAssetSyncService? assetSyncService,
    VisualAssetManifestCacheService? manifestCacheService,
  }) : _service = service ?? PerfilNegocioService(),
       _assetSyncService = assetSyncService ?? VisualAssetSyncService.instance,
       _manifestCacheService =
           manifestCacheService ?? VisualAssetManifestCacheService.instance {
    _assetSubscription = _assetSyncService.changes.listen((_) {
      if (_disposed || _checkingVersion) return;
      _cancelPending();
      unawaited(carregar(force: true));
    });
    _profileSubscription = PerfilNegocioChangeService.instance.changes.listen((
      String companyId,
    ) {
      if (_disposed) return;
      unawaited(_onProfileChanged(companyId));
    });
  }

  final PerfilNegocioService _service;
  final VisualAssetSyncService _assetSyncService;
  final VisualAssetManifestCacheService _manifestCacheService;
  StreamSubscription<void>? _assetSubscription;
  StreamSubscription<String>? _profileSubscription;
  HomeBannersModel? _dados;
  String? _empresaId;
  bool _carregando = false;
  String? _erro;
  int _geracao = 0;
  bool _disposed = false;

  HomeBannersModel? get dados => _dados;
  bool get carregando => _carregando;
  String? get erro => _erro;

  Future<void> _onProfileChanged(String companyId) async {
    final String current = await _service.empresaAtual();
    if (_disposed || current != companyId) return;

    _cancelPending();
    await _manifestCacheService.remove(
      kind: 'home_mobile',
      companyId: companyId,
    );
    await carregar(force: true);
  }

  Future<void>? _pending;
  Timer? _retry;
  int _attempt = 0;
  bool _checkingVersion = false;

  Future<void> carregar({bool force = false}) {
    if (_disposed) return Future.value();
    if (force) _attempt = 0;
    return _request(force: force);
  }

  Future<void> _request({required bool force}) {
    _retry?.cancel();
    final pending = _pending;
    if (pending != null) return pending;
    late final Future<void> request;
    request = _load(force).whenComplete(() {
      if (identical(request, _pending)) _pending = null;
    });
    return _pending = request;
  }

  Future<void> _load(bool force) async {
    final int geracao = ++_geracao;
    bool iniciouLoading = false;

    try {
      final String empresaId = await _service.empresaAtual();
      if (_disposed || geracao != _geracao) return;

      if (_empresaId != null && _empresaId != empresaId) {
        _dados = null;
        _empresaId = null;
        _notify();
      }
      bool restored = false;
      if (!force && _dados == null) {
        await _assetSyncService.restoreLocalState();
        final String? environment = _assetSyncService.environment;
        if (environment != null) {
          final Map<String, dynamic>? cached = await _manifestCacheService.load(
            kind: 'home_mobile',
            companyId: empresaId,
            environment: environment,
          );
          if (cached != null && !_disposed && geracao == _geracao) {
            try {
              _empresaId = empresaId;
              // A permissão de edição depende da sessão atual, nunca do cache.
              _dados = HomeBannersModel.fromJson(_visualManifest(cached));
              restored = true;
              _notify();
            } catch (error) {
              debugPrint('[HomeBanners] manifesto local inválido: $error');
            }
          }
        }
      }

      if (_disposed || geracao != _geracao) return;
      _checkingVersion = true;
      final bool versionChanged = await _assetSyncService.initialize();
      if (_disposed || geracao != _geracao) return;
      _checkingVersion = false;
      if (!force && !restored &&
          _empresaId == empresaId &&
          _dados != null &&
          !versionChanged) {
        return;
      }

      iniciouLoading = _dados == null;
      _carregando = iniciouLoading;
      _erro = null;
      if (iniciouLoading) _notify();

      final HomeBannersModel dados = await _service.banners(empresaId);
      if (_disposed || geracao != _geracao) return;

      if (_dados != null &&
          _dados!.perfilNegocio.podeEditar == dados.perfilNegocio.podeEditar &&
          jsonEncode(_visualManifest(_dados!.toJson())) ==
              jsonEncode(_visualManifest(dados.toJson()))) {
        _attempt = 0;
        return;
      }
      final String environment = _assetSyncService.environment ?? 'LIVE';
      final String version = _assetSyncService.version ?? '000000000000';
      final bool cached = await _manifestCacheService.prefetchAndSave(
        kind: 'home_mobile',
        companyId: empresaId,
        environment: environment,
        assetsVersion: version,
        payload: _visualManifest(dados.toJson()),
        stillCurrent: () => !_disposed && geracao == _geracao,
        imageUrls: dados.banners.expand(
          (BannerHomeModel item) => <String>[
            if (item.imagemUrl800 != null) item.imagemUrl800!,
            if (item.imagemUrl1200 != null) item.imagemUrl1200!,
          ],
        ),
      );
      if (_disposed || geracao != _geracao) return;
      if (!cached && _dados != null) return;

      _empresaId = empresaId;
      _dados = dados;
      if (!iniciouLoading) _notify();
      _attempt = 0;
    } catch (error) {
      if (_disposed || geracao != _geracao) return;
      _erro = _erroKey(error);
      final status = error is PerfilNegocioException ? error.statusCode : null;
      if (status == 401 || status == 403 || _erro == 'companyChanged') {
        _dados = null;
      }
      if ((status == null || status == 0 || status >= 500) && _attempt < 3) {
        final delay = Duration(seconds: 2 << _attempt++);
        _retry = Timer(delay, () {
          if (!_disposed && geracao == _geracao) {
            unawaited(_request(force: true));
          }
        });
      }
      if (_dados == null) {
        _notify();
      } else {
        _erro = null;
      }
    } finally {
      if (!_disposed && geracao == _geracao) _checkingVersion = false;
      if (!_disposed &&
          geracao == _geracao &&
          (iniciouLoading || _carregando)) {
        _carregando = false;
        _notify();
      }
    }
  }

  Map<String, dynamic> _visualManifest(Map<String, dynamic> data) => {
    'perfilNegocio': {
      'perfil': <String, dynamic>{},
      'configurado': (data['perfilNegocio'] as Map)['configurado'] == true,
    },
    'banners': data['banners'],
  };

  void _cancelPending() {
    _retry?.cancel();
    _pending = null;
    _attempt = 0;
    _checkingVersion = false;
    ++_geracao;
  }

  void invalidar() {
    _cancelPending();
    _empresaId = null;
    _dados = null;
    _erro = null;
    _carregando = false;
    _notify();
  }

  String _erroKey(Object error) {
    if (error is PerfilNegocioException &&
        error.code == 'CONTEXTO_EMPRESA_ALTERADO') {
      return 'companyChanged';
    }
    return 'loadError';
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _retry?.cancel();
    ++_geracao;
    _assetSubscription?.cancel();
    _assetSubscription = null;
    _profileSubscription?.cancel();
    _profileSubscription = null;
    _service.dispose();
    super.dispose();
  }
}
