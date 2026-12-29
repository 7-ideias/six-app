import 'package:sixpos/presentation/components/regras_frente_caixa.dart';
import 'package:sixpos/providers/colaborador_autorizacoes_provider.dart';
import 'package:sixpos/data/models/colaborador_autorizacoes_model.dart';
import 'package:sixpos/core/services/auth_service.dart';
import 'package:sixpos/domain/services/ia/preferencia_data_venda_ia.dart';
import 'package:sixpos/data/models/ai_assistant_models.dart';
import 'package:sixpos/data/models/usuario_model.dart';
import 'package:sixpos/l10n/interface_messages.dart';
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

class _Colaborador extends ColaboradorAutorizacoesProvider {
  @override
  ColaboradorAutorizacoesModel get autorizacoes =>
      ColaboradorAutorizacoesModel.fromJson({
        'permissoesAdicionais': ['VENDAS_ALTERAR_DATA'],
      });
}

class _Regiao extends Fake implements RegionalizacaoService {}

class _Api extends DataVendaApi {
  _Api(this.admin) : super('empresa');
  final bool admin;
  bool ativa = true;
  bool depois = true;
  bool parcial = true;
  @override
  Future<void> salvarRegras(bool data, bool later, bool partial) async {
    ativa = data;
    depois = later;
    parcial = partial;
  }

  int edicoes = 0;
  bool exibir = true;
  bool permitido = false;
  int gravacoes = 0;
  @override
  Future<void> exibirCard(bool valor) async {
    gravacoes++;
    exibir = valor;
  }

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
    'receberDepois': depois,
    'receberParcial': parcial,
    'habilitada': ativa,
    'podeAlterar': (admin || permitido) && ativa,
    'exibirCardDataVenda': exibir,
    'hoje': '2026-12-28',
  };
  @override
  Future<void> configurar(bool valor) async {
    ativa = valor;
  }
}

void main() {
  setUpAll(() => initializeDateFormatting());
  testWidgets(
    'ADMIN recebe orientação ao desligar receber depois e pode reativar',
    (tester) async {
      final api = _Api(true);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(child: RegrasFrenteCaixa(api: api)),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final later = find.byKey(const ValueKey('pos-later'));
      final save = find.byKey(const ValueKey('pos-save'));
      await tester.tap(later);
      await tester.pumpAndSettle();
      expect(find.textContaining('→'), findsOneWidget);
      expect(api.depois, isTrue);
      await tester.ensureVisible(save);
      await tester.pumpAndSettle();
      await tester.tap(save);
      await tester.pumpAndSettle();
      expect(api.depois, isFalse);
      expect(api.parcial, isTrue);
      expect(api.ativa, isTrue);
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      await tester.tap(later);
      await tester.pumpAndSettle();
      await tester.ensureVisible(save);
      await tester.pumpAndSettle();
      await tester.tap(save);
      await tester.pumpAndSettle();
      expect(api.depois, isTrue);
    },
  );
  test('Configuração legada mantém os três recursos', () {
    expect(lerRegrasPdv({}), (data: true, depois: true, parcial: true));
  });
  testWidgets('Confirma a edição sem exibir o aviso antigo', (tester) async {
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
    expect(find.byType(AlertDialog), findsNothing);
    expect(api.ativa, isTrue);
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

  test('Preferência legada visível e persistência de false no cache', () {
    final original = PreferenciasIndividuaisDoUsuarioModel.fromJson({});
    expect(original.exibirCardDataVenda, isTrue);
    final salvo = original.copyWith(exibirCardDataVenda: false).toJson();
    expect(
      PreferenciasIndividuaisDoUsuarioModel.fromJson(salvo).exibirCardDataVenda,
      isFalse,
    );
    for (final idioma in ['pt', 'en', 'es']) {
      for (final key in ['example', 'cida', 'hidden']) {
        expect(interfaceMessages[idioma]!['saleCard.$key'], contains('CIDA'));
      }
      expect(interfaceMessages[idioma]!['saleCard.path'], contains('→'));
      expect(interfaceMessages[idioma]!['saleCard.denied'], isNotEmpty);
    }
  });

  test('Chat só altera preferência confirmada com acesso válido', () async {
    final api = _Api(false);
    final sessao = AuthService.sessionRevision;
    Future<String> pedir(String rota, {int? revisao}) =>
        PreferenciaDataVendaIa.confirmar(
          AiAssistantActionModel(
            label: '',
            tipo: 'PREFERENCIA_DATA_VENDA',
            rota: rota,
          ),
          api,
          revisao ?? sessao,
        );
    expect(await pedir('OCULTAR'), 'saleCard.denied');
    api.permitido = true;
    api.ativa = false;
    expect(await pedir('EXIBIR'), 'saleCard.disabled');
    api.ativa = true;
    expect(await pedir('EXIBIR', revisao: sessao + 1), 'saleCard.expired');
    expect(await pedir('CANCELAR'), 'saleCard.canceled');
    expect(await pedir('/rota'), 'saleCard.canceled');
    expect(api.gravacoes, 0);
    expect(await pedir('OCULTAR'), 'saleCard.hidden');
    expect(api.exibir, isFalse);
    expect(await pedir('EXIBIR'), 'saleCard.shown');
    expect(api.exibir, isTrue);
    expect(api.gravacoes, 2);
    expect(api.ativa, isTrue);
  });

  for (final brightness in Brightness.values) {
    testWidgets(
      'Oferta no recebimento preserva foco e só oculta após confirmação em $brightness',
      (tester) async {
        final api = _Api(false)..permitido = true;
        final reg = LocaleSettingsProvider(regionalizacaoService: _Regiao());
        final foco = FocusNode();
        addTearDown(foco.dispose);
        final recebimento = ValueNotifier<int>(0);
        addTearDown(recebimento.dispose);
        await tester.pumpWidget(
          ChangeNotifierProvider.value(
            value: reg,
            child: MaterialApp(
              theme: ThemeData(brightness: brightness),
              home: Scaffold(
                body: SizedBox(
                  width: 320,
                  child: Column(
                    children: [
                      TextField(focusNode: foco, autofocus: true),
                      ValueListenableBuilder<int>(
                        valueListenable: recebimento,
                        builder:
                            (_, n, child) =>
                                n > 0
                                    ? OfertaDataNoRecebimento(
                                      api: api,
                                      selecionar: (_) {},
                                    )
                                    : const SizedBox.shrink(),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final card = find.byKey(const ValueKey('sale-date-card'));
        expect(card, findsNothing);
        for (final n in [1, 2]) {
          recebimento.value = n;
          await tester.pumpAndSettle();
          expect(card, findsOneWidget);
          expect(foco.hasFocus, isTrue);
        }
        await tester.tap(find.byType(SwitchListTile));
        await tester.pumpAndSettle();
        expect(find.byType(AlertDialog), findsOneWidget);
        expect(api.gravacoes, 0);
        await tester.tap(
          find.descendant(
            of: find.byType(AlertDialog),
            matching: find.byType(TextButton),
          ),
        );
        await tester.pumpAndSettle();
        expect(api.exibir, isTrue);
        await tester.tap(find.byType(SwitchListTile));
        await tester.pumpAndSettle();
        await tester.tap(find.byType(FilledButton));
        await tester.pumpAndSettle();
        expect(api.exibir, isFalse);
        expect(api.ativa, isTrue);
        expect(card, findsNothing);
        expect(tester.takeException(), isNull);
      },
    );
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
      expect(find.byKey(const ValueKey('sale-date-personal')), findsNothing);
      for (final valor in [false, true]) {
        await tester.tap(find.byKey(const ValueKey('sale-date-company')));
        await tester.pumpAndSettle();
        expect(api.ativa, valor);
        expect(
          tester
              .widget<SwitchListTile>(
                find.byKey(const ValueKey('sale-date-company')),
              )
              .value,
          valor,
        );
        expect(tester.takeException(), isNull);
      }
    });
  }
  testWidgets(
    'Personalizar permite reativar no PDV sem acesso administrativo',
    (tester) async {
      final api =
          _Api(false)
            ..permitido = true
            ..exibir = false;
      await tester.pumpWidget(
        ChangeNotifierProvider<ColaboradorAutorizacoesProvider>(
          create: (_) => _Colaborador(),
          child: MaterialApp(
            home: Scaffold(body: PersonalizarFrenteCaixa(api: api)),
          ),
        ),
      );
      await tester.tap(find.byKey(const ValueKey('pos-customize')));
      await tester.pumpAndSettle();
      expect(find.textContaining('CIDA'), findsOneWidget);
      expect(find.byKey(const ValueKey('sale-date-company')), findsNothing);
      await tester.tap(find.byKey(const ValueKey('sale-date-personal')));
      await tester.pumpAndSettle();
      expect(api.exibir, isTrue);
      expect(api.gravacoes, 1);
      await tester.tap(find.byType(CloseButton));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sale-date-personal')), findsNothing);
    },
  );
  testWidgets('Personalizar respeita bloqueio do comércio e permissões', (
    tester,
  ) async {
    for (final api in [_Api(true)..ativa = false, _Api(false)]) {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: DataVenda(
              key: ObjectKey(api),
              api: api,
              configuracao: true,
              somentePessoal: true,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(SwitchListTile), findsNothing);
      expect(api.gravacoes, 0);
    }
  });
  testWidgets('Sem permissão não há controle de edição nem configuração', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              const PersonalizarFrenteCaixa(),
              DataVenda(api: _Api(false)),
              DataVenda(api: _Api(false), configuracao: true),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('pos-customize')), findsNothing);
    expect(find.byType(Switch), findsNothing);
    expect(find.byIcon(Icons.edit_calendar_outlined), findsNothing);
  });
}
