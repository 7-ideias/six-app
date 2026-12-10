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
  @override
  Future<List<AtendimentoTecnicoModel>> listar({String? status}) async =>
      ordens;
}

void main() {
  for (final mobile in [false, true]) {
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
