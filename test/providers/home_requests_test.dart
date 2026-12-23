import 'dart:async';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sixpos/core/services/catalogo_reserva_service.dart';
import 'package:sixpos/data/models/catalogo_reserva_model.dart';
import 'package:sixpos/data/services/operational_procedures/operational_procedure_api_client.dart';
import 'package:sixpos/domain/services/operational_procedures/operational_procedure_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sixpos/core/services/recent_request.dart';
import 'package:sixpos/core/services/pdv_pending_refresh.dart';
import 'package:sixpos/providers/home_banners_provider.dart';
import 'package:sixpos/core/services/visual_asset_sync_service.dart';
import 'package:sixpos/core/services/perfil_negocio_service.dart';
import 'package:sixpos/data/models/perfil_negocio_model.dart';

class _Assets implements VisualAssetSyncService {
  int checks = 0;
  final events = StreamController<void>.broadcast(sync: true);
  @override
  Stream<void> get changes => events.stream;
  @override
  String? get environment => null;
  @override
  Future<void> restoreLocalState() async {}
  @override
  Future<bool> initialize() async {
    checks++;
    return false;
  }

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _Profile implements PerfilNegocioService {
  int requests = 0;
  int status = 500;
  @override
  Future<String> empresaAtual() async => 'A';
  @override
  Future<HomeBannersModel> banners(String id) async {
    requests++;
    throw PerfilNegocioException(status);
  }

  @override
  void dispose() {}
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

void main() {
  test(
    'resumos usam uma chamada por card e a análise completa continua disponível',
    () async {
      SharedPreferences.setMockInitialValues({
        'accessToken': 'teste',
        'idUnicoDaEmpresa': 'loja-a',
      });
      final paths = <String>[];
      final client = MockClient((request) async {
        expect(request.headers['idUnicoDaEmpresa'], 'loja-a');
        expect(request.headers['Authorization'], 'Bearer teste');
        paths.add(request.url.path);
        if (request.url.path.contains('reservas')) {
          return http.Response('{"RECEBIDA":5,"CONFIRMADA":1}', 200);
        }
        expect(request.url.queryParameters['dias'], '30');
        return http.Response('{"totalExecucoes":9,"taxaConclusao":70.5}', 200);
      });
      final reservas =
          await CatalogoReservaService(client: client).resumoInicio();
      expect(reservas[CatalogoReservaStatus.recebida], 5);
      expect(reservas[CatalogoReservaStatus.emAnalise], 0);
      expect(reservas[CatalogoReservaStatus.confirmada], 1);
      final service = OperationalProcedureService(
        apiClient: HttpOperationalProcedureApiClient(httpClient: client),
      );
      final summary = await service.fetchHomeSummary();
      expect(summary.totalExecutions, 9);
      expect(summary.completionRate, 70.5);
      expect(summary.recentExecutions, isEmpty);
      await service.fetchAnalytics();
      expect(paths, [
        '/private/api/catalogo-publico/reservas/resumo',
        '/private/api/procedimentos/analise/resumo',
        '/private/api/procedimentos/analise',
      ]);
    },
  );

  test(
    'isola sessões, compartilha requisições e permite atualização manual',
    () async {
      final cache = RecentRequest<String, int>(const Duration(seconds: 30));
      var calls = 0;
      Future<int> fetch() async => ++calls;
      final first = cache.run('A', fetch);
      expect(await Future.wait([first, cache.run('A', fetch)]), [1, 1]);
      expect(await cache.run('A', fetch), 1);
      expect(await cache.run('A', fetch, force: true), 2);
      expect(await cache.run('B', fetch), 3);
      await expectLater(
        cache.run('C', () async => throw StateError('offline')),
        throwsStateError,
      );
      expect(await cache.run('C', fetch), 4);
    },
  );

  test('resposta tardia do comércio anterior não substitui a nova', () async {
    final cache = RecentRequest<String, int>(const Duration(seconds: 30));
    final old = Completer<int>();
    final first = cache.run('loja1', () => old.future);
    expect(await cache.run('loja2', () async => 2), 2);
    old.complete(1);
    await first;
    expect(await cache.run('loja2', () async => 3), 2);
  });

  testWidgets('PDV atualiza por evento e suspende o contador ao sair', (
    tester,
  ) async {
    final events = StreamController<Map<String, dynamic>>.broadcast(sync: true);
    int count = 0;
    var active = true;
    final refresh = PdvPendingRefresh(
      () async {
        count++;
      },
      events.stream,
      () => active,
    );
    await tester.pump(const Duration(minutes: 3));
    expect(count, 0);
    refresh.start();
    refresh.start();
    expect(count, 1);
    events.add({'tipoDeEvento': 'ASSETS_VERSION_CHANGED'});
    await tester.pump(const Duration(seconds: 1));
    expect(count, 1);
    events.add({'tipoDeEvento': 'RECEBIMENTO'});
    events.add({'stompDestination': '/topic/empresa/a/vendas'});
    await tester.pump(const Duration(seconds: 1));
    expect(count, 2);
    await tester.pump(const Duration(minutes: 1));
    expect(count, 3);
    active = false;
    await tester.pump(const Duration(minutes: 1));
    expect(count, 3);
    events.add({'tipoDeEvento': 'VENDA_CRIADA'});
    refresh.stop();
    active = true;
    await tester.pump(const Duration(minutes: 2));
    expect(count, 3);
    await events.close();
  });

  testWidgets(
    'banners agrupam chamadas e limitam tentativas em falha persistente',
    (tester) async {
      final assets = _Assets();
      final profile = _Profile();
      final provider = HomeBannersProvider(
        service: profile,
        assetSyncService: assets,
      );
      final first = provider.carregar();
      expect(identical(first, provider.carregar()), isTrue);
      await first;
      for (int i = 0; i < 10; i++) {
        await tester.pump();
      }
      expect(profile.requests, 1);
      for (final seconds in [2, 4, 8, 60]) {
        await tester.pump(Duration(seconds: seconds));
      }
      expect(profile.requests, 4);
      expect(assets.checks, 4);
      profile.status = 403;
      assets.events.add(null);
      await tester.pump();
      await tester.pump(const Duration(minutes: 1));
      expect(profile.requests, 5);
      provider.dispose();
      await assets.events.close();
    },
  );
}
