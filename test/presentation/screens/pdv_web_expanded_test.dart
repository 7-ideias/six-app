import 'package:shared_preferences/shared_preferences.dart';
import 'package:sixpos/presentation/coordinators/operational_procedure_flow_coordinator.dart';
import 'package:sixpos/data/models/operational_procedure_flow_models.dart';
import 'package:sixpos/data/models/operational_procedure_models.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:sixpos/data/models/caixa_models.dart';
import 'package:sixpos/domain/services/caixa/caixa_service.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';
import 'package:sixpos/data/models/regionalizacao_models.dart';
import 'package:sixpos/data/models/streak_models.dart';
import 'package:sixpos/data/services/regionalizacao/regionalizacao_api_client.dart';
import 'package:sixpos/data/services/streak/streak_api_client.dart';
import 'package:sixpos/domain/services/regionalizacao/regionalizacao_service.dart';
import 'package:sixpos/domain/services/streak/streak_service.dart';
import 'package:sixpos/l10n/app_localizations.dart';
import 'package:sixpos/pagina_principal_web.dart';
import '../../support/pdv_permissoes_teste.dart';
import 'package:sixpos/providers/colaborador_autorizacoes_provider.dart';
import 'package:sixpos/providers/empresa_provider.dart';
import 'package:sixpos/providers/locale_settings_provider.dart';
import 'package:sixpos/providers/streak_provider.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({'accessToken': 'teste'}));
  testWidgets('mantem conteudo da frente de caixa ao expandir', (
    WidgetTester tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1366, 768));
    addTearDown(() async {
      await tester.binding.setSurfaceSize(null);
    });

    await tester.pumpWidget(_PdvExpandedTestApp());
    await tester.pump();

    final Element pageElement = tester.element(find.byType(PaginaPrincipalWeb));
    expect(acionarPdvFrenteCaixaPeloElemento(pageElement), isTrue);
    await tester.pump();

    expect(find.text('Frente de caixa'), findsOneWidget);

    await tester.tap(find.text('Nova venda'));
    await tester.pump();
    await tester.tap(find.byTooltip('Expandir frente de caixa'));
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(
      find.byKey(const Key('pdv-expanded-front-desk-overlay')),
      findsOneWidget,
    );
    expect(find.text('Frente de caixa'), findsOneWidget);
    expect(find.text('Itens da venda'), findsOneWidget);
  });
  testWidgets(
    'F4 na frente de caixa abre o painel centralizado e Escape retorna à venda',
    (tester) async {
      const viewport = Size(1920, 1000);
      await tester.binding.setSurfaceSize(viewport);
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(const _PdvExpandedTestApp(open: false));
      await tester.pump();
      final page = tester.element(find.byType(PaginaPrincipalWeb));
      expect(acionarPdvFrenteCaixaPeloElemento(page), isTrue);
      await tester.pump();
      await tester.pump();
      await tester.tap(find.text('Nova venda'));
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.f4);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      final panel = find.byKey(
        const ValueKey('pdv-identificar-cliente-painel'),
      );
      expect(tester.getRect(panel).center, viewport.center(Offset.zero));
      expect(tester.getSize(panel).width, lessThanOrEqualTo(680));
      expect(find.text('Cadastrar cliente'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(panel, findsNothing);
      expect(find.text('Continuar depois'), findsOneWidget);
    },
  );

  testWidgets(
    'operador com recebimento precisa abrir o caixa antes de buscar itens',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(1366, 768));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        const _PdvExpandedTestApp(open: false, receber: true),
      );
      await tester.pump();
      final page = tester.element(find.byType(PaginaPrincipalWeb));
      acionarPdvFrenteCaixaPeloElemento(page);
      await tester.pump();
      await tester.pump();
      await tester.tap(find.text('Nova venda'));
      await tester.pump();
      expect(find.text('Abrir caixa'), findsOneWidget);
      expect(find.text('Buscar item'), findsNothing);
      expect(find.text('Continuar depois'), findsNothing);
      await tester.sendKeyEvent(LogicalKeyboardKey.f4);
      await tester.pump();
      expect(
        find.byKey(const ValueKey('pdv-identificar-cliente-painel')),
        findsNothing,
      );
      await tester.tap(find.text('Abrir caixa'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('Abertura de caixa'), findsOneWidget);
      await tester.tap(find.text('Selecione'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Caixa 3 · Ocupado'), findsOneWidget);
      await tester.tap(find.text('Caixa 1 · Caixa livre'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('Caixa 1'), findsOneWidget);
      expect(find.text('Preparar fechamento'), findsNothing);
      await tester.tap(find.text('Abrir caixa'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(find.text('Abrir caixa').last);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump();
      expect(find.text('Itens da venda'), findsOneWidget);
    },
  );

  for (final brightness in Brightness.values) {
    testWidgets('Escolha de atendimento com caixa fechado ($brightness)', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(1366, 768));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        _PdvExpandedTestApp(
          open: false,
          receber: true,
          assistencia: true,
          brightness: brightness,
        ),
      );
      await tester.pump();
      acionarPdvFrenteCaixaPeloElemento(
        tester.element(find.byType(PaginaPrincipalWeb)),
      );
      await tester.pump();
      await tester.pump();
      expect(find.text('Como deseja atender?'), findsOneWidget);
      expect(find.text('Nova assistência técnica'), findsOneWidget);
      final sale = find.widgetWithText(Card, 'Nova venda');
      expect(find.text('Operações de caixa'), findsOneWidget);
      final close = find.byTooltip('Fechar frente de caixa');
      final header = find.ancestor(of: close, matching: find.byType(Row)).first;
      final headerRight = tester.getRect(header).right;
      expect(tester.getRect(close).right, closeTo(headerRight, 1));
      expect(tester.getRect(find.text('Operações de caixa')).right,
          lessThan(tester.getRect(close).left));
      final service = find.widgetWithText(Card, 'Serviços a receber');
      expect(tester.getSize(sale).width, greaterThan(364));
      expect(tester.getSize(sale), tester.getSize(service));
      expect(
        tester.getRect(sale).right,
        lessThan(tester.getRect(service).left),
      );
      expect(
        tester.getRect(sale).bottom,
        lessThan(tester.getRect(service).top),
      );
      expect(service.hitTestable(), findsOneWidget);
      expect(
        find.descendant(of: sale, matching: find.byIcon(Icons.arrow_forward)),
        findsOneWidget,
      );
      expect(find.text('Serviços a receber'), findsOneWidget);
      expect(find.text('Vendas a receber'), findsOneWidget);
      expect(find.text('Continuar depois'), findsNothing);
      await tester.tap(find.text('Nova venda'));
      await tester.pump();
      expect(find.text('Abrir caixa'), findsOneWidget);
      await tester.tap(find.text('Voltar ao início do caixa'));
      await tester.pump();
      expect(find.text('Como deseja atender?'), findsOneWidget);
    });

    testWidgets(
      'vendedor pode lançar com caixa fechado e sem ações de recebimento ($brightness)',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(1366, 768));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        await tester.pumpWidget(
          _PdvExpandedTestApp(open: false, brightness: brightness),
        );
        await tester.pump();
        final page = tester.element(find.byType(PaginaPrincipalWeb));
        expect(acionarPdvFrenteCaixaPeloElemento(page), isTrue);
        await tester.pump();
        await tester.pump();
        await tester.tap(find.text('Nova venda'));
        await tester.pump();
        expect(find.text('Continuar depois'), findsOneWidget);
        expect(find.text('Operações de caixa'), findsNothing);
        expect(find.text('Vendas a receber'), findsNothing);
        expect(find.widgetWithText(FilledButton, 'Receber'), findsNothing);
        final voltar = find.text('Voltar ao início do caixa');
        expect(
          tester.getCenter(voltar).dx,
          lessThan(tester.getCenter(find.text('Continuar depois')).dx),
        );
        await tester.tap(voltar);
        await tester.pump();
        expect(find.text('Como deseja atender?'), findsOneWidget);
      },
    );
  }
}

class _Procedimentos extends Fake
    implements OperationalProcedureFlowCoordinator {
  @override
  Future<ProcedureFlowResult> execute({
    required BuildContext context,
    required ProcedureOperationPoint operationPoint,
  }) async => const ProcedureFlowResult.continueOperation();
}

class _FakeCaixaService extends Fake implements CaixaService {
  _FakeCaixaService(this.open);
  bool open;

  @override
  Future<void> abrirCaixa(AbrirCaixaRequest request) async {
    expect(request.idCaixaOuGuiche, 'Caixa 1');
    open = true;
  }

  @override
  Future<InformacoesBasicasCaixaResponse>
  buscarInformacoesBasicasDoCaixa() async =>
      InformacoesBasicasCaixaResponse.fromJson({
        'caixas': ['Caixa 3', 'Caixa 1'],
        'idsGuichesOcupados': ['Caixa 3'],
      });

  @override
  Future<List<CaixaSessao>> listarSessoesAbertas() async => [
    CaixaSessao.fromJson({'status': 'aberta', 'idCaixaOuGuiche': 'Caixa 3'}),
  ];

  @override
  Future<CaixaSessao?> buscarSessaoAtual() async =>
      open ? CaixaSessao.fromJson({'status': 'aberta'}) : null;
}

class _PdvExpandedTestApp extends StatelessWidget {
  const _PdvExpandedTestApp({
    this.open = true,
    this.assistencia = false,
    this.receber,
    this.brightness = Brightness.light,
  });
  final bool open;
  final bool assistencia;
  final Brightness brightness;
  final bool? receber;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: <SingleChildWidget>[
        ChangeNotifierProvider<EmpresaProvider>.value(value: EmpresaProvider()),
        ChangeNotifierProvider<ColaboradorAutorizacoesProvider>(
          create:
              (_) => PermissoesPdvTeste(
                receber: receber ?? open,
                assistencia: assistencia,
              ),
        ),
        ChangeNotifierProvider<StreakProvider>(
          create:
              (_) => StreakProvider(
                service: StreakService(apiClient: _FakeStreakApiClient()),
              ),
        ),
        ChangeNotifierProvider<LocaleSettingsProvider>(
          create:
              (_) => LocaleSettingsProvider(
                regionalizacaoService: RegionalizacaoService(
                  apiClient: _FakeRegionalizacaoApiClient(),
                ),
              ),
        ),
      ],
      child: MaterialApp(
        theme: ThemeData(brightness: brightness, useMaterial3: true),
        locale: const Locale('pt'),
        localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: PaginaPrincipalWeb(
          caixaService: _FakeCaixaService(open),
          procedureCoordinator: _Procedimentos(),
        ),
      ),
    );
  }
}

class _FakeRegionalizacaoApiClient implements RegionalizacaoApiClient {
  @override
  Future<ConfiguracaoRegionalizacaoResponse> buscarRegionalizacao() {
    throw UnimplementedError();
  }

  @override
  Future<ConfiguracaoRegionalizacaoResponse> salvarRegionalizacao(
    SalvarConfiguracaoRegionalizacaoRequest request,
  ) {
    throw UnimplementedError();
  }
}

class _FakeStreakApiClient implements StreakApiClient {
  @override
  Future<UserStreaksModel> getStreaks({String? timezone}) {
    return Future<UserStreaksModel>.value(_loadedStreaks);
  }

  @override
  Future<UserStreaksModel> registerActivity(StreakActivityRequest request) {
    return Future<UserStreaksModel>.value(_loadedStreaks);
  }
}

const UserStreaksModel _loadedStreaks = UserStreaksModel(
  mobile: UserStreakScopeModel(
    currentDays: 0,
    longestDays: 0,
    activeToday: false,
  ),
  web: UserStreakScopeModel(currentDays: 0, longestDays: 0, activeToday: true),
  shared: UserStreakScopeModel(
    currentDays: 0,
    longestDays: 0,
    activeToday: false,
  ),
);
