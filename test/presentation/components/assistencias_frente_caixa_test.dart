import 'dart:async';
import 'package:sixpos/presentation/components/receivable_count_badge.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sixpos/presentation/components/frente_caixa_cards.dart';
import 'package:sixpos/providers/colaborador_autorizacoes_provider.dart';
import 'package:sixpos/domain/services/atendimento_tecnico/atendimento_tecnico_service.dart';
import '../../support/pdv_permissoes_teste.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sixpos/data/models/atendimento_tecnico_models.dart';
import 'package:sixpos/domain/services/regionalizacao/regionalizacao_service.dart';
import 'package:sixpos/presentation/components/mobile/servicos_a_receber_mobile.dart';
import 'package:sixpos/presentation/components/web/servicos_a_receber_web.dart';
import 'package:sixpos/providers/locale_settings_provider.dart';

class _Regionalizacao extends Fake implements RegionalizacaoService {}

class _Servicos extends Fake implements AtendimentoTecnicoService {
  List<AtendimentoTecnicoModel> ordens = [];
  Completer<List<AtendimentoTecnicoModel>>? pending;
  @override
  Future<List<AtendimentoTecnicoModel>> listar({String? status}) async =>
      pending == null ? ordens : await pending!.future;
}

void main() {
  testWidgets('Consultas rápidas e movimento reduzido', (tester) async {
    final query = ReceivableQuery()..start();
    addTearDown(query.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: ReceivableCountBadge(
            query: query,
            count: null,
            accent: Colors.blue,
            onAccent: Colors.white,
            emptyBackground: Colors.grey,
            emptyForeground: Colors.black,
            border: Colors.white,
          ),
        ),
      ),
    );
    query.finish();
    await tester.pump(const Duration(seconds: 1));
    final dots = find.descendant(
      of: find.byType(ReceivableCountBadge),
      matching: find.byType(Opacity),
    );
    expect(dots, findsNothing);
    query.start();
    await tester.pump(const Duration(milliseconds: 300));
    final opacity = tester.widget<Opacity>(dots).opacity;
    await tester.pump(const Duration(milliseconds: 350));
    expect(tester.widget<Opacity>(dots).opacity, opacity);
    query.finish();
    await tester.pump();
    expect(dots, findsNothing);
  });

  for (final mobile in [false, true]) {
    for (final theme in Brightness.values) {
      testWidgets('Contadores independentes, mobile=$mobile, tema=$theme', (
        tester,
      ) async {
        SharedPreferences.setMockInitialValues({});
        await tester.binding.setSurfaceSize(Size(mobile ? 390 : 1200, 760));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final locale = LocaleSettingsProvider(
          regionalizacaoService: _Regionalizacao(),
        );
        final access = PermissoesPdvTeste(assistencia: true);
        final sales = ReceivableQuery()..start();
        final service = _Servicos()..pending = Completer();
        int taps = 0;
        addTearDown(locale.dispose);
        addTearDown(access.dispose);
        addTearDown(sales.dispose);
        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider<ColaboradorAutorizacoesProvider>.value(
                value: access,
              ),
              ChangeNotifierProvider.value(value: locale),
            ],
            child: MaterialApp(
              theme: ThemeData(brightness: theme),
              home: Scaffold(
                body: FrenteCaixaCards(
                  mobile: mobile,
                  servicoTecnico: service,
                  consultaVendas: sales,
                  receberVenda: () => taps++,
                  receberAssistencia: () async {},
                ),
              ),
            ),
          ),
        );
        final badges = find.byType(ReceivableCountBadge);
        final dots = find.descendant(
          of: badges,
          matching: find.byType(Opacity),
        );
        await tester.pump(const Duration(milliseconds: 299));
        expect(dots, findsNothing);
        await tester.pump(const Duration(milliseconds: 1));
        expect(dots, findsNWidgets(2));
        final opacity = tester.widget<Opacity>(dots.first).opacity;
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));
        expect(
          tester.widget<Opacity>(dots.first).opacity,
          greaterThan(opacity),
        );
        await tester.tap(find.widgetWithText(Card, 'Sales to receive'));
        expect(taps, 1);
        service.pending!.complete([
          AtendimentoTecnicoModel.fromJson({
            'statusCodigo': 'IN_PROGRESS',
            'valorEmAberto': 20,
          }),
        ]);
        await tester.pump();
        await tester.pump();
        expect(dots, findsOneWidget);
        expect(find.text('1'), findsOneWidget);
        sales.finish();
        await tester.pump();
        expect(dots, findsNothing);
        service.pending = Completer();
        await tester.tap(find.widgetWithText(Card, 'Services to receive'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.text('1'), findsOneWidget);
        final badge =
            find
                .ancestor(of: find.text('1'), matching: find.byType(Container))
                .first;
        final before = tester.widget<Container>(badge).decoration;
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));
        expect(tester.widget<Container>(badge).decoration, isNot(before));
        service.pending!.completeError(Exception('offline'));
        await tester.pump();
        await tester.pumpAndSettle();
        expect(find.text('1'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('Contador de serviços com saldo, mobile=$mobile', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      final locale = LocaleSettingsProvider(
        regionalizacaoService: _Regionalizacao(),
      );
      final acesso = PermissoesPdvTeste(assistencia: true);
      addTearDown(locale.dispose);
      addTearDown(acesso.dispose);
      AtendimentoTecnicoModel ordem(
        String status,
        double saldo, {
        bool quitada = false,
      }) => AtendimentoTecnicoModel.fromJson({
        'statusCodigo': status,
        'valorEmAberto': saldo,
        'operacaoLiquidada': quitada,
      });
      final servico =
          _Servicos()
            ..ordens = [
              ordem('IN_PROGRESS', 67),
              ordem('READY_FOR_PICKUP', 55),
              ordem('READY_FOR_PICKUP', 0, quitada: true),
              ordem('CANCELED', 34),
            ];
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<ColaboradorAutorizacoesProvider>.value(
              value: acesso,
            ),
            ChangeNotifierProvider.value(value: locale),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: FrenteCaixaCards(
                mobile: mobile,
                servicoTecnico: servico,
                receberAssistencia: () async {
                  servico.ordens = [];
                },
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final card = find.widgetWithText(Card, 'Services to receive');
      expect(
        find.descendant(of: card, matching: find.text('2')),
        findsOneWidget,
      );
      await tester.tap(card);
      await tester.pumpAndSettle();
      expect(
        find.descendant(of: card, matching: find.text('0')),
        findsOneWidget,
      );
    });
  }

  for (final largura in [390.0, 1280.0]) {
    for (final tema in Brightness.values) {
      testWidgets(
        'Saldo e retirada independentes em tela de largura $largura e tema $tema',
        (tester) async {
          await tester.binding.setSurfaceSize(Size(largura, 850));
          addTearDown(() => tester.binding.setSurfaceSize(null));
          final locale = LocaleSettingsProvider(
            regionalizacaoService: _Regionalizacao(),
          );
          addTearDown(locale.dispose);
          AtendimentoTecnicoModel ordem(
            String id,
            String status,
            double saldo,
          ) => AtendimentoTecnicoModel.fromJson({
            'numeroCurto': id,
            'statusCodigo': status,
            'valorEmAberto': saldo,
            'operacaoLiquidada': saldo == 0,
          });
          final parcial = ordem('1796742338546', 'IN_PROGRESS', 67);
          final pronta = ordem('1796338666116', 'READY_FOR_PICKUP', 0);
          final entregue = ordem('1796837523356', 'DELIVERED', 0);
          String? acionada;
          final tela =
              largura < 600
                  ? ServicosAReceberMobile.new
                  : ServicosAReceberWeb.new;
          await tester.pumpWidget(
            ChangeNotifierProvider.value(
              value: locale,
              child: MaterialApp(
                theme: ThemeData(brightness: tema),
                home: tela(
                  ordens: [parcial, pronta, entregue],
                  carregando: false,
                  erro: false,
                  atualizar: () {},
                  cliente: (_) => "Cliente",
                  equipamento: (_) => "Equipamento",
                  situacao: (o) => o.statusCodigo,
                  tecnico: (_) => "Técnico",
                  receber: (o) => acionada = o.numero,
                  entregar: (o) => acionada = o.numero,
                ),
              ),
            ),
          );
          expect(find.textContaining(parcial.numero), findsOneWidget);
          expect(find.textContaining(pronta.numero), findsNothing);
          await tester.tap(find.text('Receive payment'));
          expect(acionada, parcial.numero);
          await tester.tap(find.text('All dates'));
          await tester.pumpAndSettle();
          await tester.tap(find.text('Today'));
          await tester.pumpAndSettle();
          expect(find.textContaining(parcial.numero), findsNothing);
          await tester.tap(find.text('Awaiting pickup'));
          await tester.pumpAndSettle();
          expect(find.textContaining(pronta.numero), findsOneWidget);
          expect(find.textContaining(entregue.numero), findsNothing);
          expect(find.text('Receive payment'), findsNothing);
          await tester.tap(find.text('Record delivery'));
          expect(acionada, pronta.numero);
        },
      );
    }
  }
}
