import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sixpos/data/models/atendimento_tecnico_models.dart';
import 'package:sixpos/domain/services/regionalizacao/regionalizacao_service.dart';
import 'package:sixpos/presentation/components/assistencias_frente_caixa.dart';
import 'package:sixpos/providers/locale_settings_provider.dart';

class _Regionalizacao extends Fake implements RegionalizacaoService {}

void main() {
  for (final largura in [390.0, 1280.0]) {
    testWidgets('Saldo e retirada independentes em tela de largura $largura', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(Size(largura, 850));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final locale = LocaleSettingsProvider(
        regionalizacaoService: _Regionalizacao(),
      );
      addTearDown(locale.dispose);
      AtendimentoTecnicoModel ordem(String id, String status, double saldo) =>
          AtendimentoTecnicoModel.fromJson({
            'numeroCurto': id,
            'statusCodigo': status,
            'valorEmAberto': saldo,
            'operacaoLiquidada': saldo == 0,
          });
      final parcial = ordem('1796742338546', 'IN_PROGRESS', 67);
      final pronta = ordem('1796338666116', 'READY_FOR_PICKUP', 0);
      final entregue = ordem('1796837523356', 'DELIVERED', 0);
      String? acionada;
      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: locale,
          child: MaterialApp(
            home: AssistenciasFrenteCaixa(
              ordens: [parcial, pronta, entregue],
              carregando: false,
              erro: false,
              atualizar: () {},
              descricao: (o) => o.statusCodigo,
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
    });
  }
}
