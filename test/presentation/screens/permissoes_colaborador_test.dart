import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sixpos/l10n/six_i18n.dart';
import 'package:sixpos/data/models/permissao_colaborador.dart';
import 'package:sixpos/presentation/components/mobile/permissoes_colaborador_mobile.dart';
import 'package:sixpos/presentation/components/web/permissoes_colaborador_web.dart';

void main() {
  for (final mobile in [true, false]) {
    for (final brilho in Brightness.values) {
      testWidgets(
        'permissões de catálogo independentes (mobile=$mobile, $brilho)',
        (tester) async {
          final form = GlobalKey<FormState>();
          final selecao = PermissaoColaborador.iniciais();
          await tester.binding.setSurfaceSize(Size(mobile ? 375 : 1024, 800));
          addTearDown(() => tester.binding.setSurfaceSize(null));
          await tester.pumpWidget(
            MaterialApp(
              theme: ThemeData(brightness: brilho),
              home: Scaffold(
                body: Form(
                  key: form,
                  child: SingleChildScrollView(
                    child: StatefulBuilder(
                      builder: (context, setState) {
                        void alterar(PermissaoColaborador permissao, bool valor) {
                          setState(() {
                            if (valor) {
                              selecao.add(permissao);
                            } else {
                              selecao.remove(permissao);
                            }
                          });
                        }

                        return mobile
                            ? PermissoesColaboradorMobile(
                              marcadas: selecao,
                              onChanged: alterar,
                            )
                            : PermissoesColaboradorWeb(
                              marcadas: selecao,
                              onChanged: alterar,
                            );
                      },
                    ),
                  ),
                ),
              ),
            ),
          );
          final context = tester.element(find.byType(Scaffold));
          expect(selecao, {PermissaoColaborador.agendaPessoal});
          expect(find.widgetWithText(SwitchListTile, context.t('staff.os.criarOs')), findsNothing);
          final etiquetas = find.widgetWithText(SwitchListTile, 'Labels');
          expect(etiquetas, findsOneWidget);
          await tester.ensureVisible(etiquetas);
          await tester.tap(etiquetas);
          await tester.pumpAndSettle();
          expect(PermissaoColaborador.codigosConvite(selecao), contains('ETIQUETAS_GERENCIAR'));
          final servicos = find.widgetWithText(
            SwitchListTile,
            'Create services',
          );
          await tester.ensureVisible(servicos);
          await tester.tap(servicos);
          await tester.pumpAndSettle();
          expect(selecao.contains(PermissaoColaborador.servicos), isTrue);
          expect(selecao.contains(PermissaoColaborador.produtos), isFalse);
          expect(selecao.contains(PermissaoColaborador.receber), isFalse);
          Finder controle(String chave) => find.widgetWithText(SwitchListTile, context.t(chave));
          Future<void> alternar(String chave) async {
            final alvo = controle(chave);
            await tester.ensureVisible(alvo);
            await tester.tap(alvo);
            await tester.pumpAndSettle();
          }

          Future<void> abrirGrupo(String chave) async {
            final alvo = find.widgetWithText(ExpansionTile, context.t(chave));
            await tester.ensureVisible(alvo);
            await tester.tap(find.text(context.t(chave)).first);
            await tester.pumpAndSettle();
          }

          await abrirGrupo('web.navigation.operations.sales');
          await alternar(PermissaoColaborador.resumo.titulo);
          expect(selecao.contains(PermissaoColaborador.resumo), isTrue);
          expect(selecao.contains(PermissaoColaborador.vendas), isFalse);
          await abrirGrupo('web.navigation.operations.purchases');
          await alternar(PermissaoColaborador.comprasRead.titulo);
          expect(selecao.where((p) => p.grupo == GrupoPermissao.compras),
              [PermissaoColaborador.comprasRead]);

          const frente = 'web.navigation.operations.pos';
          await alternar('web.navigation.operations.technicalService');
          expect(selecao.contains(PermissaoColaborador.assistencia), isFalse);
          await tester.tap(find.text(context.t('staff.os.proprias')).last);
          await tester.pumpAndSettle();
          expect(selecao.contains(PermissaoColaborador.consultarTodasOs), isFalse);
          await alternar('staff.os.criarOs');
          expect(selecao.contains(PermissaoColaborador.criarOs), isTrue);
          await alternar('web.navigation.operations.technicalService');
          expect(selecao.any((p) => p.operacaoAssistencia), isFalse);
          expect(controle('staff.pos.sell'), findsNothing);
          expect(controle('staff.pos.receive'), findsNothing);
          expect(form.currentState!.validate(), isTrue);
          await alternar(frente);
          expect(form.currentState!.validate(), isFalse);
          await tester.pump();
          expect(find.text(context.t('staff.pos.chooseOperation')), findsOneWidget);
          await alternar('staff.pos.reverse');
          expect(form.currentState!.validate(), isTrue);
          final cadastro = <String, dynamic>{};
          PermissaoColaborador.aplicar(cadastro, selecao);
          expect(PermissaoColaborador.ler(cadastro), contains(PermissaoColaborador.estornar));
          expect(PermissaoColaborador.ler(cadastro), isNot(contains(PermissaoColaborador.receber)));
          expect(PermissaoColaborador.codigosConvite(selecao), contains('CAIXA_ESTORNAR_RECEBIMENTOS'));
          await alternar('staff.pos.reverse');
          PermissaoColaborador.aplicar(cadastro, selecao);
          expect(PermissaoColaborador.ler(cadastro), isNot(contains(PermissaoColaborador.estornar)));
          await alternar('staff.pos.receive');
          expect(form.currentState!.validate(), isTrue);
          expect(selecao.contains(PermissaoColaborador.vendas), isFalse);
          expect(PermissaoColaborador.codigosConvite(selecao), containsAll(['CAIXA_RECEBER', 'CAIXA_RECEBER_PROPRIAS']));
          await alternar('staff.pos.sell');
          expect(selecao.containsAll([PermissaoColaborador.vendas, PermissaoColaborador.receber]), isTrue);
          await alternar(frente);
          expect(selecao.any((p) => p.operacaoFrenteCaixa), isFalse);
          expect(tester.takeException(), isNull);
        },
      );
    }
  }
}
