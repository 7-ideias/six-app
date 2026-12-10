import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sixpos/data/models/atendimento_tecnico_models.dart';
import 'package:sixpos/domain/services/atendimento_tecnico/atendimento_tecnico_service.dart';
import 'package:sixpos/presentation/components/web/assistencias_canceladas_web.dart';
import 'package:sixpos/providers/colaborador_autorizacoes_provider.dart';

class _Acesso extends ColaboradorAutorizacoesProvider {
  @override
  bool temAcaoOs(String acao) => acao == 'RESTAURAR';
}

class _Servicos extends Fake implements AtendimentoTecnicoService {
  final ordens = <AtendimentoTecnicoModel>[];
  @override
  Future<List<AtendimentoTecnicoModel>> listar({String? status}) async {
    expect(status, 'CANCELED');
    return List.of(ordens);
  }
}

void main() {
  for (final tema in Brightness.values) {
    testWidgets('Canceladas mostra estado vazio, recarrega e fecha ($tema)', (
      tester,
    ) async {
      final acesso = _Acesso();
      addTearDown(acesso.dispose);
      final service = _Servicos();
      await tester.pumpWidget(
        ChangeNotifierProvider<ColaboradorAutorizacoesProvider>.value(
          value: acesso,
          child: MaterialApp(
            theme: ThemeData(brightness: tema),
            home: Builder(
              builder:
                  (context) => Scaffold(
                    body: TextButton(
                      onPressed:
                          () =>
                              abrirAssistenciasCanceladasWeb(context, service),
                      child: const Text('Abrir'),
                    ),
                  ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Abrir'));
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.history), findsNWidgets(2));
      service.ordens.add(
        AtendimentoTecnicoModel.fromJson({
          'numeroCurto': '1796742338546',
          'nomeClienteSnapshot': 'Chapolin',
        }),
      );
      await tester.tap(find.byIcon(Icons.refresh));
      await tester.pumpAndSettle();
      expect(find.text('#1796742338546'), findsOneWidget);
      expect(find.byIcon(Icons.restore), findsOneWidget);
      await tester.tap(find.byIcon(Icons.close_rounded));
      await tester.pumpAndSettle();
      expect(find.text('Abrir'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
