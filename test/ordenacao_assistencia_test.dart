import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sixpos/data/models/atendimento_tecnico_models.dart';
import 'package:sixpos/domain/services/atendimento_tecnico/ordenacao_assistencia.dart';
import 'package:sixpos/presentation/components/assistencia_lista_item.dart';

void main() {
  final a = AtendimentoTecnicoModel.fromJson({
    'id': 'a',
    'numeroCurto': 1797000000009,
    'dataCadastro': '2026-12-10T15:03:00',
    'dataAtualizacao': '2026-12-12T11:00:00',
    'nomeClienteSnapshot': 'Ana',
    'statusCodigo': 'Aberto',
    'nomeTecnicoResponsavelSnapshot': 'Bia',
    'dataEntregaPrevista': '2026-12-19',
    'valorEmAberto': 120,
  });
  final b = AtendimentoTecnicoModel.fromJson({
    'id': 'b',
    'numeroCurto': 1797000000010,
    'dataCadastro': '2026-12-10T16:03:00',
    'dataAtualizacao': '2026-12-11T11:00:00',
    'nomeClienteSnapshot': 'Beatriz',
    'statusCodigo': 'Entregue',
    'nomeTecnicoResponsavelSnapshot': 'Ana',
    'dataEntregaPrevista': '2026-12-15',
    'valorEmAberto': 0,
  });
  void ordenar(
    OrdenacaoAssistencia ordem,
    List<AtendimentoTecnicoModel> itens,
  ) {
    ordem.ordenar(
      itens,
      status: (o) => o.statusCodigo,
      data: (o) => o.dataEntregaPrevista,
    );
  }

  test('criação usa o horário original e mantém ausentes no fim', () {
    final ordem = OrdenacaoAssistencia();
    final sem = AtendimentoTecnicoModel.fromJson({
      'id': 'c',
      'dataAtualizacao': '2027-01-01',
    });
    final itens = [sem, a, b];
    ordenar(ordem, itens);
    expect(itens, [b, a, sem]);
    ordem.alternar(CampoAssistencia.criacao);
    ordenar(ordem, itens);
    expect(itens, [a, b, sem]);
  });
  for (final campo in CampoAssistencia.values) {
    test('alterna ${campo.name} sem alterar o conjunto filtrado', () {
      final ordem = OrdenacaoAssistencia()..alternar(campo);
      final itens = [b, a];
      final primeiro =
          [
                CampoAssistencia.tecnico,
                CampoAssistencia.entrega,
                CampoAssistencia.data,
                CampoAssistencia.financeiro,
              ].contains(campo)
              ? b
              : a;
      ordenar(ordem, itens);
      expect(itens.first, primeiro);
      ordem.alternar(campo);
      ordenar(ordem, itens);
      expect(itens.last, primeiro);
      expect(itens, unorderedEquals([a, b]));
    });
  }
  for (final escuro in [true, false]) {
    for (final compacto in [true, false]) {
      testWidgets(
        'setas e criação em modo compacto $compacto, escuro $escuro',
        (tester) async {
          tester.view.devicePixelRatio = 1;
          tester.view.physicalSize = Size(compacto ? 360 : 1240, 700);
          addTearDown(tester.view.reset);
          final ordem = OrdenacaoAssistencia();
          await tester.pumpWidget(
            MaterialApp(
              theme: escuro ? ThemeData.dark() : ThemeData.light(),
              home: Scaffold(
                body: StatefulBuilder(
                  builder:
                      (context, atualizar) => Column(
                        children: [
                          AssistenciasCabecalhoTabela(
                            compacto: compacto,
                            ordem: ordem,
                            alterar: (c) => atualizar(() => ordem.alternar(c)),
                          ),
                          AssistenciaListaItem(
                            ordem: a,
                            cliente: 'Ana',
                            tecnico: 'Bia',
                            status: 'Aberto',
                            criacao: '10/12/2026',
                            entrega: '19/12/2026',
                            total: '120',
                            saldo: '120',
                            compacto: compacto,
                            abrir: () {},
                          ),
                        ],
                      ),
                ),
              ),
            ),
          );
          expect(
            find.byType(OrdemAssistenciaBotao),
            findsNWidgets(compacto ? 9 : 7),
          );
          expect(find.textContaining('10/12/2026'), findsOneWidget);
          final seta = find.byIcon(Icons.arrow_downward_rounded);
          await tester.ensureVisible(seta);
          await tester.pumpAndSettle();
          await tester.tap(seta);
          await tester.pumpAndSettle();
          expect(find.byIcon(Icons.arrow_upward_rounded), findsOneWidget);
          expect(tester.takeException(), isNull);
        },
      );
    }
  }
}
