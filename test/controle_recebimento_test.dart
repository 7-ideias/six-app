import 'package:provider/provider.dart';
import 'package:sixpos/providers/colaborador_autorizacoes_provider.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sixpos/core/services/controle_recebimento.dart';
import 'package:sixpos/presentation/components/mobile/recebimento_caixa_mobile.dart';
import 'package:sixpos/presentation/components/web/six_web_recebimento_caixa_dialog.dart';
import 'package:sixpos/presentation/coordinators/fluxo_recebimento.dart';

class _Acesso extends ColaboradorAutorizacoesProvider {
  _Acesso(this.permitido);
  final bool permitido;
  @override
  bool get podeReceberVendaPdv => permitido;
}

void main() {
  for (final escolha in ['open', 'cancel', 'check']) {
    testWidgets('valida abertura, permissão e sessão após $escolha', (
      tester,
    ) async {
      final acesso = _Acesso(escolha != 'check');
      addTearDown(acesso.dispose);
      await tester.pumpWidget(
        ChangeNotifierProvider<ColaboradorAutorizacoesProvider>.value(
          value: acesso,
          child: const MaterialApp(home: Scaffold(body: Text('Receber'))),
        ),
      );
      ControleRecebimento.sessoes.invalidar();
      String? sessao;
      var aberturas = 0;
      final avisos = <String>[];
      final fluxo = FluxoRecebimento(
        tester.element(find.text('Receber')),
        (_, tipo, titulo, texto, acoes) async {
          avisos.add(tipo);
          if (tipo == 'changed') return 'done';
          expect(acoes, ['cancel', acesso.permitido ? 'open' : 'check']);
          if (escolha == 'check') sessao = 'S1';
          return escolha;
        },
        (_) async {
          aberturas++;
          sessao = 'S1';
        },
        (_) async {},
        consultar: () async => sessao,
      );
      expect(await fluxo.preparar(), escolha != 'cancel');
      expect(aberturas, escolha == 'open' ? 1 : 0);
      expect(avisos, [acesso.permitido ? 'closed' : 'denied']);
      if (escolha != 'cancel') {
        sessao = 'S2';
        expect(await fluxo.preparar(confirmar: true), isFalse);
        expect(avisos.last, 'changed');
        expect(await fluxo.preparar(confirmar: true), isTrue);
      }
    });
  }
  test('oculta resposta interna e preserva protocolo', () {
    expect(
      ControleRecebimento.mensagemFalha(Exception('500 SQL'), (k) => k),
      'receiptFlow.error',
    );
    expect(
      ControleRecebimento.mensagemFalha(
        const FalhaFinanceira('VERIFICANDO', '123'),
        (k) => k,
      ),
      'receiptFlow.uncertain · SX-123',
    );
  });

  test(
    'deduplica consultas e não compartilha sessões entre operadores',
    () async {
      final cache = SessaoRecebimento();
      var chamadas = 0;
      Future<String?> carregar() async => 'S${++chamadas}';
      expect(
        await Future.wait([
          cache.buscar('A', carregar),
          cache.buscar('A', carregar),
        ]),
        ['S1', 'S1'],
      );
      expect(await cache.buscar('A', carregar), 'S1');
      expect(await cache.buscar('B', carregar), 'S2');
      expect(await cache.buscar('A', carregar, confirmar: true), 'S3');
      cache.invalidar();
      expect(await cache.buscar('A', carregar), 'S4');
    },
  );
  test(
    'não reutiliza caixa fechado nem resultado de sessão invalidada',
    () async {
      final cache = SessaoRecebimento();
      expect(await cache.buscar('A', () async => null), isNull);
      final resposta = Completer<String?>();
      final busca = cache.buscar('A', () => resposta.future);
      cache.invalidar();
      resposta.complete('antiga');
      await expectLater(busca, throwsA(isA<FalhaFinanceira>()));
      expect(await cache.buscar('A', () async => 'nova'), 'nova');
    },
  );
  test('separa protocolos por empresa, usuário e origem', () {
    expect({
      for (final e in ['1', '2'])
        for (final u in ['a', 'b'])
          for (final r in ['OS:1', 'VENDA:1'])
            ControleRecebimento.chave(e, u, r),
    }, hasLength(8));
  });
  for (final web in [true, false]) {
    for (final tema in Brightness.values) {
      testWidgets('Abertura assistida web=$web tema=$tema', (tester) async {
        tester.view.physicalSize = Size(web ? 1024 : 360, 700);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        String? acao;
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData(brightness: tema),
            home: Scaffold(
              body: Builder(
                builder:
                    (context) => TextButton(
                      onPressed: () async {
                        final MostrarAviso mostrar =
                            web ? avisoRecebimentoWeb : avisoRecebimentoMobile;
                        acao = await mostrar(
                          context,
                          'closed',
                          'Caixa fechado',
                          'Abra para continuar',
                          ['cancel', 'open'],
                        );
                      },
                      child: const Text('Receber'),
                    ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('Receber'));
        await tester.pumpAndSettle();
        expect(find.text('Caixa fechado'), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.tap(find.byType(FilledButton));
        await tester.pumpAndSettle();
        expect(acao, 'open');
      });
    }
  }
}
