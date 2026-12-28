import 'package:provider/provider.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:sixpos/providers/locale_settings_provider.dart';
import 'package:sixpos/domain/services/regionalizacao/regionalizacao_service.dart';
import 'package:sixpos/presentation/components/date_selector_mobile_bottom_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sixpos/data/models/operacao_models.dart';
import 'package:sixpos/data/models/permissao_colaborador.dart';
import 'package:sixpos/data/services/vendas/data_venda_api.dart';
import 'package:sixpos/mappers/operacao_mapper.dart';
import 'package:sixpos/presentation/components/data_venda.dart';

class _Regiao extends Fake implements RegionalizacaoService {}

class _Api extends DataVendaApi {
  _Api(this.admin) : super('empresa');
  final bool admin;
  bool ativa = true;
  int edicoes = 0;
  @override
  Future<bool> aviso(String id) async => true;
  @override
  Future<void> alterar(String id, DateTime anterior, DateTime nova) async {
    expect(id, '123');
    expect(anterior, DateTime(2026, 12, 20));
    expect(nova, DateTime(2026, 12, 21));
    edicoes++;
  }

  @override
  Future<Map<String, dynamic>> estado() async => {
    'admin': admin,
    'habilitada': ativa,
    'podeAlterar': admin && ativa,
    'hoje': '2026-12-28',
  };
  @override
  Future<void> configurar(bool valor) async {
    ativa = valor;
  }
}

void main() {
  setUpAll(() => initializeDateFormatting());
  testWidgets('Confirma a troca de data antes de oferecer a desativação', (
    tester,
  ) async {
    final api = _Api(true);
    final reg = LocaleSettingsProvider(regionalizacaoService: _Regiao());
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: reg,
        child: MaterialApp(
          home: Scaffold(
            body: DataVenda(api: api, id: '123', data: '2026-12-20'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.edit_calendar_outlined));
    await tester.pumpAndSettle();
    final sheet = find.byType(DateSelectorMobileBottomSheet);
    expect(
      tester.widget<DateSelectorMobileBottomSheet>(sheet).lastDate,
      DateTime(2026, 12, 28),
    );
    Navigator.of(tester.element(sheet)).pop(DateTime(2026, 12, 21));
    await tester.pumpAndSettle();
    expect(api.edicoes, 0);
    expect(find.textContaining('→'), findsOneWidget);
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();
    expect(api.edicoes, 1);
    expect(find.byType(AlertDialog), findsOneWidget);
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(TextButton),
      ),
    );
    await tester.pumpAndSettle();
    expect(api.ativa, isFalse);
    expect(tester.takeException(), isNull);
  });
  test('Data comercial opcional preserva o instante do lançamento', () {
    final agora = DateTime.utc(2026, 12, 28, 14);
    Map<String, dynamic> payload(String? dia) =>
        OperacaoRequestMapper()
            .toRequest(
              OperacaoVendaInput(
                dataEfetivaVenda: dia,
                dataOperacao: agora,
                descricao: 'Venda',
                idColaborador: 'a',
                nomeColaborador: 'b',
                itens: const [],
                formasPagamento: const [],
              ),
            )
            .toJson();
    final original = payload(null);
    expect(original.containsKey('dataEfetivaVenda'), isFalse);
    final antiga = payload('1999-01-01');
    expect(antiga.remove('dataEfetivaVenda'), '1999-01-01');
    expect(antiga, original);
    expect(antiga['dataOperacao'], agora.toIso8601String());
  });
  test('Permissão específica não vem marcada e sobrevive à edição', () {
    const acao = PermissaoColaborador.alterarDataVenda;
    expect(PermissaoColaborador.iniciais(), isNot(contains(acao)));
    final mapa = <String, dynamic>{};
    PermissaoColaborador.aplicar(mapa, {acao});
    expect(PermissaoColaborador.ler(mapa), contains(acao));
    expect(
      PermissaoColaborador.ler(mapa),
      isNot(contains(PermissaoColaborador.vendas)),
    );
  });
  for (final brightness in Brightness.values) {
    testWidgets('ADMIN pode desativar e reativar em $brightness', (
      tester,
    ) async {
      final api = _Api(true);
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(brightness: brightness),
          home: Scaffold(body: DataVenda(api: api, configuracao: true)),
        ),
      );
      await tester.pumpAndSettle();
      for (final valor in [false, true]) {
        await tester.tap(find.byType(Switch));
        await tester.pumpAndSettle();
        expect(api.ativa, valor);
        expect(
          tester.widget<SwitchListTile>(find.byType(SwitchListTile)).value,
          valor,
        );
        expect(tester.takeException(), isNull);
      }
    });
  }
  testWidgets('Sem permissão não há controle de edição nem configuração', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              DataVenda(api: _Api(false)),
              DataVenda(api: _Api(false), configuracao: true),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(Switch), findsNothing);
    expect(find.byIcon(Icons.edit_calendar_outlined), findsNothing);
  });
}
