import 'dart:convert';
import '../../support/pdv_permissoes_teste.dart';
import 'package:sixpos/providers/colaborador_autorizacoes_provider.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sixpos/data/datasources/operational_procedure_mock_data_source.dart';
import 'package:sixpos/data/models/caixa_models.dart';
import 'package:sixpos/data/models/documento_models.dart';
import 'package:sixpos/data/models/operacao_models.dart';
import 'package:sixpos/data/models/operational_procedure_flow_models.dart';
import 'package:sixpos/data/models/operational_procedure_models.dart';
import 'package:sixpos/data/models/produto_model.dart';
import 'package:sixpos/data/models/regionalizacao_models.dart';
import 'package:sixpos/data/models/venda_nao_liquidada_models.dart';
import 'package:sixpos/data/services/caixa/caixa_api_client.dart';
import 'package:sixpos/data/services/caixa/venda_nao_liquidada_api_client.dart';
import 'package:sixpos/data/services/regionalizacao/regionalizacao_api_client.dart';
import 'package:sixpos/design_system/helpers/six_theme_resolver.dart';
import 'package:sixpos/design_system/themes/six_mobile_color_scheme.dart';
import 'package:sixpos/domain/models/aparencia_models.dart';
import 'package:sixpos/domain/models/regionalizacao_models.dart';
import 'package:sixpos/domain/services/caixa/caixa_service.dart';
import 'package:sixpos/domain/services/operacao/operacao_service.dart';
import 'package:sixpos/domain/services/regionalizacao/regionalizacao_service.dart';
import 'package:sixpos/l10n/app_localizations.dart';
import 'package:sixpos/presentation/coordinators/operational_procedure_flow_coordinator.dart';
import 'package:sixpos/presentation/screens/opcoes_venda_mobile_screen.dart';
import 'package:sixpos/presentation/screens/pdv_mobile.dart' as pdv_base;
import 'package:sixpos/presentation/screens/pdv_mobile_screen.dart' as pdv_host;
import 'package:sixpos/providers/locale_settings_provider.dart';
import 'package:sixpos/providers/produtos_list_provider.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'accessToken': 'token-test',
      'idUnicoDaEmpresa': 'empresa-test',
      'userData': '{"keycloakId":"operator-test"}',
    });
    SixThemeResolver().atualizarTema(TemaSistema.claro);
  });

  tearDown(() {
    SixThemeResolver().atualizarTema(TemaSistema.claro);
  });

  for (final tema in _themeCases) {
    testWidgets('Grade do caixa em duas colunas no tema ${tema.description}', (tester) async {
      await _pumpPdv(
        tester,
        themeCase: tema,
        receber: true,
        assistencia: true,
        size: const Size(390, 844),
      );
      expect(find.text('Sessão ativa'), findsNothing);
      expect(find.byIcon(Icons.lock_outline_rounded), findsNothing);
      Rect card(String title) => tester.getRect(find.widgetWithText(Card, title));
      final venda = card('Nova venda');
      final assistencia = card('Nova assistência técnica');
      final vendas = card('Vendas a receber');
      final servicos = card('Serviços a receber');
      expect(venda.height, greaterThan(200));
      expect(venda.size, assistencia.size);
      expect(venda.size, vendas.size);
      expect(venda.size, servicos.size);
      expect(venda.top, assistencia.top);
      expect(venda.right, lessThan(assistencia.left));
      expect(venda.bottom, lessThan(vendas.top));
      expect(vendas.top, servicos.top);
      final operations = find.ancestor(
        of: find.text('Operações de caixa'),
        matching: find.byWidgetPredicate((widget) => widget is OutlinedButton),
      );
      expect(operations.hitTestable(), findsOneWidget);
      expect(tester.getSize(operations).width, greaterThan(350));
      expect(tester.takeException(), isNull);
    });

    testWidgets('Escolha de atendimento no tema ${tema.description}', (tester) async {
      await _pumpPdv(tester, themeCase: tema, receber: false, assistencia: true);
      expect(find.text('Como deseja atender?'), findsOneWidget);
      expect(find.text('Nova assistência técnica'), findsOneWidget);
      await _tapText(tester, 'Nova venda');
      await tester.pumpAndSettle();
      expect(find.text('Como deseja atender?'), findsNothing);
      expect(find.text('Adicionar produto ou serviço'), findsWidgets);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.text('Como deseja atender?'), findsOneWidget);
    });
  }

  testWidgets('Caixa permite rolar com fonte ampliada em tela pequena', (tester) async {
    await _pumpPdv(
      tester,
      themeCase: _darkTheme,
      receber: true,
      assistencia: true,
      size: const Size(320, 640),
      textScale: 1.6,
    );
    final venda = find.widgetWithText(Card, 'Nova venda');
    final assistencia = find.widgetWithText(Card, 'Nova assistência técnica');
    expect(tester.getRect(venda).bottom, lessThan(tester.getRect(assistencia).top));
    final operations = find.text('Operações de caixa');
    await tester.ensureVisible(operations);
    await tester.pumpAndSettle();
    expect(operations.hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Escolha de atendimento atualiza a contagem no card de vendas', (tester) async {
    final api = _FakeVendaNaoLiquidadaApiClient()..pendentes = [_pendingSale(), _pendingSale()];
    await _pumpPdv(tester, themeCase: _darkTheme, receber: true, assistencia: true,
      vendaNaoLiquidadaApiClient: api);
    final card = find.widgetWithText(Card, 'Vendas a receber');
    expect(find.descendant(of: card, matching: find.text('2')), findsOneWidget);
    api.pendentes = [];
    await tester.pump(const Duration(seconds: 20));
    await tester.pump();
    expect(find.descendant(of: card, matching: find.text('0')), findsOneWidget);
  });

  testWidgets('PDV executa o procedimento uma vez ao adicionar e respeita cancelamento', (
    WidgetTester tester,
  ) async {
    final List<Widget> destinations = <Widget>[];
    final List<ProcedureExecutionConfiguration> configurations =
        <ProcedureExecutionConfiguration>[];
    final OperationalProcedureFlowCoordinator coordinator =
        OperationalProcedureFlowCoordinator(
          dataSource: const OperationalProcedureMockDataSource(
            delay: Duration.zero,
            runtimeScenario: OperationalProcedureRuntimeMockScenario.required,
          ),
          runner: (
            _,
            OperationalProcedure procedure,
            ProcedureExecutionConfiguration configuration,
          ) async {
            configurations.add(configuration);
            expect(procedure.id, 'sale-start-required-parking');
            return const ProcedureFlowResult.continueOperation(
              completedProcedureIds: <String>['sale-start-required-parking'],
            );
          },
        );

    await _pumpMobile(
      tester,
      brightness: Brightness.dark,
      child: OpcoesVendaMobileScreen(
        procedureCoordinator: coordinator,
        onNavigate: (_, Widget page) => destinations.add(page),
      ),
    );

    await tester.tap(
      find.byKey(const ValueKey<String>('nova-venda-action-new-sale')),
    );
    await tester.pumpAndSettle();

    expect(configurations, isEmpty);
    expect(destinations.single, isA<pdv_host.PdvMobileScreen>());
    var selecoes = 0;
    await _pumpPdv(
      tester,
      themeCase: _themeCases.first,
      receber: false,
      procedureCoordinator: coordinator,
      productSelectionLauncher: () async {
        selecoes++;
        return null;
      },
    );
    expect(configurations, isEmpty);
    await _tapText(tester, 'Adicionar produto ou serviço');
    await tester.pumpAndSettle();
    await _tapText(tester, 'Adicionar produto ou serviço');
    await tester.pumpAndSettle();
    expect(selecoes, 2);
    expect(
      configurations.single.operationPoint,
      ProcedureOperationPoint.saleStartBefore,
    );

    final OperationalProcedureFlowCoordinator cancellingCoordinator =
        OperationalProcedureFlowCoordinator(
          dataSource: const OperationalProcedureMockDataSource(
            delay: Duration.zero,
            runtimeScenario: OperationalProcedureRuntimeMockScenario.required,
          ),
          runner: (_, __, ___) async => const ProcedureFlowResult.cancelled(),
        );
    await _pumpPdv(
      tester,
      themeCase: _themeCases.first,
      receber: false,
      procedureCoordinator: cancellingCoordinator,
      productSelectionLauncher: () async {
        selecoes++;
        return null;
      },
    );
    await _tapText(tester, 'Adicionar produto ou serviço');
    await tester.pumpAndSettle();
    expect(selecoes, 2);
    expect(tester.takeException(), isNull);
  });

  for (final themeCase in _themeCases) {
    testWidgets('skeleton do caixa até confirmar a sessão em ${themeCase.description}', (
      WidgetTester tester,
    ) async {
      final session = Completer<CaixaSessao?>();
      await _pumpPdv(
        tester,
        themeCase: themeCase,
        caixaApiClient: _FakeCaixaApiClient(sessionCompleter: session),
        settle: false,
      );
      final skeleton = find.byKey(const ValueKey('pdv-session-skeleton'));
      expect(skeleton, findsOneWidget);
      for (final icon in [
        Icons.shopping_bag_outlined,
        Icons.add_shopping_cart_rounded,
        Icons.payments_outlined,
        Icons.build_circle_outlined,
      ]) {
        expect(find.byIcon(icon), findsOneWidget);
      }
      expect(find.text('Verificando sessão do caixa'), findsNothing);
      expect(find.text('Abrir caixa'), findsNothing);
      session.complete(_openSession());
      await tester.pumpAndSettle();
      expect(skeleton, findsNothing);
      expect(find.text('Nova venda'), findsOneWidget);
      expect(find.text('Vendas a receber'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('operador só pode selecionar produtos depois de abrir o caixa', (
    WidgetTester tester,
  ) async {
    final session = Completer<CaixaSessao?>();
    final caixa = _FakeCaixaApiClient(sessionCompleter: session);
    var aberturas = 0;
    await _pumpPdv(
      tester,
      themeCase: _themeCases.first,
      caixaApiClient: caixa,
      cashOperationsLauncher: () async {
        aberturas++;
        caixa.session = _openSession();
      },
      settle: false,
    );
    await tester.pump();
    expect(find.text('Adicionar produto ou serviço'), findsNothing);
    session.complete(null);
    await tester.pumpAndSettle();
    await _tapText(tester, 'Nova venda');
    await tester.pumpAndSettle();
    expect(find.text('Adicionar produto ou serviço'), findsNothing);
    await tester.tap(find.text('Abrir caixa'));
    await tester.pumpAndSettle();
    expect(aberturas, 1);
    expect(find.text('Adicionar produto ou serviço'), findsWidgets);
  });

  testWidgets('vendedor registra venda sem caixa e sem receber nos dois temas', (
    WidgetTester tester,
  ) async {
    for (final _ThemeCase themeCase in _themeCases) {
      final Completer<CaixaSessao?> sessionCompleter =
          Completer<CaixaSessao?>();
      final _FakeCaixaApiClient caixaApiClient = _FakeCaixaApiClient(
        sessionCompleter: sessionCompleter,
      );
      final operacoes = _FakeOperacaoService();
      int cashNavigationCalls = 0;
      int productSelectionCalls = 0;

      await _pumpPdv(
        tester,
        themeCase: themeCase,
        caixaApiClient: caixaApiClient,
        operacaoService: operacoes,
        procedureCoordinator: _procedureCoordinator(runner: (_, __, ___) async => const ProcedureFlowResult.continueOperation(completedProcedureIds: [])),
        cashOperationsLauncher: () async {
          cashNavigationCalls += 1;
        },
        productSelectionLauncher: () async {
          productSelectionCalls += 1;
          return [_product(id: 'produto-1', name: 'Produto', price: 10)];
        },
        settle: false,
        receber: false,
      );
      await tester.pump();

      expect(_scaffoldBackground(tester), themeCase.colors.background);

      expect(caixaApiClient.sessaoAtualCalls, 1);

      sessionCompleter.complete(null);
      await tester.pumpAndSettle();
      await _tapText(tester, 'Nova venda');
      await tester.pumpAndSettle();

      expect(find.text('Operações de caixa'), findsNothing);
      await tester.tap(find.text('Adicionar produto ou serviço').first);
      await tester.pumpAndSettle();
      expect(productSelectionCalls, 1);
      expect(cashNavigationCalls, 0);
      expect(find.textContaining('Receber - '), findsNothing);
      await _tapText(tester, 'Continuar depois');
      await tester.pumpAndSettle();
      await _tapText(tester, 'Salvar venda em aberto');
      await tester.pumpAndSettle();
      expect(operacoes.finalizarCalls, 1);
      expect(operacoes.lastInput?.receberDepois, isTrue);
      expect(operacoes.lastInput?.formasPagamento, isEmpty);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('catalog handoff adds product and service to the cart', (
    WidgetTester tester,
  ) async {
    for (final _ThemeCase themeCase in _themeCases) {
      int catalogCalls = 0;
      await _pumpPdv(
        tester,
        themeCase: themeCase,
        productSelectionLauncher: () async {
          catalogCalls += 1;
          return <ProdutoModel>[
            _product(id: 'produto-1', name: _longProductName, price: 45.25),
            _product(id: 'produto-1', name: _longProductName, price: 45.25),
            _service(id: 'servico-1', name: _longServiceName, price: 99.5),
          ];
        },
      );

      await _tapText(tester, 'Adicionar produto ou serviço');
      await tester.pumpAndSettle();

      expect(catalogCalls, 1);
      expect(find.text(_longProductName), findsOneWidget);
      expect(find.text(_longServiceName), findsOneWidget);
      expect(find.text('Produto'), findsWidgets);
      expect(find.text('Serviço'), findsWidgets);
      expect(find.text('2'), findsWidgets);
      expect(find.text('Total'), findsOneWidget);
      expect(find.textContaining('R\$'), findsWidgets);
      expect(
        _hasDecoratedAncestorColor(
          tester,
          find.text('Itens da venda'),
          themeCase.colors.surface,
        ),
        isTrue,
      );
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('scanner uses controlled result and never touches the camera', (
    WidgetTester tester,
  ) async {
    int scannerCalls = 0;
    int productLookupCalls = 0;
    String? scannerResult = '789456';
    List<ProdutoModel> lookupResult = <ProdutoModel>[
      _product(id: 'scan-1', name: _scannerProductName, barcode: '789456'),
    ];

    await _pumpPdv(
      tester,
      themeCase: _darkTheme,
      barcodeScannerLauncher: () async {
        scannerCalls += 1;
        return scannerResult;
      },
      barcodeProductLoader: (_, String tipo) async {
        productLookupCalls += 1;
        expect(tipo, 'PRODUTO');
        return lookupResult;
      },
    );

    await _tapText(tester, 'Ler código de barras');
    await tester.pumpAndSettle();
    expect(scannerCalls, 1);
    expect(productLookupCalls, 1);
    expect(find.text(_scannerProductName), findsOneWidget);

    scannerResult = null;
    await _tapText(tester, 'Ler código de barras');
    await tester.pumpAndSettle();
    expect(scannerCalls, 2);
    expect(productLookupCalls, 1);

    scannerResult = '000000';
    lookupResult = const <ProdutoModel>[];
    await _tapText(tester, 'Ler código de barras');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 120));

    expect(scannerCalls, 3);
    expect(productLookupCalls, 2);
    expect(find.text(_scannerProductName), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('checkout finalizes sale once with exact fake service payload', (
    WidgetTester tester,
  ) async {
    final _FakeOperacaoService operacaoService = _FakeOperacaoService(
      completer: Completer<OperacaoInserirResponse>(),
    );
    int completedFeedbackCalls = 0;

    await _pumpPdv(
      tester,
      themeCase: _darkTheme,
      operacaoService: operacaoService,
      onSaleCompleted: () async {
        completedFeedbackCalls += 1;
      },
      nowProvider: () => DateTime(2026, 8, 8, 11, 30),
      productSelectionLauncher:
          () async => <ProdutoModel>[
            _product(id: 'produto-1', name: _longProductName, price: 45.25),
            _product(id: 'produto-1', name: _longProductName, price: 45.25),
            _service(id: 'servico-1', name: _longServiceName, price: 99.5),
          ],
    );

    await _tapText(tester, 'Adicionar produto ou serviço');
    await tester.pumpAndSettle();
    await _openPayment(tester);
    await _selectPayment(tester, 'Pix');
    expect(find.text('Dividir pagamento'), findsNothing);
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('split-tipo2')),'90,50');
    await tester.pumpAndSettle();
    final usar=find.byKey(const ValueKey('restante-tipo1'));
    await tester.ensureVisible(usar);
    await tester.pumpAndSettle();
    await tester.tap(usar);
    await tester.pumpAndSettle();
    expect(tester.widget<TextFormField>(find.byKey(const ValueKey('split-tipo1'))).controller!.text,'99,50');

    await _confirmPix(tester);

    expect(operacaoService.finalizarCalls, 1);
    expect(find.widgetWithText(FilledButton, 'Enviando...'), findsOneWidget);
    final FilledButton sendingButton = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'Enviando...'),
    );
    expect(sendingButton.onPressed, isNull);
    expect(operacaoService.finalizarCalls, 1);

    operacaoService.completer!.complete(
      OperacaoInserirResponse(uuid: 'operacao-pdv-1'),
    );
    await tester.pumpAndSettle();

    final OperacaoVendaInput input = operacaoService.lastInput!;
    expect(input.receberDepois, isFalse);
    expect(input.idColaborador, 'colab-pdv');
    expect(input.nomeColaborador, 'Operadora PDV');
    expect(input.dataOperacao, DateTime(2026, 8, 8, 11, 30));
    expect(input.itens, hasLength(2));
    expect(input.itens.first.idProduto, 'produto-1');
    expect(input.itens.first.quantidade, 2);
    expect(input.itens.first.valorUnitario, 45.25);
    expect(input.itens.first.ehServico, isFalse);
    expect(input.itens.last.idProduto, 'servico-1');
    expect(input.itens.last.ehServico, isTrue);
    expect(input.formasPagamento, hasLength(2));
    expect(
      input.formasPagamento
          .singleWhere((f) => f.codigo == 'TIPO2')
          .financeiro
          ?.contaFinanceiraId,
      'banco',
    );
    expect(
      input.formasPagamento.map((f) => f.codigo),
      containsAll(<String>['TIPO2', 'TIPO1']),
    );
    expect(
      input.formasPagamento.fold<double>(0, (sum, item) => sum + item.valor),
      closeTo(190, 0.001),
    );
    expect(completedFeedbackCalls, 1);
    expect(find.byType(SnackBar), findsNothing);
    expect(find.text(_longProductName), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('checkout validation and receive-later error preserve cart', (
    WidgetTester tester,
  ) async {
    final _FakeOperacaoService operacaoService = _FakeOperacaoService(
      error: Exception('backend recusou a venda mobile'),
    );
    int completedFeedbackCalls = 0;

    await _pumpPdv(
      tester,
      themeCase: _lightTheme,
      operacaoService: operacaoService,
      onSaleCompleted: () async {
        completedFeedbackCalls += 1;
      },
      productSelectionLauncher:
          () async => <ProdutoModel>[
            _product(id: 'produto-erro', name: _longProductName, price: 120),
          ],
    );

    await _tapText(tester, 'Adicionar produto ou serviço');
    await tester.pumpAndSettle();
    await _openPayment(tester);
    await _selectPayment(tester, 'Pix');
    expect(find.text('Dividir pagamento'), findsNothing);
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('split-tipo2')),'1,00');
    await tester.pumpAndSettle();
    expect(operacaoService.finalizarCalls, 0);
    expect(find.textContaining('119,00'),findsWidgets);
    expect(tester.widget<FilledButton>(find.widgetWithText(FilledButton,'Conferir parcial · R\$ 1,00')).onPressed,isNotNull);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await _tapText(tester,'Descartar');
    await tester.pumpAndSettle();
    expect(find.text(_longProductName), findsOneWidget);

    await tester.tap(find.widgetWithText(OutlinedButton, 'Continuar depois'));
    await tester.pumpAndSettle();
    expect(find.text('Continuar depois'), findsWidgets);
    await tester.tap(
      find.widgetWithText(FilledButton, 'Salvar venda em aberto'),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 260));

    expect(operacaoService.finalizarCalls, 1);
    expect(operacaoService.lastInput?.receberDepois, isTrue);
    expect(operacaoService.lastInput?.formasPagamento, isEmpty);
    expect(completedFeedbackCalls, 0);
    expect(find.text(_longProductName), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('checkout runs sale-finish procedure before continuing', (
    WidgetTester tester,
  ) async {
    final procedures = <String>[];
    final List<ProcedureExecutionConfiguration> configurations =
        <ProcedureExecutionConfiguration>[];
    final _FakeOperacaoService operacaoService = _FakeOperacaoService();

    await _pumpPdv(
      tester,
      themeCase: _darkTheme,
      operacaoService: operacaoService,
      procedureCoordinator: _procedureCoordinator(
        scenario: OperationalProcedureRuntimeMockScenario.required,
        runner: (
          _,
          OperationalProcedure procedure,
          ProcedureExecutionConfiguration configuration,
        ) async {
          procedures.add(procedure.id);
          configurations.add(configuration);
          return ProcedureFlowResult.continueOperation(
            completedProcedureIds: [procedure.id],
          );
        },
      ),
      productSelectionLauncher:
          () async => <ProdutoModel>[
            _product(id: 'produto-finish', name: _longProductName, price: 120),
          ],
    );

    await _tapText(tester, 'Adicionar produto ou serviço');
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(OutlinedButton, 'Continuar depois'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.widgetWithText(FilledButton, 'Salvar venda em aberto'),
    );
    await tester.pumpAndSettle();

    expect(procedures, ['sale-start-required-parking', 'parking-validation']);
    expect(configurations.map((item) => item.operationPoint), [
      ProcedureOperationPoint.saleStartBefore,
      ProcedureOperationPoint.saleFinishBefore,
    ]);
    expect(operacaoService.finalizarCalls, 1);
  });

  testWidgets('Continuar depois salva quantidade na venda retomada sem receber', (tester) async {
    final api = _FakeVendaNaoLiquidadaApiClient();
    final operacoes = _FakeOperacaoService();
    await _pumpPdv(tester, themeCase: _darkTheme, operacaoService: operacoes,
        vendaNaoLiquidadaApiClient: api, vendaNaoLiquidada: _pendingSale(), size: const Size(480, 1600));
    final aumentar = find.bySemanticsLabel('Aumentar quantidade').first;
    await tester.ensureVisible(aumentar);
    await tester.tap(aumentar);
    await tester.pumpAndSettle();
    await _tapText(tester, 'Continuar depois');
    expect(api.lastIdRecebimento, 'recebimento-pdv');
    expect(api.itensSalvos!.first.quantidade, 3);
    expect(api.liquidarCalls, 0);
    expect(operacoes.finalizarCalls, 0);
  });

  testWidgets('open sale receiving liquidates selected pending sale only', (
    WidgetTester tester,
  ) async {
    final _FakeOperacaoService operacaoService = _FakeOperacaoService();
    final _FakeVendaNaoLiquidadaApiClient vendaApiClient =
        _FakeVendaNaoLiquidadaApiClient();

    await _pumpPdv(
      tester,
      themeCase: _darkTheme,
      operacaoService: operacaoService,
      vendaNaoLiquidadaApiClient: vendaApiClient,
      vendaNaoLiquidada: _pendingSale(),
    );

    expect(find.text('Venda em aberto'), findsWidgets);
    expect(find.text(_longProductName), findsOneWidget);
    await _openPayment(tester);
    await _selectPayment(tester, 'Pix');
    await _confirmPix(tester);
    await tester.pumpAndSettle();

    expect(operacaoService.finalizarCalls, 0);
    expect(vendaApiClient.liquidarCalls, 1);
    expect(vendaApiClient.lastIdRecebimento, 'recebimento-pdv');
    expect(vendaApiClient.lastInput?.codigoTipoRecebimento, 'tipo2');
    expect(vendaApiClient.lastInput?.valorRecebido, 190);
    expect(vendaApiClient.lastInput?.idSessaoCaixa, 'sessao-pdv');
    expect(vendaApiClient.lastInput?.itens, hasLength(2));
    expect(tester.takeException(), isNull);
  });

  testWidgets('text scale 1.3 keeps PDV cart checkout and action reachable', (
    WidgetTester tester,
  ) async {
    for (final _ThemeCase themeCase in _themeCases) {
      final types = <TiposRecebimento>[
        _paymentType(
          codigo: 'tipo2',
          descricao: 'Pix instantâneo com confirmação operacional alongada',
          ordem: 1,
        ),
        _paymentType(
          codigo: 'tipo1',
          descricao: 'Dinheiro recebido no balcão principal',
          ordem: 2,
        ),
      ];
      await _pumpPdv(
        tester,
        themeCase: themeCase,
        size: const Size(360, 760),
        textScale: 1.3,
        paymentTypes: types,
        productSelectionLauncher:
            () async => <ProdutoModel>[
              _product(
                id: 'produto-longo',
                name: _veryLongProductName,
                price: 98765.43,
              ),
              _service(
                id: 'servico-longo',
                name: _veryLongServiceName,
                price: 12.34,
              ),
            ],
      );

      await _tapText(tester, 'Adicionar produto ou serviço');
      await tester.pumpAndSettle();
      expect(find.text(_veryLongProductName), findsOneWidget);
      expect(find.text(_veryLongServiceName), findsOneWidget);
      await _openPayment(tester, types: types);
      final pix = find.textContaining('Pix instantâneo');
      expect(pix, findsOneWidget);
      expect(
        MediaQuery.textScalerOf(tester.element(pix)).scale(10),
        closeTo(13, 0.01),
      );
      expect(find.text('Conferir recebimento').hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('keyboard inset keeps payment field and main action reachable', (
    WidgetTester tester,
  ) async {
    await _pumpPdv(
      tester,
      themeCase: _darkTheme,
      size: const Size(360, 780),
      viewInsets: const EdgeInsets.only(bottom: 320),
      productSelectionLauncher:
          () async => <ProdutoModel>[
            _product(id: 'produto-teclado', name: _longProductName, price: 150),
          ],
    );

    await _tapText(tester, 'Adicionar produto ou serviço');
    await tester.pumpAndSettle();
    await _openPayment(tester);
    await _selectPayment(tester, 'Pix');

    await _tapText(tester,'Receber parte');
    await tester.pumpAndSettle();
    final paymentField=find.byType(TextFormField).last;
    await Scrollable.ensureVisible(
      tester.element(paymentField.first),
      alignment: 0.5,
    );
    await tester.pump();
    await tester.showKeyboard(paymentField.first);
    expect(
      MediaQuery.viewInsetsOf(tester.element(paymentField.first)).bottom,
      320,
    );
    expect(tester.testTextInput.isVisible, isTrue);
    await tester.enterText(paymentField.first, '150,00');
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pumpAndSettle();
    await tester.pump();
    expect(tester.takeException(), isNull);

    expect(find.text('Continuar').hitTestable(),findsOneWidget);
    await _tapText(tester,'Continuar');
    await tester.pumpAndSettle();
    expect(find.textContaining('Conferir total').hitTestable(),findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

const _ThemeCase _darkTheme = _ThemeCase(
  description: 'dark',
  brightness: Brightness.dark,
  colors: SixMobileColorScheme.dark,
);

const _ThemeCase _lightTheme = _ThemeCase(
  description: 'light',
  brightness: Brightness.light,
  colors: SixMobileColorScheme.light,
);

const List<_ThemeCase> _themeCases = <_ThemeCase>[_darkTheme, _lightTheme];

const String _longProductName =
    'Produto comercial de balcão com nome longo para validar o PDV Mobile';
const String _longServiceName =
    'Serviço comercial vendido como item no carrinho do PDV';
const String _scannerProductName = 'Produto encontrado pelo scanner controlado';
const String _veryLongProductName =
    'Produto com nome extremamente longo para validar catálogo carrinho total e checkout em largura reduzida';
const String _veryLongServiceName =
    'Serviço comercial com descrição extensa vendido no mesmo fluxo do PDV Mobile';

class _ThemeCase {
  const _ThemeCase({
    required this.description,
    required this.brightness,
    required this.colors,
  });

  final String description;
  final Brightness brightness;
  final SixMobileColorScheme colors;
}

Future<void> _pumpPdv(
  WidgetTester tester, {
  required _ThemeCase themeCase,
  _FakeOperacaoService? operacaoService,
  _FakeCaixaApiClient? caixaApiClient,
  _FakeVendaNaoLiquidadaApiClient? vendaNaoLiquidadaApiClient,
  OperationalProcedureFlowCoordinator? procedureCoordinator,
  VendaNaoLiquidadaModel? vendaNaoLiquidada,
  pdv_base.PdvMobileProductSelectionLauncher? productSelectionLauncher,
  pdv_base.PdvMobileBarcodeScannerLauncher? barcodeScannerLauncher,
  pdv_base.PdvMobileBarcodeProductLoader? barcodeProductLoader,
  pdv_base.PdvMobileCashOperationsLauncher? cashOperationsLauncher,
  pdv_base.PdvMobileNowProvider? nowProvider,
  pdv_base.PdvMobileSaleCompletedFeedback? onSaleCompleted,
  List<TiposRecebimento>? paymentTypes,
  Size size = const Size(390, 900),
  double textScale = 1,
  EdgeInsets viewInsets = EdgeInsets.zero,
  bool settle = true,
  bool receber = true,
  bool assistencia = false,
}) async {
  final _FakeCaixaApiClient effectiveCaixaApiClient =
      caixaApiClient ??
      _FakeCaixaApiClient(paymentTypes: paymentTypes ?? _paymentTypes());

  await _pumpMobile(
    tester,
    brightness: themeCase.brightness,
    size: size,
    textScale: textScale,
    viewInsets: viewInsets,
    settle: settle,
    receber: receber,
    assistencia: assistencia,
    productFetch: (_) async => <ProdutoModel>[],
    child: pdv_base.PdvMobileScreen(
      vendaNaoLiquidada: vendaNaoLiquidada,
      conferirSaldo: (_, input) async {
        expect(input.itens, isNotEmpty);
        return true;
      },
      operacaoService: operacaoService ?? _FakeOperacaoService(),
      caixaService: CaixaService(apiClient: effectiveCaixaApiClient),
      vendaNaoLiquidadaApiClient:
          vendaNaoLiquidadaApiClient ?? _FakeVendaNaoLiquidadaApiClient(),
      productSelectionLauncher: productSelectionLauncher,
      barcodeScannerLauncher: barcodeScannerLauncher,
      barcodeProductLoader: barcodeProductLoader,
      cashOperationsLauncher: cashOperationsLauncher,
      currentUserIdProvider: () async => 'colab-pdv',
      currentUserNameProvider: () => 'Operadora PDV',
      nowProvider: nowProvider ?? () => DateTime(2026, 8, 8, 10, 0),
      procedureCoordinator: procedureCoordinator ?? _procedureCoordinator(),
      onSaleCompleted: onSaleCompleted,
    ),
  );
  if (settle && !assistencia && vendaNaoLiquidada == null) {
    await _tapText(tester, 'Nova venda');
    await tester.pumpAndSettle();
  }
}

Future<void> _pumpMobile(
  WidgetTester tester, {
  required Widget child,
  required Brightness brightness,
  Size size = const Size(390, 900),
  double textScale = 1,
  EdgeInsets viewInsets = EdgeInsets.zero,
  Future<List<ProdutoModel>> Function(Map<String, String>? headers)?
  productFetch,
  bool settle = true,
  bool receber = true,
  bool assistencia = false,
}) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump();

  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });

  final bool isDark = brightness == Brightness.dark;
  SixThemeResolver().atualizarTema(
    isDark ? TemaSistema.escuro : TemaSistema.claro,
  );

  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<ColaboradorAutorizacoesProvider>(create: (_) => PermissoesPdvTeste(receber: receber, assistencia: assistencia)),
        ChangeNotifierProvider<LocaleSettingsProvider>(
          create:
              (_) => LocaleSettingsProvider(
                regionalizacaoService: RegionalizacaoService(
                  apiClient: _FakeRegionalizacaoApiClient(),
                ),
              ),
        ),
        ChangeNotifierProvider<ProdutosListProvider<ProdutoModel>>(
          create:
              (_) => ProdutosListProvider<ProdutoModel>(
                fetchFunction: productFetch ?? (_) async => <ProdutoModel>[],
              ),
        ),
      ],
      child: MaterialApp(
        locale: const Locale('pt'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        theme: ThemeData.light(),
        darkTheme: ThemeData.dark(),
        themeMode: isDark ? ThemeMode.dark : ThemeMode.light,
        home: child,
        builder:
            (context, navigator) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                disableAnimations: true,
                accessibleNavigation: true,
                size: size,
                devicePixelRatio: 1,
                textScaler: TextScaler.linear(textScale),
                viewInsets: viewInsets,
              ),
              child: navigator!,
            ),
      ),
    ),
  );

  await tester.pump();
  if (settle) {
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pumpAndSettle();
  }
}

Future<void> _tapText(WidgetTester tester, String text) async {
  final Finder finder = find.text(text);
  if (finder.evaluate().isEmpty) {
    await tester.scrollUntilVisible(
      finder,
      260,
      scrollable: find.byType(Scrollable).first,
    );
  } else {
    await Scrollable.ensureVisible(
      tester.element(finder.first),
      alignment: 0.65,
    );
  }
  await tester.pump();
  await tester.tap(finder.first);
}

OperationalProcedureFlowCoordinator _procedureCoordinator({
  OperationalProcedureRuntimeMockScenario scenario =
      OperationalProcedureRuntimeMockScenario.none,
  OperationalProcedureRunner? runner,
}) {
  return OperationalProcedureFlowCoordinator(
    dataSource: OperationalProcedureMockDataSource(
      delay: Duration.zero,
      runtimeScenario: scenario,
    ),
    runner:
        runner ??
        (_, procedure, __) async => ProcedureFlowResult.continueOperation(
          completedProcedureIds: [procedure.id],
        ),
  );
}

Future<void> _scrollUntilVisible(WidgetTester tester, String text) async {
  final Finder finder = find.text(text);
  if (finder.evaluate().isEmpty) {
    await tester.scrollUntilVisible(
      finder,
      260,
      scrollable: find.byType(Scrollable).first,
    );
  } else {
    await Scrollable.ensureVisible(
      tester.element(finder.first),
      alignment: 0.7,
    );
  }
  await tester.pump();
}

Future<void> _openPayment(
  WidgetTester tester, {
  List<TiposRecebimento>? types,
}) async {
  await http.runWithClient(
    () async {
      final receber = find.textContaining('Receber - ');
      expect(receber, findsOneWidget);
      expect(find.byKey(const ValueKey('sale-date-card')),findsNothing);
      await _tapText(tester,tester.widget<Text>(receber).data!);
      await tester.pumpAndSettle();
      expect(find.text('Como o cliente vai pagar?'),findsOneWidget);
    },
    () => MockClient((request) async {
      if (!request.url.path.endsWith('/caixa/informacoes-basicas')) {
        return http.Response('', 404);
      }
      return http.Response(
        jsonEncode({'tiposRecebimento': types ?? _paymentTypes()}),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    }),
  );
}

// O indicador da tela de recebimento continua animando atrás do seletor de destino.
Future<void> _pumpDestinationTransition(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
  await tester.pump();
}

Future<void> _confirmPix(WidgetTester tester) async {
  await http.runWithClient(
    () async {
      await _tapText(tester, r'Conferir total · R$ 190,00');
      await _pumpDestinationTransition(tester);
      await _tapText(tester,r'Confirmar R$ 190,00');
      await _pumpDestinationTransition(tester);
      expect(find.text('Conta prevista: Não informada'), findsOneWidget);
      await _tapText(tester, 'Conta prevista: Não informada');
      await _pumpDestinationTransition(tester);
      await _tapText(tester, 'Banco teste');
      await _pumpDestinationTransition(tester);
      await _tapText(tester, 'Salvar');
      await _pumpDestinationTransition(tester);
      await _pumpDestinationTransition(tester);
    },
    () => MockClient((request) async {
      if (!request.url.path.contains('/agenda-financeira/configuracoes/')) {
        return http.Response('', 404);
      }
      return http.Response(
        request.url.path.endsWith('/CONTAS')
            ? '[{"id":"banco","nome":"Banco teste","tipo":"BANCO","ativo":true}]'
            : '[]',
        200,
      );
    }),
  );
}

Future<void> _selectPayment(WidgetTester tester, String label) async {
  expect(find.text(label), findsWidgets);
  await _scrollUntilVisible(tester, label);
  await tester.tap(find.text(label).first);
  await tester.pumpAndSettle();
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

ProdutoModel _product({
  required String id,
  required String name,
  double price = 45.25,
  String? barcode,
}) {
  return ProdutoModel(
    id: id,
    ativo: true,
    codigoDeBarras: barcode ?? 'COD-$id',
    nomeProduto: name,
    tipoProduto: 'PRODUTO',
    modeloProduto: 'UN',
    estoqueMaximo: 10,
    estoqueMinimo: 1,
    precoVenda: price,
    objComissao: ObjComissao(
      produtoTemComissaoEspecial: false,
      valorFixoDeComissaoParaEsseProduto: 0,
    ),
  );
}

ProdutoModel _service({
  required String id,
  required String name,
  double price = 99.5,
}) {
  return ProdutoModel(
    id: id,
    ativo: true,
    codigoDeBarras: 'SERV-$id',
    nomeProduto: name,
    tipoProduto: 'SERVICO',
    modeloProduto: 'UN',
    estoqueMaximo: 0,
    estoqueMinimo: 0,
    precoVenda: price,
    objComissao: ObjComissao(
      produtoTemComissaoEspecial: false,
      valorFixoDeComissaoParaEsseProduto: 0,
    ),
  );
}

VendaNaoLiquidadaModel _pendingSale() {
  return VendaNaoLiquidadaModel(
    idRecebimento: 'recebimento-pdv',
    idOperacaoFinanceira: 'financeiro-pdv',
    idOperacaoApp: 'operacao-pdv-aberta',
    descricao: 'Venda PDV em aberto',
    valorOriginal: 190,
    valorAberto: 190,
    status: 'PENDENTE',
    codigoTipoRecebimento: 'tipo2',
    dataCompetencia: DateTime(2026, 8, 8),
    dataVencimento: DateTime(2026, 8, 15),
    idCliente: '',
    nomeCliente: '',
    idColaboradorCriacao: 'colab-pdv',
    nomeColaboradorCriacao: 'Operadora PDV',
    itens: <VendaNaoLiquidadaItemModel>[
      VendaNaoLiquidadaItemModel(
        idProduto: 'produto-1',
        nome: _longProductName,
        quantidade: 2,
        valorUnitario: 45.25,
        ehServico: false,
      ),
      VendaNaoLiquidadaItemModel(
        idProduto: 'servico-1',
        nome: _longServiceName,
        quantidade: 1,
        valorUnitario: 99.5,
        ehServico: true,
      ),
    ],
    recebimentos: const <VendaNaoLiquidadaRecebimentoModel>[],
  );
}

List<TiposRecebimento> _paymentTypes() {
  return <TiposRecebimento>[
    _paymentType(codigo: 'tipo2', descricao: 'Pix', ordem: 1),
    _paymentType(codigo: 'tipo1', descricao: 'Dinheiro', ordem: 2),
    _paymentType(codigo: 'tipo3', descricao: 'Cartão crédito', ordem: 3),
  ];
}

TiposRecebimento _paymentType({
  required String codigo,
  required String descricao,
  required int ordem,
}) {
  return TiposRecebimento(
    codigoTipo: codigo,
    descricaoExibicao: descricao,
    naturezaRecebimento: 'imediato',
    aceitaParcelamento: false,
    ativo: true,
    exigeCliente: false,
    ordemExibicao: ordem,
    corHex: '',
    icone: '',
  );
}

class _FakeOperacaoService implements OperacaoService {
  _FakeOperacaoService({this.completer, this.error});

  Completer<OperacaoInserirResponse>? completer;
  Object? error;
  int finalizarCalls = 0;
  int printCalls = 0;
  OperacaoVendaInput? lastInput;

  @override
  Future<OperacaoInserirResponse> finalizarVenda(OperacaoVendaInput input) {
    finalizarCalls += 1;
    lastInput = input;
    final Object? currentError = error;
    if (currentError != null) throw currentError;
    final Completer<OperacaoInserirResponse>? currentCompleter = completer;
    if (currentCompleter != null) return currentCompleter.future;
    return Future<OperacaoInserirResponse>.value(
      OperacaoInserirResponse(uuid: 'operacao-pdv'),
    );
  }

  @override
  Future<DocumentoPdfResponse> imprimirComprovanteDaOperacao({
    required String idOperacao,
    required FormatoImpressaoOperacao formato,
  }) async {
    printCalls += 1;
    return const DocumentoPdfResponse(
      arquivoBase64: '',
      nomeArquivo: 'comprovante.pdf',
      mimeType: 'application/pdf',
      tamanhoBytes: 0,
    );
  }
}

class _FakeVendaNaoLiquidadaApiClient extends VendaNaoLiquidadaApiClient {
  _FakeVendaNaoLiquidadaApiClient()
    : super(httpClient: MockClient((_) async => http.Response('{}', 200)));

  List<VendaNaoLiquidadaModel> pendentes = [];
  @override
  Future<List<VendaNaoLiquidadaModel>> listar() async => pendentes;

  int liquidarCalls = 0;
  List<VendaNaoLiquidadaItemModel>? itensSalvos;

  @override
  Future<void> salvarItens(VendaNaoLiquidadaModel venda, List<VendaNaoLiquidadaItemModel> itens) async {
    lastIdRecebimento = venda.idRecebimento;
    itensSalvos = itens;
  }

  String? lastIdRecebimento;
  LiquidarVendaNaoLiquidadaInput? lastInput;

  @override
  Future<VendaNaoLiquidadaModel> liquidar({
    required String idRecebimento,
    required LiquidarVendaNaoLiquidadaInput input,
  }) async {
    liquidarCalls += 1;
    lastIdRecebimento = idRecebimento;
    lastInput = input;
    return _pendingSale();
  }
}

class _FakeCaixaApiClient implements CaixaApiClient {
  _FakeCaixaApiClient({
    this.sessionCompleter,
    List<TiposRecebimento>? paymentTypes,
  }) : paymentTypes = paymentTypes ?? _paymentTypes();

  CaixaSessao? session = _openSession();
  Completer<CaixaSessao?>? sessionCompleter;
  Object? sessionError;
  List<TiposRecebimento> paymentTypes;
  int informacoesBasicasCalls = 0;
  int sessaoAtualCalls = 0;

  @override
  Future<InformacoesBasicasCaixaResponse> getInformacoesBasicasDoCaixa() async {
    informacoesBasicasCalls += 1;
    return InformacoesBasicasCaixaResponse(
      possuiSessaoAberta: true,
      tiposRecebimento: paymentTypes,
      caixas: const <String>[],
      caixaOuGuiche: const <CaixaOuGuiche>[],
      formas: const <FormaMovimento>[],
    );
  }

  @override
  Future<CaixaSessao?> getSessaoAtual() {
    sessaoAtualCalls += 1;
    final Object? error = sessionError;
    if (error != null) throw error;
    final Completer<CaixaSessao?>? completer = sessionCompleter;
    if (completer != null && !completer.isCompleted) {
      return completer.future;
    }
    return Future<CaixaSessao?>.value(session ?? _openSession());
  }

  @override
  Future<List<CaixaSessao>> getSessoesAbertas() {
    final CaixaSessao? currentSession = session;
    return Future<List<CaixaSessao>>.value(
      currentSession == null
          ? const <CaixaSessao>[]
          : <CaixaSessao>[currentSession],
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

CaixaSessao _openSession() {
  return CaixaSessao(
    idSessaoCaixa: 'sessao-pdv',
    nomeCaixa: 'Caixa PDV Mobile',
    idCaixaOuGuiche: 'caixa-pdv',
    idColaboradorAbertura: 'colab-caixa',
    nomeColaboradorAbertura: 'Operador do caixa',
    dataHoraAbertura: '2026-08-08T08:00:00',
    valorAbertura: 150,
    status: 'aberta',
  );
}

class _FakeRegionalizacaoApiClient implements RegionalizacaoApiClient {
  @override
  Future<ConfiguracaoRegionalizacaoResponse> buscarRegionalizacao() async {
    return ConfiguracaoRegionalizacaoResponse.fromJson(
      ConfiguracaoRegionalizacaoSistema.defaultConfiguration().toTestJson(),
    );
  }

  @override
  Future<ConfiguracaoRegionalizacaoResponse> salvarRegionalizacao(
    SalvarConfiguracaoRegionalizacaoRequest request,
  ) async {
    return ConfiguracaoRegionalizacaoResponse.fromJson(request.toJson());
  }
}

extension on ConfiguracaoRegionalizacaoSistema {
  Map<String, dynamic> toTestJson() {
    return <String, dynamic>{
      'languageCode': languageCode,
      'countryCode': countryCode,
      'currencyCode': formatting.currencyCode,
      'timeZone': formatting.timeZone,
      'dateFormat': formatting.dateFormat,
      'timeFormat': formatting.timeFormat,
      'decimalSeparator': formatting.decimalSeparator,
      'thousandSeparator': formatting.thousandSeparator,
      'firstDayOfWeek': formatting.firstDayOfWeek,
      'numberPattern': formatting.numberPattern,
      'decimalPlaces': formatting.decimalPlaces,
      'allowMultipleCurrencies': formatting.allowMultipleCurrencies,
      'applyFinancialRounding': formatting.applyFinancialRounding,
    };
  }
}
