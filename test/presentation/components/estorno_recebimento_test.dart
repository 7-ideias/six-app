import 'package:sixpos/presentation/components/estorno_recebimento.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sixpos/core/services/agenda_financeira_acoes_financeiras.dart';
import 'package:sixpos/domain/services/regionalizacao/regionalizacao_service.dart';
import 'package:sixpos/l10n/six_i18n.dart';
import 'package:sixpos/presentation/components/estorno_recebimento_mobile.dart';
import 'package:sixpos/presentation/components/estorno_recebimento_web.dart';
import 'package:sixpos/providers/locale_settings_provider.dart';

class _Regionalizacao implements RegionalizacaoService {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Api implements AgendaFinanceiraAcoesFinanceiras {
  final confirmacao = Completer<void>();
  int chamadas = 0;
  @override
  Future<RevisaoEstorno> revisarEstorno(String movimento) async {
    return RevisaoEstorno.fromJson({
      'caixa': 'Caixa 1',
      'formas': ['Dinheiro'],
      'valor': 33,
      'recebidoAntes': 33,
      'recebidoDepois': 0,
      'saldoAntes': 67,
      'saldoDepois': 100,
      'versao': '1',
    });
  }

  @override
  Future<void> estornarRecebimento(String movimento, RevisaoEstorno revisao) {
    chamadas++;
    return confirmacao.future;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test('bloqueio usa a sessão original da baixa e aceita respostas antigas', () {
    expect(sessaoDaBaixaFechada({'statusSessaoCaixa': 'FECHADA'}), isTrue);
    expect(sessaoDaBaixaFechada({'statusSessaoCaixa': 'ABERTA'}), isFalse);
    expect(sessaoDaBaixaFechada({}), isFalse);
  });
  for (final mobile in [false, true]) {
    testWidgets(
      'seletor compacto permite escolher o último de 30: mobile=$mobile',
      (tester) async {
        await tester.binding.setSurfaceSize(Size(mobile ? 390 : 960, 700));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final opcoes = {for (int i = 1; i <= 30; i++) 'id-$i': 'Pagamento $i'};
        String? escolhido;
        await tester.pumpWidget(
          MaterialApp(
            home: AlertDialog(
              actions: [
                if (mobile)
                  SeletorEstornoMobile(
                    opcoes: opcoes,
                    escolher: 'Revisar (30)',
                    onSelected: (id) => escolhido = id,
                  )
                else
                  SeletorEstornoWeb(
                    opcoes: opcoes,
                    escolher: 'Revisar (30)',
                    onSelected: (id) => escolhido = id,
                  ),
              ],
            ),
          ),
        );
        expect(find.text('Pagamento 1'), findsNothing);
        await tester.tap(find.text('Revisar (30)'));
        await tester.pumpAndSettle();
        final scroll = find.byType(Scrollable).last;
        await tester.scrollUntilVisible(
          find.text('Pagamento 30'),
          350,
          scrollable: scroll,
        );
        await tester.tap(find.text('Pagamento 30'));
        await tester.pumpAndSettle();
        expect(escolhido, 'id-30');
        expect(tester.takeException(), isNull);
      },
    );
    for (final brilho in Brightness.values) {
      testWidgets(
        'revisa o saldo e confirma uma vez: mobile=$mobile, $brilho',
        (tester) async {
          await tester.binding.setSurfaceSize(Size(mobile ? 390 : 1100, 850));
          addTearDown(() => tester.binding.setSurfaceSize(null));
          final api = _Api();
          bool? resultado;
          await tester.pumpWidget(
            ChangeNotifierProvider(
              create:
                  (_) => LocaleSettingsProvider(
                    regionalizacaoService: _Regionalizacao(),
                  ),
              child: MaterialApp(
                theme: ThemeData(brightness: brilho),
                home: Scaffold(
                  body: Builder(
                    builder:
                        (context) => TextButton(
                          onPressed: () async {
                            resultado = await (mobile
                                ? revisarEstornoMobile
                                : revisarEstornoWeb)(
                              context,
                              'm',
                              '123',
                              service: api,
                            );
                          },
                          child: const Text('abrir'),
                        ),
                  ),
                ),
              ),
            ),
          );
          final context = tester.element(find.text('abrir'));
          await tester.tap(find.text('abrir'));
          await tester.pumpAndSettle();
          expect(find.textContaining('67'), findsOneWidget);
          expect(find.textContaining('100'), findsOneWidget);
          expect(api.chamadas, 0);
          final confirmar = find.text(context.t('receipt.reverse')).last;
          await tester.tap(confirmar);
          await tester.pump();
          expect(api.chamadas, 1);
          expect(resultado, isNull);
          api.confirmacao.complete();
          await tester.pump();
          await tester.pump(const Duration(seconds: 1));
          await tester.pumpAndSettle();
          expect(resultado, true);
          expect(api.chamadas, 1);
          expect(tester.takeException(), isNull);
        },
      );
    }
  }
}
