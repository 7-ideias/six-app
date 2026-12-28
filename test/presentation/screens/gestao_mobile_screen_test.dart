import 'package:sixpos/presentation/components/mobile/six_mobile_action_card.dart';
import 'package:sixpos/presentation/screens/financeiro_resumo_mobile_screen.dart';
import 'package:sixpos/data/models/agenda_financeira_lancamento_model.dart';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sixpos/providers/colaborador_autorizacoes_provider.dart';
import 'package:sixpos/providers/empresa_provider.dart';
import 'package:sixpos/providers/management_overview_provider.dart';
import 'package:sixpos/providers/usuario_provider.dart';
import 'package:sixpos/providers/locale_settings_provider.dart';
import 'package:sixpos/data/services/regionalizacao/regionalizacao_api_client.dart';
import 'package:sixpos/domain/services/regionalizacao/regionalizacao_service.dart';
import 'package:sixpos/presentation/controllers/gestao_mobile_assets_context_controller.dart';
import 'package:sixpos/presentation/components/nav_bar_mobile.dart';
import 'package:sixpos/presentation/screens/gestao_mobile_screen.dart';

class _Overview extends ManagementOverviewProvider {
  _Overview(ManagementOverviewSnapshot state) : super(initialSnapshot: state);
  @override
  Future<ManagementSectionLoadState<ManagementFinanceOverview>>
  consultarFinanceiro({
    String espaco = 'EMPRESA',
    AgendaFinanceiraPeriodoRequest? periodo,
  }) async => snapshot.finance.hasError
      ? snapshot.finance
      : ManagementSectionLoadState.data(
          snapshot.finance.data ??
              const ManagementFinanceOverview(
                totalEvents: 0,
                receivableEvents: 0,
                payableEvents: 0,
                attentionEvents: 0,
              ),
        );
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    UsuarioProvider().clear();
  });

  for (final brightness in Brightness.values) {
    for (final area in [GestaoMobileArea.catalogo, GestaoMobileArea.financeiro]) {
      testWidgets('$area preenche a altura disponível em $brightness', (tester) async {
        await _pumpGestao(tester, area: area, brightness: brightness,
            colaboradorProvider: area == GestaoMobileArea.financeiro ? _FinanceAccessProvider() : null);
        final cards = find.byType(SixMobileActionCard);
        expect(cards, findsNWidgets(area == GestaoMobileArea.catalogo ? 4 : 2));
        final last = tester.getRect(cards.last);
        expect(last.bottom, closeTo(tester.getRect(find.byType(ListView)).bottom - 24, 1));
        expect(last.size, tester.getSize(cards.first));
        if (area == GestaoMobileArea.financeiro) {
          final company = tester.getRect(find.byKey(const ValueKey('EMPRESA')));
          expect(company.width, 358);
          expect(last.top - company.bottom, closeTo(12, 0.01));
          expect(last.left, company.left);
          expect(tester.widget<SixMobileActionCard>(cards.last).id, 'PESSOAL');
          expect(find.text('Gerencie as finanças do seu negócio.'), findsOneWidget);
          expect(find.text('Organize suas finanças pessoais.'), findsOneWidget);
        }
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('Somente Pessoal ocupa toda a altura e mantém o destino', (tester) async {
    final routes = <String>[];
    await _pumpGestao(tester, area: GestaoMobileArea.financeiro,
        colaboradorProvider: _FinanceAccessProvider(company: false), navigations: routes);
    expect(find.byKey(const ValueKey('EMPRESA')), findsNothing);
    expect(find.text('Gerencie as finanças do seu negócio.'), findsNothing);
    final card = find.byType(SixMobileActionCard);
    expect(tester.getSize(card).width, 358);
    expect(tester.getRect(card).bottom, closeTo(876, 1));
    await tester.tap(card);
    expect(routes, ['FinanceiroResumoMobileScreen:PESSOAL']);
  });

  testWidgets('Sem vínculos financeiros não apresenta atalhos', (tester) async {
    await _pumpGestao(tester, area: GestaoMobileArea.financeiro,
        colaboradorProvider: _FinanceAccessProvider(company: false, personal: false));
    expect(find.byType(SixMobileActionCard), findsNothing);
  });

  for (final language in ['en', 'es']) {
    testWidgets('Financeiro com texto ampliado e rolagem em $language', (tester) async {
      final routes = <String>[];
      await _pumpGestao(tester, area: GestaoMobileArea.financeiro,
          colaboradorProvider: _FinanceAccessProvider(), navigations: routes,
          size: const Size(320, 480), language: language,
          mediaQueryData: const MediaQueryData(textScaler: TextScaler.linear(2)));
      expect(find.text(language == 'en' ? 'Manage your business finances.' : 'Gestiona las finanzas de tu negocio.'), findsOneWidget);
      final personal = find.text(language == 'en' ? 'Organize your personal finances.' : 'Organiza tus finanzas personales.');
      expect(tester.getRect(personal).bottom, greaterThan(480));
      await tester.drag(find.byType(ListView), const Offset(0, -280));
      await tester.pump(const Duration(milliseconds: 600));
      expect(tester.getRect(personal).bottom, lessThanOrEqualTo(480));
      await tester.tap(find.byKey(const ValueKey('PESSOAL')));
      expect(routes, ['FinanceiroResumoMobileScreen:PESSOAL']);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('exibe hub com quatro áreas e direciona sem seletor ou loading', (
    WidgetTester tester,
  ) async {
    final List<String> navigations = <String>[];
    await _pumpGestao(tester, navigations: navigations, area: null);

    expect(
      find.byKey(const ValueKey<String>('gestao-hub-card-catalog')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('gestao-hub-card-people')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('gestao-hub-card-finance')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('gestao-hub-card-settings')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('management-section-selector-surface')),
      findsNothing,
    );
    expect(find.text('Visão geral'), findsNothing);

    for (final String title in <String>[
      'Catálogo',
      'Pessoas',
      'Financeiro',
      'Configurações',
    ]) {
      await tester.tap(find.descendant(of: find.byType(ListView), matching: find.text(title)));
      await tester.pump(const Duration(milliseconds: 80));
    }

    expect(navigations, <String>[
      'GestaoMobileScreen:catalogo',
      'GestaoMobileScreen:pessoas',
      'GestaoMobileScreen:financeiro',
      'GestaoMobileScreen:configuracoes',
    ]);
  });

  testWidgets('mantém os cards próximos ao resumo e acima da navegação', (
    WidgetTester tester,
  ) async {
    await _pumpGestao(tester, area: null);

    final Rect introRect = tester.getRect(
      find.byType(AppBar),
    );
    final Rect firstCardRect = tester.getRect(
      find.byKey(const ValueKey<String>('gestao-hub-card-catalog')),
    );
    final Rect lastCardRect = tester.getRect(
      find.byKey(const ValueKey<String>('gestao-hub-card-settings')),
    );
    expect(find.byType(NavBarMobile), findsNothing);

    expect(firstCardRect.top, greaterThanOrEqualTo(introRect.bottom));
    expect(find.text('O que você quer gerenciar?'), findsNothing);
    expect(lastCardRect.bottom, lessThanOrEqualTo(tester.view.physicalSize.height / tester.view.devicePixelRatio));
  });

  testWidgets('aciona catalogo e abre cadastro de fornecedores', (
    WidgetTester tester,
  ) async {
    final List<String> navigations = <String>[];
    await _pumpGestao(tester, navigations: navigations);

    await tester.tap(find.text('Produtos e Serviços'));
    await tester.pump(const Duration(milliseconds: 80));
    expect(navigations, contains('CatalogHealthMobileScreen'));

    await _pumpGestao(
      tester,
      navigations: navigations,
      area: GestaoMobileArea.pessoas,
      colaboradorProvider: _SupplierAccessProvider(),
    );
    await tester.tap(find.text('Fornecedores').last);
    await tester.pump(const Duration(milliseconds: 120));

    expect(navigations, contains('FornecedoresMobileScreen'));
    expect(navigations.length, 2);
  });

  testWidgets('abre o catálogo virtual na experiência mobile própria', (
    WidgetTester tester,
  ) async {
    final List<String> navigations = <String>[];
    await _pumpGestao(tester, navigations: navigations);

    final Finder virtualCatalog = find.text('Catálogo virtual');
    expect(virtualCatalog, findsOneWidget);
    await tester.ensureVisible(virtualCatalog);
    await tester.tap(virtualCatalog);
    await tester.pump(const Duration(milliseconds: 120));

    expect(navigations, contains('CatalogoVirtualMobileScreen'));
    expect(find.text('WEB'), findsNothing);
  });

  testWidgets('abre desempenho do colaborador na seção de pessoas', (
    WidgetTester tester,
  ) async {
    final List<String> navigations = <String>[];
    await _pumpGestao(
      tester,
      navigations: navigations,
      area: GestaoMobileArea.pessoas,
    );

    final visible = find.byType(SixMobileActionCard);
    expect(visible, findsNWidgets(3));
    expect(tester.getSize(visible.last).width, 358);
    final Finder performance = find.text('Desempenho do colaborador');
    expect(performance, findsOneWidget);
    await tester.ensureVisible(performance);
    await tester.tap(performance);
    await tester.pump(const Duration(milliseconds: 120));

    expect(navigations, contains('DesempenhoColaboradorMobileScreen'));
  });

  testWidgets('oculta desempenho da equipe para colaborador', (
    WidgetTester tester,
  ) async {
    await _pumpGestao(
      tester,
      area: GestaoMobileArea.pessoas,
      colaboradorProvider: _CollaboratorProvider(),
    );
    expect(find.text('Fornecedores'), findsNothing);
    expect(find.text('Desempenho do colaborador'), findsNothing);
  });

  testWidgets(
    'Painel SUPER fica no hub e abre tela propria somente para SUPER',
    (tester) async {
      final navigations = <String>[];
      await _pumpGestao(
        tester,
        area: null,
        navigations: navigations,
        colaboradorProvider: _SuperProvider(),
      );
      final access = find.byKey(const Key('gestao-super-panel'));
      expect(access, findsOneWidget);
      await tester.tap(access);
      await tester.pump(const Duration(milliseconds: 120));
      expect(navigations, contains('SuperPanelMobileScreen'));
      await _pumpGestao(tester, area: null);
      expect(access, findsNothing);
    },
  );

  for (final theme in Brightness.values) {
    for (final superUser in [false, true]) {
      testWidgets('Pessoas preenche a tela em $theme SUPER=$superUser', (tester) async {
        await _pumpGestao(tester, area: GestaoMobileArea.pessoas, brightness: theme,
            colaboradorProvider: superUser ? _SuperProvider() : _SupplierAccessProvider());
        final cards = find.byType(SixMobileActionCard);
        expect(cards, findsNWidgets(superUser ? 5 : 4));
        final last = tester.getRect(cards.last);
        expect(last.bottom, closeTo(tester.getRect(find.byType(ListView)).bottom - 24, 1));
        expect(tester.getSize(cards.first).height, greaterThan(200));
        if (superUser) {
          expect(last.width, 358);
          expect(tester.widget<SixMobileActionCard>(cards.last).horizontal, isTrue);
          expect(tester.widget<SixMobileActionCard>(cards.last).id, 'USUARIOS_SIXO');
        }
      });
    }
  }

  testWidgets('exibe Usuarios do Sixo apenas para SUPER', (
    WidgetTester tester,
  ) async {
    final List<String> navigations = <String>[];
    await _pumpGestao(
      tester,
      navigations: navigations,
      area: GestaoMobileArea.pessoas,
      colaboradorProvider: _SuperProvider(),
    );

    final Finder sixoUsers = find.text('Usuários do Sixo');
    expect(sixoUsers, findsOneWidget);
    await tester.ensureVisible(sixoUsers);
    await tester.tap(sixoUsers);
    await tester.pump(const Duration(milliseconds: 120));

    expect(navigations, contains('UsuariosSixoMobileScreen'));

    await _pumpGestao(tester, area: GestaoMobileArea.pessoas);
    expect(find.text('Usuários do Sixo'), findsNothing);
  });

  testWidgets('restaura a ordem dos cards salva no cache do usuário', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'sixapp.preferenciasIndividuaisDoUsuario': jsonEncode(<String, dynamic>{
        'ordemCardsGestaoMobile': <String>[
          'FINANCEIRO',
          'CATALOGO',
          'CONFIGURACOES',
          'PESSOAS',
        ],
      }),
    });

    await _pumpGestao(tester, area: null);

    final Offset finance = tester.getTopLeft(
      find.byKey(const ValueKey<String>('gestao-hub-card-finance')),
    );
    final Offset catalog = tester.getTopLeft(
      find.byKey(const ValueKey<String>('gestao-hub-card-catalog')),
    );
    final Offset settings = tester.getTopLeft(
      find.byKey(const ValueKey<String>('gestao-hub-card-settings')),
    );
    final Offset people = tester.getTopLeft(
      find.byKey(const ValueKey<String>('gestao-hub-card-people')),
    );

    expect(finance.dy, closeTo(catalog.dy, 0.1));
    expect(finance.dx, lessThan(catalog.dx));
    expect(settings.dy, closeTo(people.dy, 0.1));
    expect(settings.dx, lessThan(people.dx));
    expect(finance.dy, lessThan(settings.dy));
  });

  testWidgets('reordena por pressão longa e salva a preferência no cache', (
    WidgetTester tester,
  ) async {
    await _pumpGestao(tester, area: null);

    final Finder catalogFinder = find.byKey(
      const ValueKey<String>('gestao-hub-card-catalog'),
    );
    final Finder settingsFinder = find.byKey(
      const ValueKey<String>('gestao-hub-card-settings'),
    );
    final Offset destino = tester.getCenter(settingsFinder);
    final TestGesture gesture = await tester.startGesture(
      tester.getCenter(catalogFinder),
    );
    await tester.pump(const Duration(milliseconds: 600));
    await gesture.moveTo(destino);
    await tester.pump(const Duration(milliseconds: 160));
    await gesture.up();
    await tester.pump(const Duration(milliseconds: 240));

    final Offset people = tester.getTopLeft(
      find.byKey(const ValueKey<String>('gestao-hub-card-people')),
    );
    final Offset finance = tester.getTopLeft(
      find.byKey(const ValueKey<String>('gestao-hub-card-finance')),
    );
    final Offset settings = tester.getTopLeft(settingsFinder);
    final Offset catalog = tester.getTopLeft(catalogFinder);
    expect(people.dy, closeTo(finance.dy, 0.1));
    expect(people.dx, lessThan(finance.dx));
    expect(settings.dy, closeTo(catalog.dy, 2.5));
    expect(settings.dx, lessThan(catalog.dx));

    final SharedPreferences preferences = await SharedPreferences.getInstance();
    final String? raw = preferences.getString(
      'sixapp.preferenciasIndividuaisDoUsuario',
    );
    expect(raw, isNotNull);
    final Map<String, dynamic> json = jsonDecode(raw!) as Map<String, dynamic>;
    expect(json['ordemCardsGestaoMobile'], <String>[
      'PESSOAS',
      'FINANCEIRO',
      'CONFIGURACOES',
      'CATALOGO',
    ]);
  });

  testWidgets('preserva avisos em Configurações', (WidgetTester tester) async {
    await _pumpGestao(tester, area: GestaoMobileArea.configuracoes);

    expect(find.text('Usuários e permissões'), findsOneWidget);
    expect(find.text('Em breve'), findsAtLeastNWidgets(1));
    expect(find.text('Procedimentos'), findsOneWidget);
    // O selo Experimental foi removido do fluxo atual de configurações.
  });

  testWidgets('reordena Reservas e restaura o catálogo ao voltar de Pessoas', (tester) async {
    await _pumpGestao(tester);
    final reservas = find.byKey(const ValueKey<String>('RESERVAS'));
    final produtos = find.byKey(const ValueKey<String>('PRODUTOS_SERVICOS'));
    final destino = tester.getCenter(produtos);
    final gesto = await tester.startGesture(tester.getCenter(reservas));
    await tester.pump(const Duration(milliseconds: 600));
    await gesto.moveTo(destino);
    await tester.pump(const Duration(milliseconds: 160));
    await gesto.up();
    await tester.pump(const Duration(milliseconds: 240));
    expect(tester.getCenter(reservas), destino);
    await _pumpGestao(tester, area: GestaoMobileArea.pessoas);
    expect(find.text('Visão geral'), findsNothing);
    await _pumpGestao(tester);
    expect(tester.getCenter(reservas), destino);
  });

  for (final brightness in Brightness.values) {
    testWidgets('grade do catálogo em ${brightness.name} com Reservas inativo', (tester) async {
      final navigations = <String>[];
      await _pumpGestao(tester, brightness: brightness, navigations: navigations);
      final cards = ['PRODUTOS_SERVICOS', 'ESTOQUE', 'CATALOGO_VIRTUAL', 'RESERVAS']
          .map((id) => tester.getRect(find.byKey(ValueKey<String>(id)))).toList();
      expect(cards.map((rect) => rect.size).toSet(), hasLength(1));
      expect(cards[0].top, cards[1].top);
      expect(cards[0].left, cards[2].left);
      expect(find.text('Visão geral'), findsNothing);
      expect(find.text('AÇÕES PRINCIPAIS'), findsNothing);
      await tester.tap(find.text('Reservas'));
      expect(navigations, isEmpty);
    });
  }

  testWidgets(
    'exibe estado sem dados sem preencher indicadores com zero falso',
    (WidgetTester tester) async {
      final List<String> navigations = <String>[];
      await _pumpGestao(
        tester,
        snapshot: _emptySnapshot,
        navigations: navigations,
      );

      expect(find.text('Catálogo sem dados para exibir'), findsNothing);
      expect(find.text('Produtos e Serviços'), findsOneWidget);

      await _pumpGestao(
        tester,
        snapshot: _emptySnapshot,
        navigations: navigations,
        area: GestaoMobileArea.financeiro,
        colaboradorProvider: _FinanceAccessProvider(),
      );
      expect(find.text('Empresa'), findsOneWidget);
      expect(find.text('Pessoal'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey<String>('PESSOAL')));
      expect(navigations, contains('FinanceiroResumoMobileScreen:PESSOAL'));
    },
  );

  for (final theme in Brightness.values) {
    testWidgets('Financeiro respeita o vínculo no tema ${theme.name}', (tester) async {
      final navigations = <String>[];
      await _pumpGestao(tester, area: GestaoMobileArea.financeiro, brightness: theme,
          colaboradorProvider: _FinanceAccessProvider(personal: false), navigations: navigations);
      expect(find.text('Pessoal'), findsNothing);
      expect(tester.getSize(find.byType(SixMobileActionCard)).width, 358);
      await tester.tap(find.byKey(const ValueKey<String>('EMPRESA')));
      expect(navigations, contains('FinanceiroResumoMobileScreen:EMPRESA'));
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets(
    'nega ações do catálogo enquanto as permissões não foram validadas',
    (WidgetTester tester) async {
      await _pumpGestao(
        tester,
        colaboradorProvider: ColaboradorAutorizacoesProvider(),
      );

      expect(find.text('Produtos e Serviços'), findsNothing);
      expect(find.text('Estoque'), findsNothing);
      expect(find.text('Catálogo virtual'), findsNothing);
      expect(find.text('24'), findsNothing);
    },
  );

  testWidgets('respeita permissão real do catálogo ao ocultar ação restrita', (
    WidgetTester tester,
  ) async {
    await _pumpGestao(
      tester,
      colaboradorProvider: _NoCatalogPermissionProvider(),
    );

    expect(find.text('Produtos e Serviços'), findsNothing);
    expect(find.text('Estoque'), findsNothing);
    expect(find.text('Catálogo virtual'), findsNothing);
  });

  testWidgets('mantém leitura com escala de texto aumentada', (
    WidgetTester tester,
  ) async {
    await _pumpGestao(
      tester,
      mediaQueryData: const MediaQueryData(
        disableAnimations: true,
        accessibleNavigation: true,
        textScaler: TextScaler.linear(1.15),
      ),
      area: GestaoMobileArea.configuracoes,
      showBottomNavigationBar: false,
    );

    expect(find.text('Configurações da empresa'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

Future<void> _pumpGestao(
  WidgetTester tester, {
  Brightness brightness = Brightness.light,
  Size size = const Size(390, 900),
  String language = 'pt',
  ManagementOverviewSnapshot snapshot = _loadedSnapshot,
  List<String>? navigations,
  MediaQueryData? mediaQueryData,
  ColaboradorAutorizacoesProvider? colaboradorProvider,
  GestaoMobileArea? area = GestaoMobileArea.catalogo,
  bool showBottomNavigationBar = true,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });

  final ManagementOverviewProvider overviewProvider = _Overview(snapshot);

  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<ColaboradorAutorizacoesProvider>.value(
          value: colaboradorProvider ?? _AuthenticatedCatalogProvider(),
        ),
        ChangeNotifierProvider<EmpresaProvider>.value(value: EmpresaProvider()),
        ChangeNotifierProvider<LocaleSettingsProvider>(
          create: (_) => LocaleSettingsProvider(
            regionalizacaoService: RegionalizacaoService(
              apiClient: HttpRegionalizacaoApiClient(),
            ),
          ),
        ),
      ],
      child: MaterialApp(
        theme: ThemeData(brightness: brightness),
        locale: Locale(language),
        supportedLocales: const [Locale('pt'), Locale('en'), Locale('es')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: MediaQuery(
          data:
              (mediaQueryData ??
                      const MediaQueryData(
                        disableAnimations: true,
                        accessibleNavigation: true,
                      ))
                  .copyWith(size: size, devicePixelRatio: 1),
          child: GestaoMobileScreen(
            overviewProvider: overviewProvider,
            assetsContextController: _NoopGestaoAssetsController(),
            area: area,
            showBottomNavigationBar: showBottomNavigationBar,
            onNavigate: navigations == null
                ? null
                : (_, Widget page) {
                    if (page case GestaoMobileScreen(:final area)) {
                      navigations.add(
                        'GestaoMobileScreen:${area?.name ?? 'hub'}',
                      );
                      return;
                    }
                    if (page is FinanceiroResumoMobileScreen) {
                      navigations.add('FinanceiroResumoMobileScreen:${page.espacoInicial}');
                      return;
                    }
                    navigations.add(page.runtimeType.toString());
                  },
          ),
        ),
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 700));
}

class _NoopGestaoAssetsController extends GestaoMobileAssetsContextController {
  @override
  void initialize() {
    // Testes de widgets nao acessam servicos de assets autenticados.
  }
}

// Cenários de catálogo assumem um usuário autenticado com permissões
// explicitamente concedidas. O provider real agora nega acesso antes
// da validação, por segurança, e não pode ser usado como fixture permissiva.
class _AuthenticatedCatalogProvider extends ColaboradorAutorizacoesProvider {
  @override
  bool get podeAcessarCatalogo => true;

  @override
  bool get podeVerEstoqueDeProduto => true;
}

class _FinanceAccessProvider extends ColaboradorAutorizacoesProvider {
  _FinanceAccessProvider({this.personal = true, this.company = true});
  final bool company;
  final bool personal;
  @override
  bool get podeAcessarAgendaPessoal => personal;
  @override
  bool get podeAcessarFinanceiro => company;
}

class _SupplierAccessProvider extends ColaboradorAutorizacoesProvider {
  @override
  bool get podeConsultarFornecedores => true;
}

class _NoCatalogPermissionProvider extends ColaboradorAutorizacoesProvider {
  @override
  bool get podeAcessarCatalogo => false;

  @override
  bool get podeVerEstoqueDeProduto => false;
}

class _CollaboratorProvider extends ColaboradorAutorizacoesProvider {
  @override
  bool get ehColaborador => true;
}

class _SuperProvider extends _SupplierAccessProvider {
  @override
  bool get ehSuperUsuario => true;
}

const ManagementOverviewSnapshot _loadedSnapshot = ManagementOverviewSnapshot(
  catalog: ManagementSectionLoadState<ManagementCatalogOverview>.data(
    ManagementCatalogOverview(
      productCount: 18,
      serviceCount: 6,
      categoryCount: 5,
      lowStockItems: 3,
      attentionItems: 4,
      isDemonstrationData: false,
    ),
  ),
  people: ManagementSectionLoadState<ManagementPeopleOverview>.data(
    ManagementPeopleOverview(
      clientCount: 42,
      collaboratorCount: 7,
      activeCollaboratorCount: 6,
      supplierCount: null,
    ),
  ),
  finance: ManagementSectionLoadState<ManagementFinanceOverview>.data(
    ManagementFinanceOverview(
      totalEvents: 9,
      receivableEvents: 6,
      payableEvents: 3,
      attentionEvents: 2,
    ),
  ),
);

const ManagementOverviewSnapshot _emptySnapshot = ManagementOverviewSnapshot(
  catalog: ManagementSectionLoadState<ManagementCatalogOverview>.empty(),
  people: ManagementSectionLoadState<ManagementPeopleOverview>.empty(),
  finance: ManagementSectionLoadState<ManagementFinanceOverview>.empty(),
);
