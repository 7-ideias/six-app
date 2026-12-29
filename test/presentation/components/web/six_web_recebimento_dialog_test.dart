import 'package:sixpos/presentation/components/mobile/six_mobile_recebimento_bottom_sheet.dart';
import 'dart:async';
import 'package:sixpos/data/models/agenda_financeira_baixa_model.dart';
import 'package:sixpos/data/models/agenda_financeira_lancamento_model.dart';
import 'package:sixpos/core/services/agenda_financeira_lancamento_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sixpos/data/models/caixa_completo_movimentos_models.dart';
import 'package:sixpos/data/models/caixa_models.dart';
import 'package:sixpos/data/models/regionalizacao_models.dart';
import 'package:sixpos/data/services/caixa/caixa_api_client.dart';
import 'package:sixpos/data/services/regionalizacao/regionalizacao_api_client.dart';
import 'package:sixpos/domain/services/regionalizacao/regionalizacao_service.dart';
import 'package:sixpos/presentation/components/web/six_web_recebimento_dialog.dart';
import 'package:sixpos/providers/locale_settings_provider.dart';
import 'package:sixpos/presentation/theme/web_theme_tokens.dart';

void main() {
  testWidgets(
    'PDV web reabre parcial com Pix e dinheiro sem finalizar a venda',
    (tester) async {
      SixWebRecebimentoResultado? recebido;
      await _pumpHarness(
        tester,
        comercial: true,
        pagamentosPdv: {'tipo2': 5000, 'tipo1': 3000},
        onResult: (r) => recebido = r,
      );
      for (final label in [
        'Abrir recebimento',
        'Conferir parcial · R\$ 80,00',
        'Aplicar pagamento R\$ 80,00',
      ]) {
        final alvo = find.text(label).last;
        await tester.ensureVisible(alvo);
        await tester.pumpAndSettle();
        await tester.tap(alvo);
        await tester.pumpAndSettle();
      }
      expect(recebido?.parcial, isTrue);
      expect(recebido?.valor, 80);
      expect(recebido?.recebimentos.map((f) => f.valor), [50, 30]);
    },
  );

  for (final mobile in [false, true]) {
    for (final agenda in [false, true]) {
      testWidgets(
        'Dinheiro e Pix com troco em tema escuro mobile=$mobile agenda=$agenda',
        (tester) async {
          double? troco;
          Map<String, double>? entrada;
          await _pumpHarness(
            tester,
            comercial: !agenda,
            mobile: mobile,
            total: 122,
            theme: ThemeData.dark(),
            permitirParcial: false,
            dadosBaixa:
                agenda
                    ? const AgendaBaixaDados(
                      valorOriginal: 122,
                      valorAberto: 122,
                    )
                    : null,
            onResult: (r) {
              troco = r?.troco;
              entrada = {for (final f in r!.recebimentos) f.codigo: f.valor};
            },
            onMobile: (r) {
              troco = r?.troco;
              entrada = {for (final f in r!.recebimentos) f.codigo: f.valor};
            },
          );
          if (mobile) tester.view.physicalSize = const Size(360, 740);
          Future<void> tap(String text) async {
            final f = find.text(text).last;
            await tester.ensureVisible(f);
            await tester.pumpAndSettle();
            await tester.tap(f);
            await tester.pumpAndSettle();
          }

          await tap('Abrir recebimento');
          expect(find.text('Dividir pagamento'), findsNothing);
          for (final (id, v) in [('tipo2', '42'), ('tipo1', '100')]) {
            await tester.enterText(find.byKey(ValueKey('split-$id')), v);
            await tester.pumpAndSettle();
          }
          final chip = find.byKey(const ValueKey('receipt-change'));
          expect(
            (tester.widget<Container>(chip).decoration! as BoxDecoration).color,
            const Color(0xff103d35),
          );
          if (mobile) {
            tester.view.viewInsets = const FakeViewPadding(bottom: 310);
            addTearDown(tester.view.resetViewInsets);
            await tester.pumpAndSettle();
            expect(find.text(r'R$ 20,00').hitTestable(), findsOneWidget);
            tester.view.resetViewInsets();
            await tester.pumpAndSettle();
          }
          await tap(r'Conferir total · R$ 122,00');
          expect(entrada, isNull);
          await tap(r'Confirmar R$ 122,00');
          expect(troco, 20);
          expect(entrada, {'tipo1': 80, 'tipo2': 42});
        },
      );
    }
    for (final parcial in [false, true]) {
      testWidgets(
        'Troco automático com notas e cores parcial=$parcial mobile=$mobile',
        (tester) async {
          double? troco, liquido;
          await _pumpHarness(
            tester,
            comercial: true,
            mobile: mobile,
            total: 122,
            onResult: (r) {
              troco = r?.troco;
              liquido = r?.recebimentos.single.valor;
            },
            onMobile: (r) {
              troco = r?.troco;
              liquido = r?.recebimentos.single.valor;
            },
          );
          if (mobile) tester.view.physicalSize = const Size(360, 740);
          Future<void> tap(Finder f) async {
            await tester.ensureVisible(f.last);
            await tester.pumpAndSettle();
            await tester.tap(f.last);
            await tester.pumpAndSettle();
          }

          await tap(find.text('Abrir recebimento'));
          if (parcial) {
            await tap(find.text('Receber parte'));
            await tester.enterText(find.byType(TextFormField).last, '100');
            await tester.pumpAndSettle();
            await tap(find.text('Continuar'));
          }
          await tap(find.byKey(const ValueKey('split-tipo1')));
          final cash = find.byKey(const ValueKey('split-tipo1'));
          if (parcial) {
            await tester.enterText(cash, '150');
          } else {
            await tap(find.byKey(const ValueKey('nota-100')));
            expect(find.byKey(const ValueKey('receipt-open')), findsOneWidget);
            await tap(find.byKey(const ValueKey('nota-50')));
          }
          await tester.pumpAndSettle();
          Color? cor(String key) =>
              (tester.widget<Container>(find.byKey(ValueKey(key))).decoration!
                      as BoxDecoration)
                  .color;
          expect(cor('receipt-change'), const Color(0xffdcf7ef));
          expect(
            cor(parcial ? 'receipt-open' : 'receipt-paid'),
            parcial ? const Color(0xfffff3d7) : const Color(0xffeffaf6),
          );
          if (mobile) {
            tester.view.viewInsets = const FakeViewPadding(bottom: 310);
            addTearDown(tester.view.resetViewInsets);
            await tester.pumpAndSettle();
            expect(
              find.text(parcial ? r'R$ 50,00' : r'R$ 28,00').hitTestable(),
              findsOneWidget,
            );
            tester.view.resetViewInsets();
            await tester.pumpAndSettle();
          }
          await tap(
            find.text(
              parcial
                  ? r'Conferir parcial · R$ 100,00'
                  : r'Conferir total · R$ 122,00',
            ),
          );
          await tap(
            find.text(
              parcial ? r'Confirmar R$ 100,00' : r'Confirmar R$ 122,00',
            ),
          );
          expect(troco, parcial ? 50 : 28);
          expect(liquido, parcial ? 100 : 122);
        },
      );
    }
    for (final agenda in [true, false]) {
      testWidgets(
        'Somente o dinheiro entra na parcial de 100, mobile=$mobile agenda=$agenda',
        (tester) async {
          List<String>? codigos;
          bool? parcial;
          await _pumpHarness(
            tester,
            comercial: !agenda,
            mobile: mobile,
            total: 122,
            permitirAjustes: agenda,
            dadosBaixa:
                agenda
                    ? const AgendaBaixaDados(
                      valorOriginal: 122,
                      valorAberto: 122,
                    )
                    : null,
            onResult: (r) {
              parcial = r?.parcial;
              codigos = r?.recebimentos.map((e) => e.codigo).toList();
            },
            onMobile: (r) {
              parcial = r?.parcial;
              codigos = r?.recebimentos.map((e) => e.codigo).toList();
            },
          );
          if (mobile) tester.view.physicalSize = const Size(360, 740);
          Future<void> tap(String label) async {
            final f = find.text(label).last;
            await tester.ensureVisible(f);
            await tester.pumpAndSettle();
            await tester.tap(f);
            await tester.pumpAndSettle();
          }

          await tap('Abrir recebimento');
          expect(find.text('Dividir pagamento'), findsNothing);
          Finder campo(int n) => find.byKey(ValueKey('split-tipo$n'));
          bool foco(int n) =>
              tester
                  .widget<EditableText>(
                    find.descendant(
                      of: campo(n),
                      matching: find.byType(EditableText),
                    ),
                  )
                  .focusNode
                  .hasFocus;
          expect(foco(1), !mobile);
          await tester.enterText(campo(1), '100');
          await tester.pumpAndSettle();
          expect(find.text(r'Usar R$ 22,00'), findsNWidgets(3));
          expect(find.textContaining('22,00'), findsWidgets);
          if (mobile) {
            await tester.testTextInput.receiveAction(TextInputAction.next);
          } else {
            await tester.sendKeyEvent(LogicalKeyboardKey.tab);
          }
          await tester.pumpAndSettle();
          expect(foco(2), isTrue);
          if (!mobile) {
            await tester.sendKeyEvent(LogicalKeyboardKey.enter);
            await tester.pumpAndSettle();
            expect(foco(3), isTrue);
          }
          if (mobile && !agenda) {
            tester.view.viewInsets = const FakeViewPadding(bottom: 310);
            addTearDown(tester.view.resetViewInsets);
            await tester.pumpAndSettle();
            expect(
              find.text('Conferir parcial · R\$ 100,00').hitTestable(),
              findsOneWidget,
            );
            tester.view.resetViewInsets();
            await tester.pumpAndSettle();
          }
          await tap('Conferir parcial · R\$ 100,00');
          expect(codigos, isNull);
          expect(find.textContaining('R\$ 22,00'), findsWidgets);
          await tap('Confirmar R\$ 100,00');
          expect(parcial, isTrue);
          expect(codigos, ['tipo1']);
        },
      );
    }

    testWidgets(
      'Limite parcial opcional mantém dinheiro ao voltar ao total mobile=$mobile',
      (tester) async {
        await _pumpHarness(tester, comercial: true, mobile: mobile, total: 120);
        if (mobile) tester.view.physicalSize = const Size(360, 740);
        Future<void> tocar(String texto) async {
          final alvo = find.text(texto).last;
          await tester.ensureVisible(alvo);
          await tester.pumpAndSettle();
          await tester.tap(alvo);
          await tester.pumpAndSettle();
        }

        await tocar('Abrir recebimento');
        expect(find.text('Informe pelo menos um valor.'), findsOneWidget);
        expect(find.text('Receber tudo'), findsNothing);
        await tocar('Receber parte');
        await tester.enterText(find.byType(TextFormField).last, '80');
        await tester.pumpAndSettle();
        await tocar('Continuar');
        expect(find.text('Receber parte'), findsOneWidget);
        expect(find.text('Receber tudo'), findsOneWidget);
        final campo = find.byKey(const ValueKey('split-tipo1'));
        await tester.enterText(campo, '100');
        await tester.pumpAndSettle();
        expect(find.text(r'R$ 20,00'), findsOneWidget);
        expect(find.text(r'Conferir parcial · R$ 80,00'), findsOneWidget);
        await tocar('Receber tudo');
        expect(find.byKey(const ValueKey('receipt-change')), findsNothing);
        expect(find.text(r'Conferir parcial · R$ 100,00'), findsOneWidget);
        await tocar('Pix');
        expect(find.text(r'Conferir total · R$ 120,00'), findsOneWidget);
      },
    );

    testWidgets('Edição, limpeza e preenchimento direto mobile=$mobile', (
      tester,
    ) async {
      await _pumpHarness(tester, comercial: true, mobile: mobile, total: 122);
      if (mobile) tester.view.physicalSize = const Size(360, 740);
      Future<void> tap(Finder alvo) async {
        await tester.ensureVisible(alvo.last);
        await tester.pumpAndSettle();
        await tester.tap(alvo.last);
        await tester.pumpAndSettle();
      }

      await tap(find.text('Abrir recebimento'));
      expect(find.text('Uma forma'), findsNothing);
      expect(find.byType(TextFormField), findsNWidgets(4));
      final cash = find.byKey(const ValueKey('split-tipo1'));
      await tester.enterText(cash, '80');
      await tester.pumpAndSettle();
      await tap(find.byKey(const ValueKey('restante-tipo2')));
      final pix = find.byKey(const ValueKey('split-tipo2'));
      expect(tester.widget<TextFormField>(pix).controller!.text, '42,00');
      await tester.enterText(pix, '42,01');
      await tester.pumpAndSettle();
      expect(find.text(r'R$ 0,01'), findsOneWidget);
      await tester.enterText(pix, '122,01');
      await tester.pumpAndSettle();
      expect(find.textContaining('Excesso na distribuição'), findsOneWidget);
      expect(
        tester
            .widget<FilledButton>(
              find.widgetWithText(FilledButton, 'Conferir recebimento'),
            )
            .onPressed,
        isNull,
      );
      await tap(find.byKey(const ValueKey('clear-tipo2')));
      expect(tester.widget<TextFormField>(pix).controller!.text, isEmpty);
      await tap(find.byKey(const ValueKey('restante-tipo2')));
      expect(find.text('Uma forma'), findsNothing);
      await tap(find.byKey(const ValueKey('clear-tipo2')));
      await tap(find.byKey(const ValueKey('clear-tipo1')));
      await tap(find.text('Dinheiro'));
      expect(tester.widget<TextFormField>(cash).controller!.text, '122,00');
      expect(find.text(r'Conferir total · R$ 122,00'), findsOneWidget);
    });

    for (final dark in [false, true]) {
      for (final agenda in [true, false]) {
        testWidgets(
          'Quatro formas agenda=$agenda sem permissão parcial mobile=$mobile dark=$dark',
          (tester) async {
            List<double>? valores;
            await _pumpHarness(
              tester,
              comercial: !agenda,
              permitirAjustes: agenda,
              dadosBaixa:
                  agenda
                      ? const AgendaBaixaDados(
                        valorOriginal: 122,
                        valorAberto: 122,
                      )
                      : null,
              mobile: mobile,
              total: 122,
              permitirParcial: false,
              theme: dark ? ThemeData.dark() : ThemeData.light(),
              onResult:
                  (r) => valores = r?.recebimentos.map((e) => e.valor).toList(),
              onMobile:
                  (r) => valores = r?.recebimentos.map((e) => e.valor).toList(),
            );
            if (mobile) tester.view.physicalSize = const Size(360, 740);
            Future<void> tap(String label) async {
              final alvo = find.text(label).last;
              await tester.ensureVisible(alvo);
              await tester.pumpAndSettle();
              await tester.tap(alvo);
              await tester.pumpAndSettle();
            }

            await tap('Abrir recebimento');
            expect(find.text('Receber parte'), findsNothing);
            expect(find.text('Dividir pagamento'), findsNothing);
            for (final (codigo, valor) in [
              ('tipo1', '50'),
              ('tipo2', '30'),
              ('tipo3', '22'),
              ('tipo4', ''),
            ]) {
              final campo = find.byKey(ValueKey('split-$codigo'));
              expect(
                tester.widget<TextFormField>(campo).controller!.text,
                isEmpty,
              );
              if (valor.isEmpty) {
                await tap(r'Usar R$ 20,00');
                expect(
                  tester.widget<TextFormField>(campo).controller!.text,
                  '20,00',
                );
              }
              if (valor.isNotEmpty) {
                await tester.enterText(campo, valor);
                await tester.pumpAndSettle();
                expect(
                  tester
                      .widget<FilledButton>(
                        find.widgetWithText(
                          FilledButton,
                          'Conferir recebimento',
                        ),
                      )
                      .onPressed,
                  isNull,
                );
              }
            }
            await tap('Conferir total · R\$ 122,00');
            expect(valores, isNull);
            await tap('Editar valores');
            await tap('Conferir total · R\$ 122,00');
            await tap('Confirmar R\$ 122,00');
            expect(valores, [50, 30, 22, 20]);
            expect(tester.takeException(), isNull);
          },
        );
      }
      testWidgets(
        'Oferta de data aparece apenas ao abrir recebimento mobile=$mobile dark=$dark',
        (tester) async {
          await _pumpHarness(
            tester,
            comercial: true,
            mobile: mobile,
            permitirParcial: false,
            ofertaData: const Text('Oferta de data'),
            theme: dark ? ThemeData.dark() : ThemeData.light(),
          );
          if (mobile) tester.view.physicalSize = const Size(360, 740);
          expect(find.text('Oferta de data'), findsNothing);
          await tester.tap(find.text('Abrir recebimento'));
          await tester.pumpAndSettle();
          expect(find.text('Oferta de data'), findsOneWidget);
          expect(find.text('Receber parte'), findsNothing);
          expect(tester.takeException(), isNull);
        },
      );
      testWidgets('Recebimento comercial mobile=$mobile dark=$dark', (
        tester,
      ) async {
        await _pumpHarness(
          tester,
          comercial: true,
          mobile: mobile,
          theme: dark ? ThemeData.dark() : ThemeData.light(),
        );
        if (mobile) tester.view.physicalSize = const Size(360, 740);
        Future<void> tap(String s) async {
          final f = find.text(s).last;
          await tester.ensureVisible(f);
          await tester.pumpAndSettle();
          await tester.tap(f);
          await tester.pumpAndSettle();
        }

        await tap('Abrir recebimento');
        expect(find.text('Pix'), findsOneWidget);
        expect(
          tester
              .widget<FilledButton>(
                find.widgetWithText(FilledButton, 'Conferir recebimento'),
              )
              .onPressed,
          isNull,
        );
        await tap('Receber parte');
        await tester.enterText(find.byType(TextFormField).last, '80');
        await tester.pumpAndSettle();
        await tap('Continuar');
        await tap('Pix');
        expect(find.text('Dividir pagamento'), findsNothing);
        await tester.enterText(find.byKey(const ValueKey('split-tipo2')), '50');
        await tester.pumpAndSettle();
        await tester.enterText(find.byKey(const ValueKey('split-tipo1')), '30');
        await tester.pumpAndSettle();
        expect(find.text('Calcular troco'), findsNothing);
        await tester.enterText(find.byKey(const ValueKey('split-tipo1')), '50');
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('receipt-change')), findsOneWidget);
        expect(find.byKey(const ValueKey('receipt-open')), findsOneWidget);
        await tap('Conferir parcial · R\$ 80,00');
        expect(find.text('Confirmar R\$ 80,00'), findsOneWidget);
        expect(find.text('R\$ 20,00'), findsWidgets);
        await tap('Editar valores');
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(find.text('Descartar alterações?'), findsOneWidget);
        await tap('Descartar');
        expect(tester.takeException(), isNull);
      });
    }
  }

  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized();
  });

  testWidgets('shows impact route surface with contextual summary', (
    WidgetTester tester,
  ) async {
    await _pumpHarness(tester);

    await tester.tap(find.text('Abrir recebimento'));
    await tester.pumpAndSettle();

    expect(find.text('Receber venda em aberto'), findsOneWidget);
    expect(
      find.text('Venda web para receber depois 2026-08-25T13:30:33.043'),
      findsOneWidget,
    );
    expect(find.text('R\$ 99,00'), findsWidgets);
    expect(find.byType(BackdropFilter), findsOneWidget);
    expect(find.text('Formas de recebimento'), findsAtLeastNWidgets(1));
    expect(tester.takeException(), isNull);
  });

  testWidgets('closes with escape while interactive', (
    WidgetTester tester,
  ) async {
    SixWebRecebimentoResultado? result;
    await _pumpHarness(
      tester,
      onResult: (SixWebRecebimentoResultado? value) {
        result = value;
      },
    );

    await tester.tap(find.text('Abrir recebimento'));
    await tester.pumpAndSettle();

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();

    expect(find.text('Receber venda em aberto'), findsNothing);
    expect(result, isNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('uses semantic state color for total and partial', (
    WidgetTester tester,
  ) async {
    const alert = Color(0xFFAE3688);
    final theme = ThemeData(
      colorScheme: ThemeData.light().colorScheme.copyWith(error: alert),
    );
    await _pumpHarness(tester, theme: theme);

    await tester.tap(find.text('Abrir recebimento'));
    await tester.pumpAndSettle();

    expect(_stateStripColor(tester), WebThemeTokens.resolve(theme).success);

    await tester.tap(find.text('Parcial'));
    await tester.pumpAndSettle();

    expect(_stateStripColor(tester), alert);
    expect(tester.takeException(), isNull);
  });
  for (final pagamento in [false, true]) {
    testWidgets('adjusted total returns cash separately, payment=$pagamento', (
      tester,
    ) async {
      SixWebRecebimentoResultado? result;
      await _pumpHarness(
        tester,
        permitirAjustes: true,
        pagamento: pagamento,
        onResult: (v) => result = v,
      );
      await tester.tap(find.text('Abrir recebimento'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('settlement-discount')),
        '10,00',
      );
      await tester.enterText(
        find.byKey(const ValueKey('settlement-surcharge')),
        '2,00',
      );
      expect(
        tester
            .widget<TextField>(
              find.byKey(const ValueKey('settlement-method-0')),
            )
            .controller!
            .text,
        '91,00',
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text(pagamento ? 'Pagar total' : 'Receber total'));
      await tester.pumpAndSettle();
      expect(result, isNotNull);
      expect(result!.valor, 91);
      expect(result!.desconto, 10);
      expect(result!.acrescimo, 2);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('partial keeps remaining balance and rejects full discount', (
    tester,
  ) async {
    SixWebRecebimentoResultado? result;
    await _pumpHarness(
      tester,
      permitirAjustes: true,
      onResult: (v) => result = v,
    );
    await tester.tap(find.text('Abrir recebimento'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('settlement-discount')),
      '99',
    );
    await tester.tap(find.text('Receber total'));
    await tester.pumpAndSettle();
    expect(result, isNull);
    await tester.enterText(
      find.byKey(const ValueKey('settlement-discount')),
      '10',
    );
    await tester.enterText(
      find.byKey(const ValueKey('settlement-surcharge')),
      '2',
    );
    await tester.tap(find.text('Parcial'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('settlement-method-0')),
      '40',
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Receber parcial'));
    await tester.pumpAndSettle();
    expect(result, isNotNull);
    expect(result!.valor, 40);
    expect(result!.desconto, 10);
    expect(result!.acrescimo, 2);
    expect(tester.takeException(), isNull);
  });

  testWidgets('other flows do not display settlement adjustments', (
    tester,
  ) async {
    await _pumpHarness(tester);
    await tester.tap(find.text('Abrir recebimento'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('settlement-discount')), findsNothing);
  });
  testWidgets('classification and notes stay local until settlement', (
    tester,
  ) async {
    SixWebRecebimentoResultado? submitted;
    final date = DateTime(2026, 1, 20);
    await _pumpHarness(
      tester,
      permitirAjustes: true,
      dadosBaixa: AgendaBaixaDados(
        categoria: 'Escola',
        contato: 'Fornecedor original',
        contatoEditavel: true,
        observacoes: 'Nota original',
        dataInicial: date,
        valorOriginal: 99,
        valorAberto: 99,
      ),
      onConfirm: (v) async => submitted = v,
    );
    await tester.tap(find.text('Abrir recebimento'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Escola ·'), findsOneWidget);
    await tester.ensureVisible(
      find.byKey(const ValueKey('settlement-classification')),
    );
    await tester.tap(find.text('Editar classificação'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(
      find.byKey(const ValueKey('settlement-contact')),
    );
    await tester.enterText(
      find.byKey(const ValueKey('settlement-contact')),
      'Escola da Laura',
    );
    expect(submitted, isNull);
    for (final label in [
      'Pix',
      r'Conferir total · R$ 99,00',
      r'Confirmar R$ 99,00',
    ]) {
      await tester.ensureVisible(find.text(label));
      await tester.pumpAndSettle();
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
    }
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(submitted!.dataLiquidacao, date);
    expect(submitted!.classificacao!.nomeContato, 'Escola da Laura');
    expect(submitted!.classificacao!.categoria, isNull);
    expect(submitted!.classificacao!.observacoesLancamento, isNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('cancel discards edited contact without calling backend', (
    tester,
  ) async {
    var calls = 0;
    await _pumpHarness(
      tester,
      dadosBaixa: const AgendaBaixaDados(
        contato: 'Original',
        contatoEditavel: true,
      ),
      onConfirm: (_) async {
        calls++;
      },
    );
    await tester.tap(find.text('Abrir recebimento'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(
      find.byKey(const ValueKey('settlement-classification')),
    );
    await tester.tap(find.text('Editar classificação'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(
      find.byKey(const ValueKey('settlement-contact')),
    );
    await tester.enterText(
      find.byKey(const ValueKey('settlement-contact')),
      'Alterado',
    );
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(calls, 0);
    expect(find.text('Abrir recebimento'), findsOneWidget);
  });

  testWidgets(
    'save failure preserves form and processing blocks duplicate submits',
    (tester) async {
      var calls = 0;
      final pending = Completer<void>();
      await _pumpHarness(
        tester,
        permitirAjustes: true,
        onConfirm: (_) async {
          calls++;
          if (calls == 1) throw StateError('offline');
          await pending.future;
        },
      );
      await tester.tap(find.text('Abrir recebimento'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('settlement-discount')),
        '10',
      );
      await tester.tap(find.text('Receber total'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Não foi possível confirmar a baixa'),
        findsOneWidget,
      );
      expect(
        tester
            .widget<TextField>(
              find.byKey(const ValueKey('settlement-discount')),
            )
            .controller!
            .text,
        '10',
      );
      await tester.tap(find.text('Receber total'));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('Receber venda em aberto'), findsOneWidget);
      expect(calls, 2);
      pending.complete();
      await tester.pumpAndSettle();
      expect(find.text('Abrir recebimento'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  test(
    'classification patch preserves omitted fields and clears explicitly',
    () {
      final request = AgendaFinanceiraLiquidacaoRequest(
        tipoLiquidacao: 'TOTAL',
        dataLiquidacao: DateTime(2026, 1, 20),
        valorLiquidado: 99,
        formaPagamentoRealizada: 'tipo2',
        classificacao: const AgendaClassificacaoBaixa(
          categoria: '',
          alterarCentroCusto: true,
        ),
      );
      expect(request.toJson()['classificacao'], {
        'categoria': '',
        'alterarCentroCusto': true,
        'centroCustoId': null,
      });
    },
  );
  testWidgets('multiple methods preserve allocation and block excess', (
    tester,
  ) async {
    SixWebRecebimentoResultado? result;
    await _pumpHarness(
      tester,
      permitirAjustes: true,
      onResult: (v) => result = v,
    );
    await tester.tap(find.text('Abrir recebimento'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('settlement-method-0')),
      '60',
    );
    await tester.ensureVisible(find.text('Adicionar forma'));
    await tester.tap(find.text('Adicionar forma'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(
      find.byKey(const ValueKey('settlement-discount')),
    );
    await tester.enterText(
      find.byKey(const ValueKey('settlement-discount')),
      '10',
    );
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<TextField>(find.byKey(const ValueKey('settlement-method-0')))
          .controller!
          .text,
      '60',
    );
    expect(
      tester
          .widget<TextField>(find.byKey(const ValueKey('settlement-method-1')))
          .controller!
          .text,
      '39,00',
    );
    expect(find.textContaining('Valor excedente'), findsWidgets);
    final button = find.widgetWithText(FilledButton, 'Receber total');
    expect(tester.widget<FilledButton>(button).onPressed, isNull);
    await tester.ensureVisible(
      find.byKey(const ValueKey('settlement-method-1')),
    );
    await tester.enterText(
      find.byKey(const ValueKey('settlement-method-1')),
      '29',
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Receber total'));
    await tester.pumpAndSettle();
    expect(result!.valor, 89);
  });
}

Color? _stateStripColor(WidgetTester tester) {
  final Container strip = tester.widget<Container>(
    find.byKey(const Key('six-web-recebimento-state-strip')),
  );
  return strip.color;
}

Future<void> _pumpHarness(
  WidgetTester tester, {
  ValueChanged<SixWebRecebimentoResultado?>? onResult,
  ThemeData? theme,
  Widget? ofertaData,
  bool comercial = false,
  Map<String, int>? pagamentosPdv,
  bool mobile = false,
  double total = 99,
  bool permitirParcial = true,
  ValueChanged<SixMobileRecebimentoResultado?>? onMobile,
  bool permitirAjustes = false,
  bool pagamento = false,
  AgendaBaixaDados? dadosBaixa,
  Future<void> Function(SixWebRecebimentoResultado)? onConfirm,
}) async {
  tester.view.physicalSize = const Size(1440, 960);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  final LocaleSettingsProvider localeProvider = LocaleSettingsProvider(
    regionalizacaoService: RegionalizacaoService(
      apiClient: _FakeRegionalizacaoApiClient(),
    ),
  );

  await tester.pumpWidget(
    ChangeNotifierProvider<LocaleSettingsProvider>.value(
      value: localeProvider,
      child: MaterialApp(
        theme: theme,
        locale: const Locale('pt', 'BR'),
        supportedLocales: const <Locale>[Locale('pt', 'BR')],
        localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: Scaffold(
          body: Builder(
            builder: (BuildContext context) {
              return Center(
                child: FilledButton(
                  onPressed: () async {
                    if (mobile) {
                      final resultado =
                          await SixMobileRecebimentoBottomSheet.show(
                            context,
                            comercial: comercial,
                            ofertaData: ofertaData,
                            tipoInicial: SixMobileRecebimentoTipo.total,
                            dadosBaixa: dadosBaixa,
                            agendaService: _FakeAgendaService(),
                            permitirParcial: permitirParcial,
                            titulo: 'Receber venda',
                            descricao: 'Venda',
                            valorAberto: total,
                            caixaApiClient: _FakeCaixaApiClient(),
                          );
                      onMobile?.call(resultado);
                      return;
                    }
                    final SixWebRecebimentoResultado?
                    dialogResult = await SixWebRecebimentoDialog.show(
                      context,
                      comercial: comercial,
                      ofertaData: ofertaData,
                      pagamentosPdv: pagamentosPdv,
                      titulo: 'Receber venda em aberto',
                      permitirAjustes: permitirAjustes,
                      pagamento: pagamento,
                      dadosBaixa: dadosBaixa,
                      agendaService: _FakeAgendaService(),
                      onConfirm: onConfirm,
                      descricao:
                          'Venda web para receber depois 2026-08-25T13:30:33.043',
                      valorAberto: total,
                      contato: 'Cliente balcão',
                      permitirParcial: permitirParcial,
                      observacaoInicial:
                          'Recebimento realizado no frente de caixa web.',
                      caixaApiClient: _FakeCaixaApiClient(),
                    );
                    onResult?.call(dialogResult);
                  },
                  child: const Text('Abrir recebimento'),
                ),
              );
            },
          ),
        ),
      ),
    ),
  );

  await tester.pumpAndSettle();
}

class _FakeRegionalizacaoApiClient implements RegionalizacaoApiClient {
  @override
  Future<ConfiguracaoRegionalizacaoResponse> buscarRegionalizacao() async {
    return _defaultRegionalizacao();
  }

  @override
  Future<ConfiguracaoRegionalizacaoResponse> salvarRegionalizacao(
    SalvarConfiguracaoRegionalizacaoRequest request,
  ) async {
    return _defaultRegionalizacao();
  }

  ConfiguracaoRegionalizacaoResponse _defaultRegionalizacao() {
    return ConfiguracaoRegionalizacaoResponse(
      languageCode: 'pt',
      countryCode: 'BR',
      currencyCode: 'BRL',
      timeZone: 'America/Sao_Paulo',
      dateFormat: 'dd/MM/yyyy',
      timeFormat: '24h',
      decimalSeparator: ',',
      thousandSeparator: '.',
      firstDayOfWeek: 'MONDAY',
      numberPattern: '#,##0.00',
      decimalPlaces: 2,
      allowMultipleCurrencies: false,
      applyFinancialRounding: true,
    );
  }
}

class _FakeCaixaApiClient implements CaixaApiClient {
  @override
  Future<InformacoesBasicasCaixaResponse> getInformacoesBasicasDoCaixa() async {
    return InformacoesBasicasCaixaResponse(
      possuiSessaoAberta: true,
      tiposRecebimento: <TiposRecebimento>[
        TiposRecebimento(
          codigoTipo: 'tipo1',
          descricaoExibicao: 'Dinheiro',
          naturezaRecebimento: 'IMEDIATO',
          aceitaParcelamento: false,
          ativo: true,
          exigeCliente: false,
          ordemExibicao: 1,
          corHex: '#2563EB',
          icone: 'payments',
        ),
        TiposRecebimento(
          codigoTipo: 'tipo2',
          descricaoExibicao: 'Pix',
          naturezaRecebimento: 'IMEDIATO',
          aceitaParcelamento: false,
          ativo: true,
          exigeCliente: false,
          ordemExibicao: 2,
          corHex: '#2563EB',
          icone: 'qr_code',
        ),
        TiposRecebimento(
          codigoTipo: 'tipo3',
          descricaoExibicao: 'Crédito',
          naturezaRecebimento: 'IMEDIATO',
          aceitaParcelamento: false,
          ativo: true,
          exigeCliente: false,
          ordemExibicao: 3,
          corHex: '#2563EB',
          icone: 'qr_code',
        ),
        TiposRecebimento(
          codigoTipo: 'tipo4',
          descricaoExibicao: 'Débito',
          naturezaRecebimento: 'IMEDIATO',
          aceitaParcelamento: false,
          ativo: true,
          exigeCliente: false,
          ordemExibicao: 4,
          corHex: '#2563EB',
          icone: 'qr_code',
        ),
      ],
      caixas: const <String>[],
      caixaOuGuiche: const <CaixaOuGuiche>[],
      formas: const <FormaMovimento>[],
    );
  }

  @override
  Future<void> abrirCaixa(AbrirCaixaRequest request) => _unsupported();

  @override
  Future<TiposRecebimento> atualizarTipoRecebimentoConfiguravel({
    required String codigoTipo,
    required TiposRecebimento request,
  }) => _unsupported();

  @override
  Future<void> cancelarMovimento(String id) => _unsupported();

  @override
  Future<void> fecharCaixa(FecharCaixaRequest request) => _unsupported();

  @override
  Future<CaixaOuGuiche> criarCaixaOuGuiche(String nome) => _unsupported();

  @override
  Future<CaixaOuGuiche> editarCaixaOuGuiche({
    required String id,
    required String nome,
  }) => _unsupported();

  @override
  Future<List<MovimentoCaixa>> getMovimentos(String idSessaoCaixa) =>
      _unsupported();

  @override
  Future<ResumoCaixa> getResumo(String idSessaoCaixa) => _unsupported();

  @override
  Future<InformacoesCaixaComSomatorioResponse>
  getResumoDeMovimentosComSomatorio(String idSessaoCaixa) => _unsupported();

  @override
  Future<CaixaSessao?> getSessaoAtual() => _unsupported();

  @override
  Future<List<CaixaSessao>> getSessoesAbertas() => _unsupported();

  @override
  Future<List<TiposRecebimento>> listarTiposRecebimentoConfiguraveis() =>
      _unsupported();

  @override
  Future<void> registrarMovimento(RegistrarMovimentoRequest request) =>
      _unsupported();

  @override
  Future<void> restaurarTiposRecebimentoPadrao() => _unsupported();

  Future<T> _unsupported<T>() {
    throw UnimplementedError();
  }
}

class _FakeAgendaService extends AgendaFinanceiraLancamentoService {
  @override
  Future<List<CentroCustoModel>> listarCentrosCusto() async => [];
}
