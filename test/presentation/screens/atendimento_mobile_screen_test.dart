import 'package:sixpos/presentation/components/six_visual_asset_shimmer.dart';
import '../../support/company_app.dart';
import 'package:sixpos/presentation/components/mobile/six_imagem_canetinha.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:sixpos/presentation/navigation/mobile_navigation_controller.dart';
import '../../support/pdv_permissoes_teste.dart';
import 'package:sixpos/providers/colaborador_autorizacoes_provider.dart';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sixpos/data/datasources/operational_procedure_mock_data_source.dart';
import 'package:sixpos/data/models/atendimento_tecnico_models.dart';
import 'package:sixpos/data/models/colaborador_usuario_model.dart';
import 'package:sixpos/data/models/dominio_models.dart';
import 'package:sixpos/data/models/operational_procedure_flow_models.dart';
import 'package:sixpos/data/models/regionalizacao_models.dart';
import 'package:sixpos/data/services/colaborador_usuario/colaborador_usuario_api_client.dart';
import 'package:sixpos/data/services/regionalizacao/regionalizacao_api_client.dart';
import 'package:sixpos/domain/models/regionalizacao_models.dart';
import 'package:sixpos/domain/services/atendimento_tecnico/atendimento_tecnico_service.dart';
import 'package:sixpos/domain/services/regionalizacao/regionalizacao_service.dart';
import 'package:sixpos/presentation/components/nav_bar_mobile.dart';
import 'package:sixpos/presentation/coordinators/operational_procedure_flow_coordinator.dart';
import 'package:sixpos/presentation/screens/atendimento_mobile_screen.dart';
import 'package:sixpos/presentation/screens/atendimentos_tecnicos_mobile_screen.dart';
import 'package:sixpos/presentation/screens/atendimentos_tecnicos_pendentes_pagamento_mobile_screen.dart';
import 'package:sixpos/presentation/screens/opcoes_venda_mobile_screen.dart';
import 'package:sixpos/presentation/screens/opcoes_servicos_atendimento_mobile_screen.dart';
import 'package:sixpos/providers/locale_settings_provider.dart';
import 'package:sixpos/providers/usuario_provider.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({
      'idUnicoDaEmpresa': 'empresa-teste',
    });
    UsuarioProvider().clear();
  });

  testWidgets('Atendimento volta ao topo ao retornar pela barra', (tester) async {
    final tabs = MobileNavigationController(initialIndex: MobileNavigationController.serviceIndex);
    addTearDown(tabs.dispose);
    await _pumpAtendimento(tester, size: const Size(390, 540), tabs: tabs);
    final controller = tester.widget<ListView>(find.byType(ListView)).controller!;
    controller.jumpTo(140);
    await tester.pump();
    expect(controller.offset, greaterThan(0));
    tabs.select(MobileNavigationController.catalogIndex);
    await tester.pump();
    tabs.select(MobileNavigationController.serviceIndex);
    await tester.pumpAndSettle();
    expect(controller.offset, 0);
  });

  testWidgets('a barra abre os cinco destinos e mantém a aba ativa', (tester) async {
    final controller = MobileNavigationController();
    addTearDown(controller.dispose);
    await tester.pumpCompanyApp(
      MaterialApp(
        locale: const Locale('pt', 'BR'),
        supportedLocales: const [Locale('pt', 'BR')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: MobileNavigationScope(
          controller: controller,
          child: const Scaffold(bottomNavigationBar: NavBarMobile()),
        ),
      ),
    );
    expect(find.text('Configurações'), findsNothing);
    for (final entry in {
      'Atendimento': MobileNavigationController.serviceIndex,
      'Catálogo': MobileNavigationController.catalogIndex,
      'Pessoas': MobileNavigationController.peopleIndex,
      'Financeiro': MobileNavigationController.financeIndex,
      'Início': MobileNavigationController.dashIndex,
    }.entries) {
      await tester.tap(find.text(entry.key));
      await tester.pumpAndSettle();
      expect(controller.value, entry.value);
    }
  });

  testWidgets('exibe ações principais sem seção acompanhe hoje', (
    WidgetTester tester,
  ) async {
    await _pumpAtendimento(tester);

    expect(find.text('Como podemos ajudar hoje?'), findsNothing);
    expect(find.descendant(of: find.byType(AppBar), matching: find.text('Atendimento')), findsOneWidget);
    expect(find.text('Frente de caixa'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey<String>('atendimento-action-new-service')),
        matching: find.text('Assistências técnicas'),
      ),
      findsOneWidget,
    );
    expect(find.text('Receber'), findsNothing);
    expect(find.text('Compras'), findsOneWidget);
    expect(find.text('Acompanhe hoje'), findsNothing);
    expect(find.text('Mais opções'), findsNothing);
    expect(find.text('Operações de caixa'), findsOneWidget);
    expect(find.text('Devoluções e trocas'), findsOneWidget);
    expect(find.text('Consultar vendas'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Compras é exibido sem navegação', (tester) async {
    final destinos = await _pumpAtendimento(tester);
    final card = find.byKey(const ValueKey<String>('atendimento-action-purchases'));
    await tester.ensureVisible(card);
    expect(find.descendant(of: card, matching: find.text('Compras')), findsOneWidget);
    await tester.tap(card);
    await tester.pump();
    expect(destinos, isEmpty);
  });

  testWidgets('exibe o cartão inativo de Compras também sem permissão de consulta', (tester) async {
    await _pumpAtendimento(tester, consultarCompras: false);
    expect(find.byKey(const ValueKey<String>('atendimento-action-purchases')), findsOneWidget);
  });

  testWidgets('mantém layout sem overflow entre 320 e 430 px', (
    WidgetTester tester,
  ) async {
    for (final double width in <double>[320, 360, 390, 430]) {
      await _pumpAtendimento(tester, size: Size(width, 900));
      _expectActionCardHierarchy(tester);
      expect(tester.takeException(), isNull, reason: 'largura $width');
    }
  });

  testWidgets('mantém layout sem overflow com texto ampliado', (
    WidgetTester tester,
  ) async {
    await _pumpAtendimento(tester, size: const Size(320, 940), textScale: 1.35);

    expect(find.text('Frente de caixa'), findsOneWidget);
    _expectActionCardHierarchy(tester);
    expect(tester.takeException(), isNull);
  });

  testWidgets('exibe a consulta bloqueada quando o perfil não pode consultar', (tester) async {
    final destinos = await _pumpAtendimento(tester, consultar: false);
    final card = find.byKey(const ValueKey<String>('atendimento-action-consult-sales'));
    await tester.ensureVisible(card);
    expect(find.descendant(of: card, matching: find.text('Consultar vendas')), findsOneWidget);
    expect(find.descendant(of: card, matching: find.text('Acesso restrito')), findsOneWidget);
    await tester.tap(card);
    await tester.pump();
    expect(destinos, isEmpty);
  });

  testWidgets('consulta sem arte preserva o card nos temas claro e escuro', (
    WidgetTester tester,
  ) async {
    for (final brightness in Brightness.values) {
      await _pumpAtendimento(tester, brightness: brightness);
      final card = find.byKey(const ValueKey<String>('atendimento-action-consult-sales'));
      expect(find.descendant(of: card, matching: find.text('Consultar vendas')), findsOneWidget);
      expect(find.descendant(of: card, matching: find.byType(Image)), findsNothing);
      _expectActionCardHierarchy(tester);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('preserva as navegações e abre devoluções pelo atendimento', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({'idUnicoDaEmpresa': 'empresa-teste'});
    final List<String> navigations = await _pumpAtendimento(tester);

    await tester.tap(
      find.byKey(const ValueKey<String>('atendimento-action-new-sale')),
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const ValueKey<String>('atendimento-action-new-service')),
    );
    await tester.pump();
    await tester.tap(
      find.byKey(const ValueKey<String>('atendimento-action-purchases')),
    );
    await tester.pump();
    await tester.tap(
      find.byKey(const ValueKey<String>('atendimento-action-cash')),
    );
    await tester.pump();
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const ValueKey<String>('atendimento-action-return')),
    );
    await tester.pump();

    final consulta = find.byKey(const ValueKey<String>('atendimento-action-consult-sales'));
    await tester.ensureVisible(consulta);
    await tester.tap(consulta);
    await tester.pump();

    final autorizacoes = find.byKey(
      const ValueKey<String>('atendimento-action-approvals'),
    );
    await tester.ensureVisible(autorizacoes);
    await tester.pumpAndSettle();
    await tester.tap(autorizacoes);
    await tester.pump();

    expect(navigations, <String>[
      'PdvMobileScreen',
      'AtendimentosTecnicosMobileScreen',
      'OperacoesCaixaMobileScreen',
      'DevolucoesProdutosMobileScreen',
      'ConsultaVendasMobileScreen',
      'NotificacoesMobileScreen',
    ]);
    expect(find.text('Em breve'), findsNothing);
  });

  testWidgets('restaura a ordem independente dos menus Mobile', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'idUnicoDaEmpresa': 'empresa-teste',
      'sixapp.preferenciasIndividuaisDoUsuario': jsonEncode(<String, dynamic>{
        'ordemCardsAtendimentoMobile': <String>[
          'RECEBER',
          'NOVA_VENDA',
          'DEVOLUCAO',
          'NOVO_SERVICO',
          'OPERACOES_CAIXA',
        ],
        'ordemCardsVendasMobile': <String>[
          'CONSULTAR_VENDAS',
          'NOVA_VENDA',
          'VENDAS_A_RECEBER',
        ],
        'ordemCardsServicosMobile': <String>[
          'SERVICOS_EM_ANDAMENTO',
          'ORCAMENTOS_AGUARDANDO_APROVACAO',
          'SERVICOS_JA_ENCERRADOS',
          'NOVO_SERVICO',
        ],
        'ordemCardsReceberMobile': <String>[
          'SERVICOS_A_RECEBER',
          'VENDAS_A_RECEBER',
        ],
      }),
    });

    await _pumpAtendimento(tester);
    _expectActionCardHierarchy(tester);
    final compras = find.byKey(const ValueKey<String>('atendimento-action-purchases'));
    final vender = find.byKey(const ValueKey<String>('atendimento-action-new-sale'));
    expect(tester.getTopLeft(compras).dx, lessThan(tester.getTopLeft(vender).dx));

    await _pumpNovaVenda(tester);
    expect(
      tester
          .getTopLeft(
            find.byKey(const ValueKey<String>('nova-venda-action-history')),
          )
          .dy,
      lessThan(
        tester
            .getTopLeft(
              find.byKey(const ValueKey<String>('nova-venda-action-new-sale')),
            )
            .dy,
      ),
    );

    await _pumpServicos(tester);
    expect(
      tester
          .getTopLeft(
            find.byKey(const ValueKey<String>('servicos-action-in-progress')),
          )
          .dy,
      lessThan(
        tester
            .getTopLeft(
              find.byKey(const ValueKey<String>('servicos-action-new-service')),
            )
            .dy,
      ),
    );

  });

  testWidgets('usa ilustrações canetinha temáticas nos novos menus', (
    WidgetTester tester,
  ) async {
    await _pumpNovaVenda(tester);
    expect(find.byType(SixVisualAssetShimmer), findsWidgets);

    await _pumpServicos(tester);
    expect(find.byType(SixImagemCanetinha), findsWidgets);

    expect(tester.takeException(), isNull);
  });

  testWidgets('menu de venda oculta a consulta sem permissão', (tester) async {
    await _pumpNovaVenda(tester, consultar: false);
    expect(find.byKey(const ValueKey<String>('nova-venda-action-history')), findsNothing);
    expect(find.byKey(const ValueKey<String>('nova-venda-action-new-sale')), findsOneWidget);
  });

  testWidgets('menu de nova venda abre PDV, recebimentos e histórico', (
    WidgetTester tester,
  ) async {
    final List<String> navigations = await _pumpNovaVenda(tester);

    expect(find.text('Vendas'), findsWidgets);
    expect(find.text('Vendas a receber'), findsOneWidget);
    expect(find.text('Consultar vendas'), findsOneWidget);
    expect(find.text('Consultar histórico de vendas'), findsOneWidget);
    expect(find.text('Em breve'), findsNothing);

    await tester.tap(
      find.byKey(const ValueKey<String>('nova-venda-action-new-sale')),
    );
    await tester.pump();
    await tester.tap(
      find.byKey(const ValueKey<String>('nova-venda-action-receive')),
    );
    await tester.pump();
    await tester.tap(
      find.byKey(const ValueKey<String>('nova-venda-action-history')),
    );
    await tester.pump();

    expect(navigations, <String>[
      'PdvMobileScreen',
      'VendasNaoLiquidadasMobileScreen',
      'ConsultaVendasMobileScreen',
    ]);
    expect(tester.takeException(), isNull);
  });

  testWidgets('menu de nova venda mantém três cards sem overflow mobile', (
    WidgetTester tester,
  ) async {
    for (final double width in <double>[320, 360, 390, 430]) {
      await _pumpNovaVenda(tester, size: Size(width, 760));

      expect(find.text('Vendas'), findsWidgets);
      expect(find.text('Vendas a receber'), findsOneWidget);
      expect(find.text('Consultar vendas'), findsOneWidget);
      expect(find.text('Em breve'), findsNothing);
      expect(tester.takeException(), isNull, reason: 'largura $width');
    }
  });

  testWidgets('menu de serviços abre listagens filtradas e orçamentos', (
    WidgetTester tester,
  ) async {
    final List<Widget> navigations = await _pumpServicos(tester);

    expect(
      find.descendant(
        of: find.byKey(const ValueKey<String>('servicos-action-new-service')),
        matching: find.text('Nova assistência técnica'),
      ),
      findsOneWidget,
    );
    expect(find.text('Assistências técnicas em andamento'), findsOneWidget);
    expect(find.text('Orçamentos aguardando aprovação'), findsOneWidget);
    expect(find.text('Assistências técnicas encerradas'), findsOneWidget);
    expect(
      find.text('Consulte serviços que ainda precisam da aprovação do cliente'),
      findsOneWidget,
    );

    await tester.tap(
      find.byKey(const ValueKey<String>('servicos-action-in-progress')),
    );
    await tester.pump();
    await tester.tap(
      find.byKey(const ValueKey<String>('servicos-action-waiting-approval')),
    );
    await tester.pump();
    await tester.tap(
      find.byKey(const ValueKey<String>('servicos-action-closed-services')),
    );
    await tester.pump();

    expect(
      navigations.map((Widget page) => page.runtimeType.toString()),
      <String>[
        'AtendimentosTecnicosMobileScreen',
        'AtendimentosTecnicosMobileScreen',
        'AtendimentosTecnicosMobileScreen',
      ],
    );
    final AtendimentosTecnicosMobileScreen approvalPage =
        navigations[1] as AtendimentosTecnicosMobileScreen;
    final AtendimentosTecnicosMobileScreen closedPage =
        navigations[2] as AtendimentosTecnicosMobileScreen;
    final AtendimentosTecnicosMobileScreen inProgressPage =
        navigations.first as AtendimentosTecnicosMobileScreen;
    expect(inProgressPage.listContext.statusFilter, isNull);
    expect(approvalPage.listContext.statusFilter, 'WAITING_CUSTOMER_APROVAL');
    expect(
      approvalPage.listContext.titleFallback,
      'Orçamentos aguardando aprovação',
    );
    expect(closedPage.listContext.statusFilter, 'FINALIZED_GROUP');
    expect(closedPage.listContext.titleFallback, 'Serviços já encerrados');
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'novo serviço do menu técnico dispara o procedimento operacional',
    (WidgetTester tester) async {
      int triggerCalls = 0;
      final OperationalProcedureFlowCoordinator procedureCoordinator =
          OperationalProcedureFlowCoordinator(
            dataSource: const OperationalProcedureMockDataSource(
              delay: Duration.zero,
              scenario: OperationalProcedureMockScenario.success,
            ),
            runner: (_, __, ___) async {
              triggerCalls++;
              return const ProcedureFlowResult.cancelled();
            },
          );

      await _pumpServicos(tester, procedureCoordinator: procedureCoordinator);

      await tester.tap(
        find.byKey(const ValueKey<String>('servicos-action-new-service')),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(triggerCalls, 1);
      expect(
        find.descendant(
          of: find.byKey(const ValueKey<String>('servicos-action-new-service')),
          matching: find.text('Nova assistência técnica'),
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'novo atendimento da lista técnica dispara o procedimento operacional',
    (WidgetTester tester) async {
      int triggerCalls = 0;
      final OperationalProcedureFlowCoordinator procedureCoordinator =
          OperationalProcedureFlowCoordinator(
            dataSource: const OperationalProcedureMockDataSource(
              delay: Duration.zero,
              scenario: OperationalProcedureMockScenario.success,
            ),
            runner: (_, __, ___) async {
              triggerCalls++;
              return const ProcedureFlowResult.cancelled();
            },
          );

      await _pumpAtendimentosTecnicosLista(
        tester,
        service: _FakeAtendimentoTecnicoService(
          const <AtendimentoTecnicoModel>[],
        ),
        colaboradorApiClient: const _FakeColaboradorUsuarioApiClient(
          <ColaboradorUsuarioResumo>[],
        ),
        procedureCoordinator: procedureCoordinator,
      );

      await tester.tap(find.byTooltip('Nova assistência técnica'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(triggerCalls, 1);
      expect(find.text('Assistências técnicas'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('falha nos contadores não bloqueia ações principais', (
    WidgetTester tester,
  ) async {
    final List<String> navigations = await _pumpAtendimento(tester);

    expect(find.text('Não foi possível atualizar agora'), findsNothing);

    await tester.tap(
      find.byKey(const ValueKey<String>('atendimento-action-purchases')),
    );
    await tester.pump();

    expect(navigations, isEmpty);
    expect(tester.takeException(), isNull);
  });

  testWidgets('pendentes de pagamento lista apenas financeiro aberto', (
    WidgetTester tester,
  ) async {
    await _pumpPendentesPagamento(
      tester,
      service: _FakeAtendimentoTecnicoService(<AtendimentoTecnicoModel>[
        _atendimento(
          numero: 'OS-001',
          cliente: 'Cliente aberto',
          valorAberto: 120,
          liquidada: false,
        ),
        _atendimento(
          numero: 'OS-002',
          cliente: 'Cliente liquidado',
          valorAberto: 0,
          liquidada: true,
        ),
        _atendimento(
          numero: 'OS-003',
          cliente: 'Cliente sem saldo',
          valorAberto: 0,
          liquidada: false,
        ),
      ]),
    );

    expect(find.text('Atendimento OS-001'), findsOneWidget);
    expect(find.text('Cliente aberto'), findsOneWidget);
    expect(find.text('Atendimento OS-002'), findsNothing);
    expect(find.text('Atendimento OS-003'), findsNothing);
    expect(find.text('R\$ 120,00'), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}

void _expectActionCardHierarchy(WidgetTester tester) {
  Size size(String id) => tester.getSize(
    find.byKey(ValueKey<String>('atendimento-action-$id'), skipOffstage: false),
  );
  final reference = size('new-sale');
  expect(reference.height, greaterThan(reference.width));
  for (final id in ['new-service', 'consult-sales', 'cash', 'return', 'purchases', 'approvals']) {
    expect(size(id), reference, reason: id);
  }
}

Future<List<String>> _pumpAtendimento(
  WidgetTester tester, {
  MobileNavigationController? tabs,
  bool consultar = true,
  bool consultarCompras = true,
  Size size = const Size(390, 900),
  double textScale = 1,
  Brightness brightness = Brightness.light,
}) async {
  final List<String> navigations = <String>[];

  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });

  final OperationalProcedureFlowCoordinator procedureCoordinator =
      OperationalProcedureFlowCoordinator(
        dataSource: const OperationalProcedureMockDataSource(
          delay: Duration.zero,
          runtimeScenario: OperationalProcedureRuntimeMockScenario.none,
        ),
      );

  await tester.pumpCompanyApp(
    MaterialApp(
      locale: const Locale('pt', 'BR'),
      supportedLocales: const [Locale('pt', 'BR')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: ThemeData.light(useMaterial3: true),
      darkTheme: ThemeData.dark(useMaterial3: true),
      themeMode:
          brightness == Brightness.dark ? ThemeMode.dark : ThemeMode.light,
      builder: (_, child) => tabs == null ? child! : MobileNavigationScope(controller: tabs, child: child!),
      home: MediaQuery(
        data: MediaQueryData(
          disableAnimations: true,
          accessibleNavigation: true,
          size: size,
          devicePixelRatio: 1,
          textScaler: TextScaler.linear(textScale),
        ),
        child: ChangeNotifierProvider<ColaboradorAutorizacoesProvider>(
          create: (_) => _PermissoesAtendimento(consultar: consultar, consultarCompras: consultarCompras),
          child: AtendimentoMobileScreen(
            procedureCoordinator: procedureCoordinator,
            showBottomNavigationBar: false,
            onNavigate:
                (_, Widget page) => navigations.add(page.runtimeType.toString()),
          ),
        ),
      ),
    ),
  );

  await tester.pump();
  await tester.pump(const Duration(milliseconds: 700));
  return navigations;
}

Future<List<Widget>> _pumpServicos(
  WidgetTester tester, {
  Size size = const Size(390, 900),
  OperationalProcedureFlowCoordinator? procedureCoordinator,
}) async {
  final List<Widget> navigations = <Widget>[];

  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });

  await tester.pumpCompanyApp(
    MaterialApp(
      locale: const Locale('pt', 'BR'),
      supportedLocales: const [Locale('pt', 'BR')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: MediaQuery(
        data: MediaQueryData(
          disableAnimations: true,
          accessibleNavigation: true,
          size: size,
          devicePixelRatio: 1,
        ),
        child: OpcoesServicosAtendimentoMobileScreen(
          procedureCoordinator: procedureCoordinator,
          onNavigate: (_, Widget page) => navigations.add(page),
        ),
      ),
    ),
  );

  await tester.pump();
  await tester.pump(const Duration(milliseconds: 700));
  return navigations;
}

Future<void> _pumpAtendimentosTecnicosLista(
  WidgetTester tester, {
  required AtendimentoTecnicoService service,
  required ColaboradorUsuarioApiClient colaboradorApiClient,
  required OperationalProcedureFlowCoordinator procedureCoordinator,
  Size size = const Size(390, 900),
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });

  await tester.pumpCompanyApp(
    ChangeNotifierProvider<LocaleSettingsProvider>(
      create:
          (_) => LocaleSettingsProvider(
            regionalizacaoService: RegionalizacaoService(
              apiClient: _FakeRegionalizacaoApiClient(),
            ),
          ),
      child: MaterialApp(
        locale: const Locale('pt', 'BR'),
        supportedLocales: const [Locale('pt', 'BR')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: MediaQuery(
          data: MediaQueryData(
            disableAnimations: true,
            accessibleNavigation: true,
            size: size,
            devicePixelRatio: 1,
          ),
          child: AtendimentosTecnicosMobileScreen(
            service: service,
            colaboradorApiClient: colaboradorApiClient,
            procedureCoordinator: procedureCoordinator,
          ),
        ),
      ),
    ),
  );

  await tester.pump();
  await tester.pump(const Duration(milliseconds: 700));
}

Future<List<String>> _pumpNovaVenda(
  WidgetTester tester, {
  bool consultar = true,
  bool consultarCompras = true,
  Size size = const Size(390, 900),
}) async {
  final List<String> navigations = <String>[];

  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });

  final OperationalProcedureFlowCoordinator procedureCoordinator =
      OperationalProcedureFlowCoordinator(
        dataSource: const OperationalProcedureMockDataSource(
          delay: Duration.zero,
          runtimeScenario: OperationalProcedureRuntimeMockScenario.none,
        ),
      );

  await tester.pumpCompanyApp(
    MaterialApp(
      locale: const Locale('pt', 'BR'),
      supportedLocales: const [Locale('pt', 'BR')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: MediaQuery(
        data: MediaQueryData(
          disableAnimations: true,
          accessibleNavigation: true,
          size: size,
          devicePixelRatio: 1,
        ),
        child: ChangeNotifierProvider<ColaboradorAutorizacoesProvider>(
          create: (_) => _PermissoesAtendimento(consultar: consultar, consultarCompras: consultarCompras),
          child: OpcoesVendaMobileScreen(
            procedureCoordinator: procedureCoordinator,
            onNavigate:
                (_, Widget page) => navigations.add(page.runtimeType.toString()),
          ),
        ),
      ),
    ),
  );

  await tester.pump();
  await tester.pump(const Duration(milliseconds: 700));
  return navigations;
}

Future<void> _pumpPendentesPagamento(
  WidgetTester tester, {
  required AtendimentoTecnicoService service,
  Size size = const Size(390, 900),
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });

  await tester.pumpCompanyApp(
    ChangeNotifierProvider<LocaleSettingsProvider>(
      create:
          (_) => LocaleSettingsProvider(
            regionalizacaoService: RegionalizacaoService(
              apiClient: _FakeRegionalizacaoApiClient(),
            ),
          ),
      child: MaterialApp(
        locale: const Locale('pt', 'BR'),
        supportedLocales: const [Locale('pt', 'BR')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: MediaQuery(
          data: MediaQueryData(
            disableAnimations: true,
            accessibleNavigation: true,
            size: size,
            devicePixelRatio: 1,
          ),
          child: AtendimentosTecnicosPendentesPagamentoMobileScreen(
            service: service,
          ),
        ),
      ),
    ),
  );

  await tester.pump();
  await tester.pump(const Duration(milliseconds: 700));
}

class _FakeAtendimentoTecnicoService extends AtendimentoTecnicoService {
  _FakeAtendimentoTecnicoService(this.atendimentos);

  final List<AtendimentoTecnicoModel> atendimentos;

  @override
  Future<AtendimentoTecnicoDominiosBaseModel> buscarDominiosBase() async {
    return _dominiosAtendimentoTecnico;
  }

  @override
  Future<List<AtendimentoTecnicoModel>> listar({String? status}) async {
    return atendimentos;
  }
}

class _FakeColaboradorUsuarioApiClient implements ColaboradorUsuarioApiClient {
  @override
  Future<void> excluirConvitePendente(String id) => throw UnimplementedError();

  @override
  Future<List<ConviteColaboradorPendente>> listarConvitesPendentes() async => [];

  @override
  Future<Map<String, dynamic>> buscarAutorizacoes(String id) async =>
      (await buscarColaborador(id)).toJson()['objAutorizacoes'] ?? {};

  const _FakeColaboradorUsuarioApiClient(this.colaboradores);

  final List<ColaboradorUsuarioResumo> colaboradores;

  @override
  Future<List<ColaboradorUsuarioResumo>> listarColaboradores() async {
    return colaboradores;
  }

  @override
  Future<List<ColaboradorUsuarioResumo>>
  listarTecnicosAssistenciaTecnica() async {
    return colaboradores
        .where(
          (ColaboradorUsuarioResumo item) =>
              item.ehTecnicoAssistenciaTecnica && item.ativo,
        )
        .toList(growable: false);
  }

  @override
  Future<ColaboradorUsuarioDetalhe> buscarColaborador(String idUnicoDoUsuario) {
    throw UnimplementedError();
  }

  @override
  Future<void> editarColaborador(Map<String, dynamic> payload) {
    throw UnimplementedError();
  }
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

final AtendimentoTecnicoDominiosBaseModel _dominiosAtendimentoTecnico =
    AtendimentoTecnicoDominiosBaseModel(
      tiposOperacao: const <DominioOpcaoModel>[],
      statusAtendimentoTecnico: const <DominioOpcaoModel>[],
      statusOrcamentoAtendimento: const <DominioOpcaoModel>[],
      tiposItem: const <DominioOpcaoModel>[],
      statusEstoqueAtendimento: const <DominioOpcaoModel>[],
    );

AtendimentoTecnicoModel _atendimento({
  required String numero,
  required String cliente,
  required double valorAberto,
  required bool liquidada,
}) {
  return AtendimentoTecnicoModel(
    id: numero,
    numero: numero,
    statusId: 1,
    statusCodigo: 'EM_ANDAMENTO',
    statusI18nKey: 'atendimento.status.emAndamento',
    valorTotalProdutos: 0,
    valorTotalServicos: 200,
    valorTotalAtendimento: 200,
    valorRecebido: 200 - valorAberto,
    valorEmAberto: valorAberto,
    operacaoLiquidada: liquidada,
    statusLiquidacaoCodigo: liquidada ? 'LIQUIDADA' : 'NAO_LIQUIDADA',
    itens: const <AtendimentoTecnicoItemModel>[],
    historicoStatus: const <AtendimentoTecnicoHistoricoStatusModel>[],
    historicoAuditoria: const <AtendimentoTecnicoAuditoriaModel>[],
    recebimentos: const <AtendimentoTecnicoRecebimentoModel>[],
    idOperacaoFinanceira: liquidada ? null : 'fin-$numero',
    nomeClienteSnapshot: cliente,
    statusNomePtBr: 'Em andamento',
    dataVencimentoEm: DateTime(2026, 8, 10),
    equipamento: const AtendimentoTecnicoEquipamentoModel(
      tipo: 'Celular',
      marca: 'Six',
      modelo: 'Pro',
    ),
  );
}

class _PermissoesAtendimento extends PermissoesPdvTeste {
  _PermissoesAtendimento({required super.consultar, required super.consultarCompras});

  @override
  bool get podeAcompanharAssistenciaTecnica => true;
}
