import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:async';

import 'package:sixpos/data/services/regionalizacao/regionalizacao_api_client.dart';
import 'package:provider/provider.dart';
import 'package:sixpos/providers/locale_settings_provider.dart';
import 'package:sixpos/domain/services/regionalizacao/regionalizacao_service.dart';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sixpos/core/services/agenda_financeira_acoes_financeiras.dart';
import 'package:sixpos/core/services/agenda_financeira_lancamento_service.dart';
import 'package:sixpos/data/models/agenda_financeira_lancamento_model.dart';
import 'package:sixpos/data/models/caixa_models.dart';
import 'package:sixpos/data/services/caixa/caixa_api_client.dart';
import 'package:sixpos/design_system/helpers/six_theme_resolver.dart';
import 'package:sixpos/design_system/themes/six_mobile_color_scheme.dart';
import 'package:sixpos/domain/models/aparencia_models.dart';
import 'package:sixpos/presentation/screens/agenda_financeira_lancamento_mobile_edit_screen.dart';
import 'package:sixpos/presentation/screens/agenda_financeira_mobile_screen.dart';
import 'package:sixpos/presentation/components/mobile/agenda_financeira_lancamento_card_mobile.dart';

void main() {
  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.it_nomads.com/flutter_secure_storage'),
          (_) async => null,
        );
  });
  setUp(() => SharedPreferences.setMockInitialValues({}));
  tearDown(() {
    SixThemeResolver().atualizarTema(TemaSistema.claro);
  });

  for (final brightness in [Brightness.light, Brightness.dark]) {
    testWidgets('eventos pagos aparecem no dia efetivo sem somar o valor original em $brightness', (tester) async {
    await _pumpAgenda(tester, brightness: brightness, service: _FakeAgendaService(agendaPayload: {
      'gruposAgenda': [
        {'titulo': 'Confirmados', 'itens': [
          {..._agendaItem('evento1', 'RECEBER', 'Recebimento antecipado', 'RECEBIDO', 100),
            'dataVencimento': '2026-08-15', 'dataAgenda': '2026-08-08',
            'tipoEvento': 'REALIZADO', 'idEvento': 'evento1:baixa-0',
            'valorEvento': 30, 'valorConfirmado': 30, 'valorRestante': 0},
        ]},
      ],
    }));
    expect(find.textContaining('Recebido em 08/08/2026'), findsWidgets);
    expect(find.textContaining('Antecipado'), findsWidgets);
    await tester.tap(find.widgetWithText(ChoiceChip, 'Calendário'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('agenda-calendario-toggle-08/08/2026')), findsOneWidget);
    expect(find.byKey(const Key('agenda-calendario-toggle-15/08/2026')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('compact summary expands and collapses in $brightness', (
      tester,
    ) async {
      await _pumpAgenda(
        tester,
        brightness: brightness,
        service: _FakeAgendaService(),
      );
      final toggle = find.byKey(const ValueKey('agenda-mobile-summary-toggle'));
      expect(find.text('A receber'), findsOneWidget);
      expect(find.text('Saldo a realizar'), findsOneWidget);
      expect(find.text('Recebido'), findsNothing);
      await tester.tap(find.byKey(const ValueKey('agenda-mobile-summary-group-1')));
      await tester.pumpAndSettle();
      expect(find.text('A receber'), findsNothing);
      expect(find.text('Recebido'), findsOneWidget);
      expect(find.text('Pago'), findsOneWidget);
      expect(find.text('Resultado realizado'), findsOneWidget);
      final composition = find.byKey(const ValueKey('agenda-mobile-summary-paid'));
      await tester.ensureVisible(composition);
      await tester.tap(composition);
      await tester.pumpAndSettle();
      expect(find.text('Nenhuma baixa confirmada nesta seleção.'), findsOneWidget);
      await tester.tap(find.byTooltip('Fechar'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('agenda-mobile-summary-group-2')));
      await tester.pumpAndSettle();
      expect(find.text('Projeção do período'), findsOneWidget);
      expect(find.text('Recebido'), findsNothing);
      await tester.tap(find.text('Entender cálculo'));
      await tester.pumpAndSettle();
      expect(find.text('Resultado realizado'), findsOneWidget);
      expect(find.text('Saldo a realizar'), findsOneWidget);
      await tester.tap(find.byTooltip('Fechar'));
      await tester.pumpAndSettle();
      await tester.tap(toggle);
      await tester.pumpAndSettle();
      expect(find.text('Projeção do período'), findsOneWidget);
      expect(find.byKey(const ValueKey('agenda-mobile-summary-group-0')), findsNothing);
      await tester.tap(toggle);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('agenda-mobile-summary-group-0')));
      await tester.pumpAndSettle();
      tester.view.physicalSize = const Size(320, 1600);
      await tester.pumpAndSettle();
      final tile = tester.widget<Material>(find.ancestor(
        of: find.byKey(const ValueKey('agenda-mobile-summary-receivable')),
        matching: find.byType(Material)).first);
      expect(tile.color, brightness == Brightness.dark
        ? SixMobileColorScheme.dark.surface : SixMobileColorScheme.light.surface);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets(
    'compact filters fit a narrow phone and apply only on confirmation',
    (tester) async {
      final service = _FakeAgendaService();
      await _pumpAgenda(tester, service: service);
      tester.view.physicalSize = const Size(320, 700);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(
        tester
            .getSize(find.byKey(const ValueKey('agenda-mobile-filters')))
            .height,
        lessThan(210),
      );
      expect(find.byType(FilterChip), findsNothing);
      final initialQueries = service.queries;
      await tester.tap(
        find.byKey(const ValueKey('agenda-mobile-open-filters')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('ir-filter')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();
      expect(service.queries, initialQueries);
      await tester.tap(
        find.byKey(const ValueKey('agenda-mobile-open-filters')),
      );
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<FilterChip>(find.byKey(const ValueKey('ir-filter')))
            .selected,
        isFalse,
      );
      await tester.tap(find.byKey(const ValueKey('ir-filter')));
      await tester.pumpAndSettle();
      // Footer remains reachable without scrolling the filter options.
      await tester.tap(find.text('Aplicar filtros'));
      await tester.pumpAndSettle();
      expect(service.queries, initialQueries + 1);
      expect(service.lastQuery!.filtros.somenteImpostoRenda, isTrue);
      expect(find.text('Filtrar agenda'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'paid card starts with status and omits contact even when recurring',
    (tester) async {
      await _pumpScreen(
        tester,
        Scaffold(
          body: AgendaFinanceiraLancamentoCardMobile(
            item: const {
              'descricao': 'Escola',
              'tipo': 'pagar',
              'status': 'Pago',
              'contato': 'Escola Unificado',
              'recorrente': true,
              'vencimento': '10/11/2026',
              'valorOriginal': 1680,
              'valorConfirmado': 1380,
              'valorRestante': 0,
            },
            formatarMoeda: (value) => value.toStringAsFixed(2),
            onTap: () {},
          ),
        ),
      );
      final meta = tester
          .widgetList<Text>(find.byType(Text))
          .where((text) => text.textSpan != null)
          .single
          .textSpan!
          .toPlainText();
      expect(meta, startsWith('Pago'));
      expect(meta, contains('Recorrente'));
      expect(meta, isNot(contains('Escola Unificado')));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('editing payment name preserves selection in the mobile filter', (
    tester,
  ) async {
    final api = _EditableCaixaApiClient();
    await _pumpAgenda(tester, service: _FakeAgendaService(), caixa: api);
    await tester.tap(find.widgetWithText(OutlinedButton, 'Filtros'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.widgetWithText(ChoiceChip, 'Pix'));
    await tester.tap(find.widgetWithText(ChoiceChip, 'Pix'));
    await tester.pump();
    await tester.ensureVisible(find.byTooltip('Editar nome').last);
    await tester.tap(find.byTooltip('Editar nome').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), 'Pix da loja');
    await tester.ensureVisible(find.text('Salvar'));
    await tester.tap(find.text('Salvar'));
    await tester.pumpAndSettle();
    expect(api.saved!.codigoTipo, 'tipo2');
    expect(
      tester
          .widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'Pix da loja'))
          .selected,
      isTrue,
    );
    expect(find.widgetWithText(ChoiceChip, 'Pix'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('payment edit is hidden without backend permission', (
    tester,
  ) async {
    await _pumpAgenda(tester, service: _FakeAgendaService());
    await tester.tap(find.widgetWithText(OutlinedButton, 'Filtros'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Editar nome'), findsNothing);
  });

  for (final (descricao, origem, permitida) in [
    ('Atendimento técnico AT-001', 'ATENDIMENTO_TECNICO', false),
    ('Receita com origem incerta', 'RECEITA_MANUAL', false),
    ('Aluguel', 'DESPESA_MANUAL', true),
  ]) {
    testWidgets('duplicação mobile respeita a origem de $descricao', (tester) async {
      await _pumpAgenda(tester, service: _FakeAgendaService(agendaPayload: {
        'gruposAgenda': [
          {'titulo': 'Agenda', 'itens': [
            {..._agendaItem('id', 'RECEBER', descricao, 'PARCIAL', 100),
             'origem': origem, 'duplicacaoPermitida': permitida},
          ]},
        ],
      }));
      await tester.ensureVisible(find.text(descricao));
      await tester.tap(find.text(descricao));
      await tester.pumpAndSettle();
      expect(find.text('Ações'), findsOneWidget);
      expect(find.text('Duplicar lançamento'), permitida ? findsOneWidget : findsNothing);
    });
  }

  testWidgets('mobile omite contato nao informado e destaca entrada e status', (
    WidgetTester tester,
  ) async {
    final vendaSemContato = <String, dynamic>{
      ..._agendaItem('sem-contato', 'RECEBER', 'Venda', 'VENCIDO', 150),
      'nomeContato': 'Não informado',
      'formaPagamento': 'BUFUNFA',
      'valorConfirmado': 0,
      'valorRestante': 150,
    };
    await _pumpAgenda(
      tester,
      brightness: Brightness.light,
      service: _FakeAgendaService(
        agendaPayload: <String, dynamic>{
          'gruposAgenda': <Map<String, dynamic>>[
            <String, dynamic>{
              'titulo': 'A receber',
              'itens': <Map<String, dynamic>>[vendaSemContato],
            },
          ],
        },
      ),
    );
    expect(find.text('Venda'), findsOneWidget);
    expect(find.textContaining('Não informado'), findsNothing);
    expect(find.textContaining('BUFUNFA'), findsNothing);
    final card = find
        .ancestor(of: find.text('Venda'), matching: find.byType(InkWell))
        .first;
    final seta = find.descendant(
      of: card,
      matching: find.byIcon(Icons.south_west_rounded),
    );
    expect(tester.widget<Icon>(seta).color, const Color(0xFF047857));

    await tester.tap(find.text('Venda'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.text('Ações'), findsOneWidget);
    expect(find.text('Não informado'), findsNothing);
    expect(find.text('BUFUNFA'), findsNothing);
  });

  testWidgets(
    'calendario agrupa por vencimento e reutiliza cards com valores corretos',
    (tester) async {
      final pendente = {
        ..._agendaItem('v1', 'RECEBER', 'Venda pendente', 'VENCIDO', 150),
        'nomeContato': 'Não informado',
        'valorConfirmado': 0,
        'valorRestante': 150,
      };
      final recebida = _agendaItem(
        'v2',
        'RECEBER',
        'Venda recebida',
        'RECEBIDO',
        100,
      );
      final parcial = {
        ..._agendaItem('v3', 'RECEBER', 'Venda parcial', 'PARCIAL', 150),
        'valorOriginal': 150,
        'valor': 55,
        'valorConfirmado': 95,
        'valorRestante': 55,
      };
      final aPagar = _agendaItem(
        'p1',
        'PAGAR',
        'Conta a pagar',
        'PENDENTE',
        70,
      );
      final proximoDia = {
        ..._agendaItem('p2', 'PAGAR', 'Conta seguinte', 'PENDENTE', 40),
        'dataVencimento': '2026-08-09',
      };
      await _pumpAgenda(
        tester,
        brightness: Brightness.light,
        service: _FakeAgendaService(
          agendaPayload: {
            'gruposAgenda': [
              {
                'titulo': 'Vencidos',
                'itens': [pendente, recebida, parcial, aPagar, proximoDia],
              },
            ],
          },
        ),
      );

      await tester.tap(find.widgetWithText(ChoiceChip, 'Calendário'));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('agenda-calendario-dia-08/08/2026')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('agenda-calendario-dia-09/08/2026')),
        findsOneWidget,
      );
      expect(find.text('A receber '), findsOneWidget);
      expect(find.text('Recebido '), findsWidgets);
      expect(find.text('A pagar '), findsWidgets);
      expect(find.textContaining('Diferença'), findsNothing);
      expect(find.byType(AgendaFinanceiraLancamentoCardMobile), findsNothing);
      expect(find.byTooltip('Expandir lançamentos'), findsNWidgets(2));

      await tester.tap(
        find.byKey(const Key('agenda-calendario-toggle-08/08/2026')),
      );
      await tester.pumpAndSettle();
      expect(
        find.byType(AgendaFinanceiraLancamentoCardMobile),
        findsNWidgets(4),
      );
      expect(find.byTooltip('Recolher lançamentos'), findsOneWidget);
      expect(find.byTooltip('Expandir lançamentos'), findsOneWidget);

      await tester.ensureVisible(
        find.byKey(const Key('agenda-calendario-toggle-09/08/2026')),
      );
      await tester.tap(
        find.byKey(const Key('agenda-calendario-toggle-09/08/2026')),
      );
      await tester.pumpAndSettle();
      expect(
        find.byType(AgendaFinanceiraLancamentoCardMobile),
        findsNWidgets(5),
      );
      expect(find.textContaining('Não informado'), findsNothing);

      final card = find.ancestor(
        of: find.text('Venda pendente'),
        matching: find.byType(AgendaFinanceiraLancamentoCardMobile),
      );
      expect(card, findsOneWidget);
      final setaEntrada = find.descendant(
        of: card,
        matching: find.byIcon(Icons.south_west_rounded),
      );
      expect(tester.widget<Icon>(setaEntrada).color, const Color(0xFF047857));

      await tester.ensureVisible(find.text('Venda pendente'));
      await tester.tap(find.text('Venda pendente'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.text('Ações'), findsOneWidget);
      expect(find.text('Detalhes'), findsWidgets);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('calendario recolhe um dia sem afetar os outros ou o resumo', (
    tester,
  ) async {
    await _pumpAgenda(
      tester,
      brightness: Brightness.light,
      service: _FakeAgendaService(
        agendaPayload: {
          'gruposAgenda': [
            {
              'titulo': 'Previstos',
              'itens': [
                _agendaItem('v1', 'RECEBER', 'Venda dia um', 'PENDENTE', 150),
                {
                  ..._agendaItem(
                    'v2',
                    'RECEBER',
                    'Venda dia dois',
                    'PENDENTE',
                    55,
                  ),
                  'dataVencimento': '2026-08-09',
                },
              ],
            },
          ],
        },
      ),
    );
    await tester.tap(find.widgetWithText(ChoiceChip, 'Calendário'));
    await tester.pumpAndSettle();

    final diaUm = find.byKey(const Key('agenda-calendario-toggle-08/08/2026'));
    final diaDois = find.byKey(
      const Key('agenda-calendario-toggle-09/08/2026'),
    );
    expect(find.text('A receber '), findsNWidgets(2));
    expect(find.byType(AgendaFinanceiraLancamentoCardMobile), findsNothing);
    expect(tester.getSize(diaUm).height, greaterThanOrEqualTo(40));

    await tester.tap(diaUm);
    await tester.pumpAndSettle();
    expect(find.text('Venda dia um'), findsOneWidget);
    expect(find.text('Venda dia dois'), findsNothing);

    await tester.tap(diaUm);
    await tester.pumpAndSettle();
    expect(find.text('Venda dia um'), findsNothing);
    expect(find.text('A receber '), findsNWidgets(2));

    await tester.ensureVisible(diaDois);
    await tester.tap(diaDois);
    await tester.pumpAndSettle();
    expect(find.text('Venda dia dois'), findsOneWidget);
    expect(find.text('Venda dia um'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('agenda renders financial states with dark themed surfaces', (
    WidgetTester tester,
  ) async {
    await _pumpAgenda(
      tester,
      service: _FakeAgendaService(agendaPayload: _agendaPayload),
    );

    expect(_scaffoldBackground(tester), SixMobileColorScheme.dark.background);
    expect(find.text('Conta pendente'), findsOneWidget);
    expect(find.text('Conta vencida'), findsOneWidget);
    expect(find.text('Recebimento confirmado'), findsOneWidget);
    expect(find.text('Pagamento realizado'), findsOneWidget);
    expect(find.textContaining('Pendente'), findsWidgets);
    expect(find.textContaining('Vencido'), findsWidgets);
    expect(find.textContaining('Recebido'), findsWidgets);
    expect(find.textContaining('Pago'), findsWidgets);
    expect(find.byIcon(Icons.south_west_rounded), findsWidgets);
    expect(find.byIcon(Icons.north_east_rounded), findsWidgets);
    expect(find.byIcon(Icons.chevron_right_rounded), findsWidgets);
    expect(
      _hasDecoratedAncestorColor(
        tester,
        find.text('Conta vencida'),
        SixMobileColorScheme.dark.surface,
      ),
      isTrue,
    );

    await tester.ensureVisible(find.text('Conta pendente'));
    final Finder lancamentoCompacto = find
        .ancestor(
          of: find.text('Conta pendente'),
          matching: find.byType(InkWell),
        )
        .first;
    expect(tester.getSize(lancamentoCompacto).height, lessThan(90));
    await tester.tap(find.text('Conta pendente'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 220));

    expect(find.text('Ações'), findsOneWidget);
    expect(find.widgetWithText(ListTile, 'Editar'), findsOneWidget);
    expect(find.widgetWithText(ListTile, 'Liquidar'), findsOneWidget);
    expect(
      find.widgetWithText(ListTile, 'Registrar parcial'),
      findsOneWidget,
    );
    expect(find.widgetWithText(ListTile, 'Detalhes'), findsOneWidget);
    expect(find.byIcon(Icons.pending_actions_outlined), findsOneWidget);
    expect(
      _hasDecoratedAncestorColor(
        tester,
        find.text('Ações'),
        SixMobileColorScheme.dark.surface,
      ),
      isTrue,
    );
  });

  testWidgets('agenda filters and bottom sheet keep light mode tokens', (
    WidgetTester tester,
  ) async {
    await _pumpAgenda(
      tester,
      brightness: Brightness.light,
      service: _FakeAgendaService(agendaPayload: _agendaPayload),
    );

    expect(_scaffoldBackground(tester), SixMobileColorScheme.light.background);
    await tester.tap(find.widgetWithText(OutlinedButton, 'Filtros'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 220));

    expect(find.text('Filtrar agenda'), findsOneWidget);
    expect(find.text('Período'), findsOneWidget);
    await tester.tap(find.text('Intervalo personalizado'));
    await tester.pump();
    expect(find.text('Início'), findsOneWidget);
    expect(find.text('Fim'), findsOneWidget);
    expect(
      _hasDecoratedAncestorColor(
        tester,
        find.text('Filtrar agenda'),
        SixMobileColorScheme.light.surface,
      ),
      isTrue,
    );
  });

  testWidgets('agenda empty state keeps dark themed surface', (
    WidgetTester tester,
  ) async {
    await _pumpAgenda(tester, service: _FakeAgendaService());

    expect(_scaffoldBackground(tester), SixMobileColorScheme.dark.background);
    expect(find.text('Nenhum lançamento encontrado'), findsOneWidget);
    expect(
      _hasDecoratedAncestorColor(
        tester,
        find.text('Nenhum lançamento encontrado'),
        SixMobileColorScheme.dark.surface,
      ),
      isTrue,
    );
  });

  testWidgets('agenda exposes loading state without light surfaces', (
    WidgetTester tester,
  ) async {
    final Completer<Map<String, dynamic>> completer =
        Completer<Map<String, dynamic>>();

    await _pumpAgenda(
      tester,
      service: _FakeAgendaService(agendaCompleter: completer),
      settleInitialLoad: false,
    );
    await tester.pump();

    expect(find.byType(LinearProgressIndicator), findsWidgets);
    completer.complete(_agendaPayload);
    await tester.pump(const Duration(milliseconds: 1800));
    await tester.pump();
    await tester.pump();
  });

  testWidgets('agenda exposes themed error state in light mode', (
    WidgetTester tester,
  ) async {
    await _pumpAgenda(
      tester,
      brightness: Brightness.light,
      service: _FakeAgendaService(throwOnConsult: true),
      settleInitialLoad: false,
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 260));

    expect(find.text('Agenda indisponível'), findsOneWidget);
    expect(
      find.text('Não foi possível consultar a agenda financeira.'),
      findsWidgets,
    );
    expect(_scaffoldBackground(tester), SixMobileColorScheme.light.background);
  });

  testWidgets('agenda edit screen and date selector use dark mode tokens', (
    WidgetTester tester,
  ) async {
    await _pumpScreen(
      tester,
      AgendaFinanceiraLancamentoMobileEditScreen(
        lancamento: _editItem,
        service: _FakeAgendaService(detailPayload: _detailPayload),
        caixaApiClient: _FakeCaixaApiClient(),
      ),
    );

    expect(_scaffoldBackground(tester), SixMobileColorScheme.dark.background);
    expect(find.text('Editar lançamento'), findsWidgets);

    final InputDecorator firstField = tester.widget<InputDecorator>(
      find
          .descendant(
            of: find.byType(TextFormField).first,
            matching: find.byType(InputDecorator),
          )
          .first,
    );
    expect(
      firstField.decoration.fillColor,
      SixMobileColorScheme.dark.softSurface,
    );

    await tester.scrollUntilVisible(
      find.text('Vencimento original'),
      260,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pump();
    await tester.tap(
      find
          .ancestor(
            of: find.text('Vencimento original'),
            matching: find.byType(InkWell),
          )
          .first,
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 220));

    expect(find.text('Vencimento original'), findsWidgets);
    expect(
      _hasDecoratedAncestorColor(
        tester,
        find.text('Vencimento original').last,
        SixMobileColorScheme.dark.background,
      ),
      isTrue,
    );
  });
}

const List<Locale> _testSupportedLocales = <Locale>[Locale('pt')];

const List<LocalizationsDelegate<dynamic>> _testLocalizationsDelegates =
    <LocalizationsDelegate<dynamic>>[
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ];

Future<void> _pumpAgenda(
  WidgetTester tester, {
  required _FakeAgendaService service,
  CaixaApiClient? caixa,
  Brightness brightness = Brightness.dark,
  bool settleInitialLoad = true,
}) {
  return _pumpScreen(
    tester,
    AgendaFinanceiraMobileScreen(
      lancamentoService: service,
      acoesFinanceiras: _FakeAgendaActions(),
      caixaApiClient: caixa ?? _FakeCaixaApiClient(),
      enablePeriodHint: false,
    ),
    brightness: brightness,
    settleInitialLoad: settleInitialLoad,
  );
}

Future<void> _pumpScreen(
  WidgetTester tester,
  Widget child, {
  Brightness brightness = Brightness.dark,
  bool settleInitialLoad = true,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(390, 1600);
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });

  final bool isDark = brightness == Brightness.dark;
  SixThemeResolver().atualizarTema(
    isDark ? TemaSistema.escuro : TemaSistema.claro,
  );

  await tester.pumpWidget(
    ChangeNotifierProvider(
      create: (_) => LocaleSettingsProvider(
        regionalizacaoService: RegionalizacaoService(
          apiClient: _RegionalApi(),
        ),
      ),
      child: MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: true),
          child: child!,
        ),
        locale: const Locale('pt'),
        supportedLocales: _testSupportedLocales,
        localizationsDelegates: _testLocalizationsDelegates,
        theme: ThemeData.light(),
        darkTheme: ThemeData.dark(),
        themeMode: isDark ? ThemeMode.dark : ThemeMode.light,
        home: child,
      ),
    ),
  );
  await tester.pump();
  if (settleInitialLoad) {
    await tester.pump(const Duration(milliseconds: 1800));
  }
}

class _FakeAgendaService extends AgendaFinanceiraLancamentoService {
  _FakeAgendaService({
    this.agendaPayload = const <String, dynamic>{},
    this.detailPayload = const <String, dynamic>{},
    this.agendaCompleter,
    this.throwOnConsult = false,
  }) : super();

  @override
  Future<List<CentroCustoModel>> listarCentrosCusto() async => [];

  final Map<String, dynamic> agendaPayload;
  final Map<String, dynamic> detailPayload;
  final Completer<Map<String, dynamic>>? agendaCompleter;
  final bool throwOnConsult;
  int queries = 0;
  AgendaFinanceiraConsultaRequest? lastQuery;

  @override
  Future<Map<String, dynamic>> consultarLancamentos(
    AgendaFinanceiraConsultaRequest request,
  ) {
    queries++;
    lastQuery = request;
    if (throwOnConsult) throw StateError('offline');
    return agendaCompleter?.future ??
        Future<Map<String, dynamic>>.value(agendaPayload);
  }

  @override
  Future<Map<String, dynamic>> consultarValoresConfirmados(
    AgendaFinanceiraConsultaRequest request,
  ) {
    return Future<Map<String, dynamic>>.value(const <String, dynamic>{
      'itens': <Object>[],
    });
  }

  @override
  Future<Map<String, dynamic>> buscarDetalheLancamento(String idLancamento) {
    return Future<Map<String, dynamic>>.value(detailPayload);
  }

  @override
  Future<LancamentoAgendaFinanceiraResponse> editarLancamento(
    String idLancamento,
    LancamentoAgendaFinanceiraRequest request, {
    String escopo = 'ESTE',
  }) {
    return Future<LancamentoAgendaFinanceiraResponse>.value(
      LancamentoAgendaFinanceiraResponse(id: idLancamento, status: 'OK'),
    );
  }
}

class _FakeAgendaActions extends AgendaFinanceiraAcoesFinanceiras {
  _FakeAgendaActions() : super();

  @override
  Future<LancamentoAgendaFinanceiraResponse> executarTotal({
    required String idLancamento,
    required AgendaFinanceiraLiquidacaoRequest request,
  }) {
    return Future<LancamentoAgendaFinanceiraResponse>.value(
      LancamentoAgendaFinanceiraResponse(id: idLancamento, status: 'OK'),
    );
  }

  @override
  Future<LancamentoAgendaFinanceiraResponse> executarAbatimento({
    required String idLancamento,
    required AgendaFinanceiraParcialRequest request,
  }) {
    return Future<LancamentoAgendaFinanceiraResponse>.value(
      LancamentoAgendaFinanceiraResponse(id: idLancamento, status: 'OK'),
    );
  }
}

class _FakeCaixaApiClient implements CaixaApiClient {
  @override
  Future<InformacoesBasicasCaixaResponse> getInformacoesBasicasDoCaixa() async {
    return InformacoesBasicasCaixaResponse(
      possuiSessaoAberta: false,
      tiposRecebimento: <TiposRecebimento>[
        TiposRecebimento(
          codigoTipo: 'tipo1',
          descricaoExibicao: 'Dinheiro',
          naturezaRecebimento: 'imediato',
          aceitaParcelamento: false,
          ativo: true,
          exigeCliente: false,
          ordemExibicao: 1,
          corHex: '',
          icone: '',
        ),
        TiposRecebimento(
          codigoTipo: 'tipo2',
          descricaoExibicao: 'Pix',
          naturezaRecebimento: 'imediato',
          aceitaParcelamento: false,
          ativo: true,
          exigeCliente: false,
          ordemExibicao: 2,
          corHex: '',
          icone: '',
        ),
      ],
      caixas: const <String>[],
      caixaOuGuiche: const <CaixaOuGuiche>[],
      formas: const <FormaMovimento>[],
    );
  }

  @override
  Future<CaixaSessao?> getSessaoAtual() async => null;

  @override
  Future<List<CaixaSessao>> getSessoesAbertas() async => const <CaixaSessao>[];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Color? _scaffoldBackground(WidgetTester tester) {
  return tester.widget<Scaffold>(find.byType(Scaffold).first).backgroundColor;
}

bool _hasDecoratedAncestorColor(
  WidgetTester tester,
  Finder child,
  Color expected,
) {
  return tester
      .widgetList<Container>(
        find.ancestor(of: child, matching: find.byType(Container)),
      )
      .any((Container container) {
        final Decoration? decoration = container.decoration;
        return decoration is BoxDecoration && decoration.color == expected;
      });
}

final Map<String, dynamic> _agendaPayload = <String, dynamic>{
  'gruposAgenda': <Map<String, dynamic>>[
    <String, dynamic>{
      'titulo': 'Hoje',
      'itens': <Map<String, dynamic>>[
        _agendaItem('1', 'RECEBER', 'Conta pendente', 'PENDENTE', 120),
        _agendaItem('2', 'PAGAR', 'Conta vencida', 'VENCIDO', 80),
        _agendaItem('3', 'RECEBER', 'Recebimento confirmado', 'RECEBIDO', 55),
        _agendaItem('4', 'PAGAR', 'Pagamento realizado', 'PAGO', 40),
      ],
    },
  ],
};

Map<String, dynamic> _agendaItem(
  String id,
  String tipo,
  String descricao,
  String status,
  double valor,
) {
  return <String, dynamic>{
    'idLancamento': id,
    'uuidOperacaoApp': id,
    'tipo': tipo,
    'descricao': descricao,
    'nomeContato': tipo == 'RECEBER' ? 'Cliente Six' : 'Fornecedor Six',
    'valorOriginal': valor,
    'valorConfirmado': status == 'PAGO' || status == 'RECEBIDO' ? valor : 0,
    'valorRestante': status == 'PAGO' || status == 'RECEBIDO' ? 0 : valor,
    'dataVencimento': '2026-08-08',
    'status': status,
    'formaPagamento': 'PIX',
    'codigoTipoRecebimento': 'tipo2',
    'categoria': 'Operacional',
    'responsavel': 'Mobile',
    'acoesDisponiveis': status == 'PENDENTE' || status == 'VENCIDO'
        ? <String>[
            'EDITAR',
            'REGISTRAR_RECEBIMENTO',
            'REGISTRAR_PARCIAL',
            'DETALHES',
          ]
        : <String>['DETALHES', 'EDITAR'],
  };
}

final Map<String, dynamic> _editItem = <String, dynamic>{
  'id': '1',
  'uuidOperacaoApp': '1',
  'tipo': 'receber',
  'descricao': 'Conta pendente',
  'contato': 'Cliente Six',
  'valorOriginal': 120,
  'valorConfirmado': 0,
  'valorRestante': 120,
  'vencimento': '08/08/2026',
  'status': 'Pendente',
  'formaPagamento': 'Pix',
  'codigoTipoRecebimento': 'tipo2',
};

final Map<String, dynamic> _detailPayload = <String, dynamic>{
  'idLancamento': '1',
  'tipo': 'RECEBER',
  'descricao': 'Conta pendente',
  'valorOriginal': 120,
  'valorPagoRecebido': 0,
  'valorAberto': 120,
  'status': 'PENDENTE',
  'dataCompetencia': '2026-08-08',
  'dataVencimento': '2026-08-08',
  'dataOperacao': '2026-08-08',
  'formaPagamento': 'tipo2',
  'contato': <String, dynamic>{
    'id': 'c1',
    'nome': 'Cliente Six',
    'tipo': 'CLIENTE',
  },
  'categoria': <String, dynamic>{'nome': 'Operacional'},
  'empresa': <String, dynamic>{'nome': 'Six App'},
  'origem': <String, dynamic>{'tipo': 'VENDA'},
  'responsavel': <String, dynamic>{'nome': 'Mobile'},
  'payloadOriginalJson': <String, dynamic>{},
};

class _RegionalApi implements RegionalizacaoApiClient {
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw StateError('Unexpected call');
}

class _EditableCaixaApiClient extends _FakeCaixaApiClient {
  TiposRecebimento? saved;

  @override
  Future<InformacoesBasicasCaixaResponse> getInformacoesBasicasDoCaixa() async {
    final original = await super.getInformacoesBasicasDoCaixa();
    return InformacoesBasicasCaixaResponse(
      possuiSessaoAberta: false,
      podeEditarTiposRecebimento: true,
      tiposRecebimento: original.tiposRecebimento,
      caixas: [],
      caixaOuGuiche: [],
      formas: [],
    );
  }

  @override
  Future<List<TiposRecebimento>> listarTiposRecebimentoConfiguraveis() async =>
      (await getInformacoesBasicasDoCaixa()).tiposRecebimento;

  @override
  Future<TiposRecebimento> atualizarTipoRecebimentoConfiguravel({
    required String codigoTipo,
    required TiposRecebimento request,
  }) async {
    saved = request;
    return request;
  }
}
