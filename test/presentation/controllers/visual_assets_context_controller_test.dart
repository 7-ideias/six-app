import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sixpos/core/services/perfil_negocio_service.dart';
import 'package:sixpos/core/services/visual_asset_manifest_cache_service.dart';
import 'package:sixpos/core/services/visual_asset_sync_service.dart';
import 'package:sixpos/data/models/vendas_mobile_assets_model.dart';
import 'package:sixpos/data/models/web_header_assets_model.dart';
import 'package:sixpos/data/models/perfil_negocio_model.dart';
import 'package:sixpos/providers/home_banners_provider.dart';
import 'package:sixpos/presentation/controllers/vendas_mobile_assets_context_controller.dart';
import 'package:sixpos/presentation/controllers/web_header_assets_context_controller.dart';
import 'package:sixpos/presentation/controllers/visual_assets_context_controller.dart';

const url = 'https://assets.example/a.webp?v=individual';
Map<String, dynamic> manifest({bool empty = false}) => {
  'perfilNegocio': {'perfil': <String, dynamic>{}},
  'assets': [
    if (!empty)
      {
        'pagina': 'VENDAS',
        'slot': 'VENDAS',
        'imagemUrl': url,
        'modoExibicao': 'FULL_CARD',
      },
  ],
};

class _Sync extends Fake implements VisualAssetSyncService {
  final events = StreamController<void>.broadcast(sync: true);
  @override
  Stream<void> get changes => events.stream;
  @override
  String get environment => 'DEV';
  @override
  String get version => '202612281400';
  @override
  Future<void> restoreLocalState() async {}
  @override
  Future<bool> initialize() async => false;
}

class _Service extends Fake implements PerfilNegocioService {
  final requests = <Completer<Map<String, dynamic>>>[];
  Future<Map<String, dynamic>> request() {
    final pending = Completer<Map<String, dynamic>>();
    requests.add(pending);
    return pending.future;
  }

  @override
  Future<String> empresaAtual() async => 'a';
  @override
  Future<WebHeaderAssetsModel> webHeaderAssets(String empresaId) async =>
      WebHeaderAssetsModel.fromJson(await request());
  @override
  Future<VendasMobileAssetsModel> vendasMobileAssets(String empresaId) async =>
      VendasMobileAssetsModel.fromJson(await request());
  @override
  Future<HomeBannersModel> banners(String empresaId) async =>
      HomeBannersModel.fromJson(await request());
  @override
  void dispose() {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late _Sync sync;
  late _Service service;
  late VisualAssetsContextController<Object> state;
  Future<void> settle() => Future<void>.delayed(Duration.zero);
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    sync = _Sync();
    service = _Service();
    state =
        kIsWeb
            ? WebHeaderAssetsContextController(
              perfilNegocioService: service,
              visualAssetSyncService: sync,
            )
            : VendasMobileAssetsContextController(
              perfilNegocioService: service,
              visualAssetSyncService: sync,
            );
    await VisualAssetManifestCacheService.instance.prefetchAndSave(
      kind: state.kind,
      companyId: 'a',
      environment: 'DEV',
      assetsVersion: 'anterior',
      payload: manifest(),
      imageUrls: [],
    );
  });
  tearDown(() async {
    state.dispose();
    await sync.events.close();
  });
  List<String> urls() =>
      state.assets == null ? [] : state.urls(state.assets!).toList();

  test(
    'restaura antes da resposta e preserva a versão individual sem repintar',
    () async {
      var changes = 0;
      state.addListener(() => changes++);
      state.initialize();
      await settle();
      expect(urls(), [url]);
      expect(state.loading, isFalse);
      service.requests.single.complete(manifest());
      await settle();
      sync.events.add(null);
      await settle();
      expect(urls(), [url]);
      service.requests.last.completeError(TimeoutException('timeout'));
      await settle();
      expect(changes, 1);
      expect(urls(), [url]);
    },
  );
  test(
    'remoção confirmada vence resposta atrasada e substitui o cache',
    () async {
      state.initialize();
      await settle();
      sync.events.add(null);
      await settle();
      service.requests.last.complete(manifest(empty: true));
      await settle();
      service.requests.first.complete(manifest());
      await settle();
      expect(urls(), isEmpty);
      final stored = await VisualAssetManifestCacheService.instance.load(
        kind: state.kind,
        companyId: 'a',
        environment: 'DEV',
      );
      expect(stored!['assets'], isEmpty);
    },
  );
  test('não mantém imagens ao perder autorização', () async {
    state.initialize();
    await settle();
    expect(urls(), [url]);
    service.requests.single.completeError(const PerfilNegocioException(403));
    await settle();
    expect(state.assets, isNull);
  });
  test(
    'evento de versão não limpa banners nem notifica se forem iguais',
    () async {
      final home = HomeBannersProvider(
        service: service,
        assetSyncService: sync,
      );
      addTearDown(home.dispose);
      final data = {...manifest(), 'banners': []};
      final first = home.carregar();
      await settle();
      service.requests.single.complete(data);
      await first;
      final old = home.dados;
      expect(old, isNotNull);
      var changes = 0;
      home.addListener(() => changes++);
      sync.events.add(null);
      await settle();
      expect(home.dados, same(old));
      service.requests.last.complete(data);
      await settle();
      expect(changes, 0);
    },
  );
  test('banners restaurados não concedem permissão de outra sessão', () async {
    final home = HomeBannersProvider(service: service, assetSyncService: sync);
    addTearDown(home.dispose);
    final data = {
      'perfilNegocio': {
        'perfil': <String, dynamic>{},
        'configurado': true,
        'podeEditar': true,
      },
      'banners': [
        {'id': 'banner', 'tema': 'VENDAS', 'imagemUrl800': url},
      ],
    };
    await VisualAssetManifestCacheService.instance.prefetchAndSave(
      kind: 'home_mobile',
      companyId: 'a',
      environment: 'DEV',
      assetsVersion: 'anterior',
      payload: data,
      imageUrls: [],
    );
    final loading = home.carregar();
    await settle();
    expect(home.dados!.banners.single.imagemUrl800, url);
    expect(home.dados!.perfilNegocio.podeEditar, isFalse);
    service.requests.single.complete({...data, 'banners': []});
    await loading;
    expect(home.dados!.perfilNegocio.podeEditar, isTrue);
  });
}
