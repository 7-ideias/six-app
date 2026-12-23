import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sixpos/core/services/catalogo_reserva_service.dart';
import 'package:sixpos/core/services/produto_service.dart';
import 'package:sixpos/data/models/catalogo_reserva_model.dart';
import 'package:sixpos/data/models/today_query.dart';
import 'package:sixpos/data/models/workspace_home_model.dart';
import 'package:sixpos/data/services/atendimento_tecnico/atendimento_tecnico_api_client.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'situação de estoque é preenchida e Todos refaz a consulta sem indicador',
    () {
      for (final entry
          in {
            'negative': 'estoqueNegativo',
            'withoutStock': 'semEstoque',
            'belowMinimum': 'estoqueBaixo',
          }.entries) {
        final query = TodayQuery(WorkspaceHomeSection.stock, entry.key);
        addTearDown(query.dispose);
        var reloads = 0;
        query.reload = () => reloads++;
        expect(query.stockFilter, entry.value);
        query.refineStock('todos');
        expect(query.indicator, isNull);
        expect(reloads, 1);
      }
    },
  );

  test('substituir a prioridade pelo status normal preserva a escolha', () {
    final query = TodayQuery(WorkspaceHomeSection.technicalServices, 'active');
    addTearDown(query.dispose);
    final selected = query.selectStatuses({
      ...query.initialStatuses,
      'id:2',
    }, settled: false);
    expect(selected, {'id:2'});
    expect(query.indicator, isNull);
  });

  test('tipo e vencimento preenchem os campos existentes da agenda', () {
    for (final key in [
      'receivableToday',
      'payableToday',
      'overdueReceivable',
      'overduePayable',
    ]) {
      final query = TodayQuery(WorkspaceHomeSection.financial, key);
      addTearDown(query.dispose);
      expect(query.receivable, key.toLowerCase().contains('receivable'));
      expect(query.dueStatus, key.endsWith('Today') ? 'Vence hoje' : 'Vencido');
    }
  });

  test('períodos compatíveis refinam vencimentos sem perder o indicador', () {
    final query = TodayQuery(WorkspaceHomeSection.financial, 'overduePayable');
    addTearDown(query.dispose);
    final today = DateTime(2026, 12, 23);
    final earlier = DateTime(2024, 12, 1);
    expect(query.acceptsPeriod(earlier, today, today), isTrue);
    expect(query.acceptsPeriod(today, today, today), isFalse);
    query.indicator = 'receivableToday';
    expect(query.acceptsPeriod(earlier, today, today), isTrue);
    expect(query.acceptsPeriod(earlier, earlier, today), isFalse);
  });

  test(
    'refinamentos preservam filtros compatíveis e substituem incompatíveis',
    () {
      final stock = TodayQuery(WorkspaceHomeSection.stock, 'negative');
      final services = TodayQuery(
        WorkspaceHomeSection.technicalServices,
        'late',
      );
      addTearDown(stock.dispose);
      addTearDown(services.dispose);
      expect(stock.stockFilter, 'estoqueNegativo');
      stock.refineStock('estoqueNegativo');
      expect(stock.indicator, 'negative');
      stock.refineStock('semEstoque');
      expect(stock.indicator, isNull);
      services.selectStatuses(services.initialStatuses, settled: false);
      expect(services.indicator, 'late');
      services.selectStatuses(services.initialStatuses, settled: true);
      expect(services.indicator, isNull);
    },
  );

  test(
    'remoção contextual descarta contagem antiga e mantém o escopo da rota',
    () async {
      final query = TodayQuery(
        WorkspaceHomeSection.financial,
        'overdueReceivable',
      );
      addTearDown(query.dispose);
      var calls = 0;
      query.reload = () => calls++;
      query.report(3);
      query.remove();
      query.remove();
      await Future<void>.delayed(Duration.zero);
      expect(query.indicator, isNull);
      expect(query.count, isNull);
      expect(calls, 1);
      expect(query.affected, {
        WorkspaceHomeSection.financial,
        WorkspaceHomeSection.cash,
      });
    },
  );

  test('primeira consulta usa o indicador e o comércio selecionado', () async {
    final exp =
        DateTime.now().add(const Duration(hours: 1)).millisecondsSinceEpoch ~/
        1000;
    final payload = base64Url
        .encode(utf8.encode(jsonEncode({'exp': exp})))
        .replaceAll('=', '');
    SharedPreferences.setMockInitialValues({
      'accessToken': 'eyJhbGciOiJub25lIn0.$payload.assinatura',
      'idUnicoDaEmpresa': 'empresa',
    });
    final urls = <Uri>[];
    final client = MockClient((request) async {
      urls.add(request.url);
      expect(request.headers['idUnicoDaEmpresa'], 'empresa');
      if (request.url.path.endsWith('/reservas')) {
        return http.Response('{"reservas":[],"totalElementos":0}', 200);
      }
      return http.Response('', 204);
    });
    for (final key in ['late', 'waitingApproval', 'readyForPickup', 'active']) {
      await AtendimentoTecnicoApiClient(httpClient: client).listarDoDia(key);
      expect(urls.last.queryParameters['indicador'], key);
    }
    for (final key in ['withoutStock', 'negative', 'belowMinimum']) {
      await ProdutoService(httpClient: client).produtosListDoDia({
        'tipo': 'PRODUTO',
        'idUnicoDaEmpresa': 'empresa',
      }, key);
      expect(urls.last.queryParameters['indicador'], key);
    }
    for (final status in [
      CatalogoReservaStatus.recebida,
      CatalogoReservaStatus.emAnalise,
    ]) {
      await CatalogoReservaService(
        client: client,
      ).listar(status: status, antigasPrimeiro: true);
      expect(urls.last.queryParameters['status'], status.apiValue);
      expect(urls.last.queryParameters['antigasPrimeiro'], 'true');
    }
    expect(urls.length, 9);
  });
}
