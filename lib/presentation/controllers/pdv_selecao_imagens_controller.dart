import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../core/services/perfil_negocio_change_service.dart';
import '../../core/services/perfil_negocio_service.dart';
import '../../core/services/visual_asset_manifest_cache_service.dart';
import '../../core/services/visual_asset_sync_service.dart';
import '../../data/models/pdv_selecao_assets.dart';
import '../../data/models/empresa_model.dart';
import '../../providers/empresa_provider.dart';

/// Mantém somente a composição visual, independente do catálogo e da seleção.
class PdvSelecaoImagensController extends ChangeNotifier {
  PdvSelecaoImagensController({
    this.frenteCaixa = false,
    this.cadastroProduto = false,
    PerfilNegocioService? service,
    VisualAssetSyncService? sync,
    VisualAssetManifestCacheService? cache,
  }) : _service = service ?? PerfilNegocioService(),
       _sync = sync ?? VisualAssetSyncService.instance,
       _cache = cache ?? VisualAssetManifestCacheService.instance;

  final PerfilNegocioService _service;
  final VisualAssetSyncService _sync;
  final VisualAssetManifestCacheService _cache;
  final bool frenteCaixa;
  final bool cadastroProduto;
  static const _cadastroKeys = ['RESUMIDO', 'COMPLETO'];

  Future<Map<String, String>> _buscar(String company) async {
    if (cadastroProduto) {
      final model = await _service.atendimentoMobileAssets(company);
      return pdvSelecaoUrls({
        for (final asset in model.assets) asset.slot.backendCode: asset.imagemUrl,
      }, keys: _cadastroKeys);
    }
    return frenteCaixa
        ? _service.imagensFrenteCaixa(company)
        : _service.imagensSelecaoPdv(company);
  }

  String get _kind => cadastroProduto ? 'cadastro_produto' : frenteCaixa ? 'pdv_frente_${kIsWeb ? 'web' : 'mobile'}' : 'pdv_selecao_mobile';
  Map<String, String> _urls = const {};
  bool _carregando = true;
  bool get carregando => _carregando;
  String? _company;
  String? _environment;
  EmpresaModel? _empresa;
  int _generation = 0;
  bool _disposed = false;
  bool _syncStarted = false;
  StreamSubscription<void>? _versions;
  StreamSubscription<String>? _profiles;

  String? url(String tipo) => _urls[tipo];

  void initialize() {
    if (_versions != null || _disposed) return;
    _versions = _sync.changes.listen((_) => unawaited(_load()));
    _profiles = PerfilNegocioChangeService.instance.changes.listen((company) {
      if (company == _company) unawaited(_load());
    });
    _empresa = EmpresaProvider().empresa;
    EmpresaProvider().addListener(_onContextChanged);
    scheduleMicrotask(() => _load(restore: true));
  }

  void _onContextChanged() {
    final empresa = EmpresaProvider().empresa;
    if (_disposed || identical(_empresa, empresa) && empresa != null) return;
    _empresa = empresa;
    ++_generation;
    _company = null;
    _setUrls(const {}, carregando: empresa != null);
    if (empresa != null) unawaited(_load(restore: true));
  }

  Future<void> _load({bool restore = false}) async {
    if (_disposed) return;
    final generation = ++_generation;
    bool current() => !_disposed && generation == _generation;
    try {
      final company = await _service.empresaAtual();
      if (!current()) return;
      await _sync.restoreLocalState();
      if (!current()) return;
      final env = _sync.environment;
      final version = _sync.version;
      if (_company != company || _environment != env) {
        _setUrls(const {}, carregando: true);
      }
      _company = company;
      _environment = env;
      if (!_syncStarted) {
        _syncStarted = true;
        unawaited(_sync.initialize());
      }
      if (restore && env != null && version != null) {
        try {
          final saved = await _cache.load(
            kind: _kind,
            companyId: company,
            environment: env,
          );
          if (!current()) return;
          if (saved != null) {
            _setUrls(
              pdvSelecaoUrls(saved, keys: cadastroProduto
                  ? _cadastroKeys
                  : frenteCaixa ? frenteCaixaImageKeys : const ['PRODUTO', 'SERVICO']),
            );
          }
        } catch (error) {
          debugPrint('[PDV] Cache de imagens indisponível: $error');
        }
        if (!current()) return;
      }
      final urls = await _buscar(company);
      if (!current()) return;
      if (mapEquals(_urls, urls) && !_carregando) return;
      final previous = _urls;
      if (previous.isEmpty) _setUrls(urls);
      if (env != null && version != null) {
        final ready = await _cache.prefetchAndSave(
          kind: _kind,
          companyId: company,
          environment: env,
          assetsVersion: version,
          payload: urls,
          imageUrls: urls.values.where((url) => !previous.containsValue(url)),
          stillCurrent: current,
        );
        if (!ready && previous.isNotEmpty && urls.isNotEmpty) return;
      }
      if (current()) _setUrls(urls);
    } catch (error) {
      if (current()) {
        final denied = error is PerfilNegocioException &&
            (error.statusCode == 401 || error.statusCode == 403 ||
                error.code == 'CONTEXTO_EMPRESA_ALTERADO');
        _setUrls(denied ? const {} : _urls);
        debugPrint('[PDV] Falha ao carregar imagens do seletor: $error');
      }
    }
  }

  void _setUrls(Map<String, String> urls, {bool carregando = false}) {
    if (_carregando == carregando && mapEquals(_urls, urls)) return;
    _carregando = carregando;
    _urls = urls;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    EmpresaProvider().removeListener(_onContextChanged);
    _profiles?.cancel();
    _versions?.cancel();
    _service.dispose();
    super.dispose();
  }
}
