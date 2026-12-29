import 'package:sixpos/design_system/themes/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sixpos/core/services/admin_planos_service.dart';
import 'package:sixpos/l10n/plan_texts.dart';
import 'package:sixpos/presentation/images/image_plan_fields.dart';
import 'package:sixpos/presentation/screens/admin_planos_web_page.dart';
import 'package:sixpos/presentation/screens/admin_planos_mobile_screen.dart';

void main() {
  const t = PlanTexts('pt');
  final plan = AdminPlanoPublico.fromJson({
    'id': 'A',
    'codigo': 'STARTER',
    'status': 'PUBLICADO',
    'ordemExibicao': 3,
    'precos': [
      {'currencyCode': 'BRL', 'periodicidade': 'MENSAL', 'valor': 1},
      {'currencyCode': 'BRL', 'periodicidade': 'ANUAL', 'valor': 249},
    ],
    'traducoes': {
      for (final lang in ['pt-BR', 'en-US', 'es-ES'])
        lang: {'nome': 'Starter', 'chamadaAcao': 'OK'},
    },
  });
  for (final mobile in [true, false]) {
    for (final dark in [false, true]) {
      testWidgets(
        'editor mobile=$mobile dark=$dark preserva dados, valida e confirma saída',
        (tester) async {
          await tester.binding.setSurfaceSize(
            mobile ? const Size(360, 780) : const Size(1000, 730),
          );
          addTearDown(() => tester.binding.setSurfaceSize(null));
          AdminPlanoSalvarInput? saved;
          final images =
              ImagePlanDraft()
                ..load({'enabled': false, 'history': 10, 'days': 90});
          await tester.pumpWidget(
            MaterialApp(
              theme: dark ? AppTheme.darkTheme : AppTheme.lightTheme,
              home: Scaffold(
                body: Builder(
                  builder:
                      (c) => TextButton(
                        onPressed: () async {
                          saved =
                              mobile
                                  ? await Navigator.push(
                                    c,
                                    MaterialPageRoute<AdminPlanoSalvarInput>(
                                      builder:
                                          (_) => PlanMobileEditor(
                                            plano: plan,
                                            texts: t,
                                            images: images,
                                          ),
                                    ),
                                  )
                                  : await showDialog<AdminPlanoSalvarInput>(
                                    context: c,
                                    builder:
                                        (_) => PlanWebEditor(
                                          plano: plan,
                                          texts: t,
                                          images: images,
                                        ),
                                  );
                        },
                        child: const Text('open'),
                      ),
                ),
              ),
            ),
          );
          Future<void> tap(String text) async {
            final target = find.text(text).first;
            await tester.ensureVisible(target);
            await tester.pumpAndSettle();
            await tester.tap(target);
            await tester.pumpAndSettle();
          }

          await tap('open');
          expect(find.byType(Tab), findsNWidgets(5));
          expect(find.textContaining('MongoDB'), findsNothing);
          expect(find.text(t.pending), findsNothing);
          await tester.enterText(find.byType(TextField).first, 'PLUS');
          await tester.pumpAndSettle();
          expect(find.text(t.pending), findsOneWidget);
          await tap('Preços');
          expect(find.text('249,00'), findsOneWidget);
          await tester.enterText(find.widgetWithText(TextField, '249,00'), '');
          await tap('Recursos');
          await tester.tap(find.byType(SwitchListTile).first);
          await tester.pumpAndSettle();
          await tester.enterText(
            find.byKey(const ValueKey('plan-image-true')),
            '17',
          );
          await tap('Condições');
          await tap(t.saveChanges);
          expect(find.text(t.invalidPrice), findsOneWidget);
          await tester.enterText(find.byType(TextField).last, '289,90');
          await tap('Recursos');
          expect(find.text('17'), findsOneWidget);
          await tap('Traduções');
          await tap('English');
          await tester.enterText(find.widgetWithText(TextField, 'Starter'), '');
          await tap('Geral');
          await tap(t.saveChanges);
          expect(find.text(t.incompleteTranslation('en-US')), findsOneWidget);
          await tester.enterText(
            find.byType(TextField).first,
            'Starter English',
          );
          await tester.pumpAndSettle();
          await tap(t.cancel);
          await tap(t.keepEditing);
          await tap('Geral');
          expect(find.text('PLUS'), findsOneWidget);
          await tap(t.saveChanges);
          expect(saved?.codigo, 'PLUS');
          expect(saved?.precos.last.valor, 289.90);
          expect(saved?.traducoes.length, 3);
          expect(saved?.traducoes['en-US']?.nome, 'Starter English');
          expect(saved?.traducoes['pt-BR']?.nome, 'Starter');
          expect(images.history, 17);
          expect(tester.takeException(), isNull);
          await tap('open');
          await tester.enterText(find.byType(TextField).first, 'OTHER');
          await tester.pumpAndSettle();
          await tester.binding.handlePopRoute();
          await tester.pumpAndSettle();
          await tap(t.discard);
          expect(find.text('open'), findsOneWidget);
        },
      );
    }
  }
}
