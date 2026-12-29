import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sixpos/core/services/admin_planos_service.dart';
import 'package:sixpos/l10n/plan_texts.dart';
import 'package:sixpos/presentation/controllers/plan_directory.dart';
import 'package:sixpos/presentation/screens/admin_planos_web_page.dart';
import 'package:sixpos/presentation/screens/admin_planos_mobile_screen.dart';

AdminPlanoPublico make(String code, String status, int order, int price) =>
    AdminPlanoPublico.fromJson({
      'id': code,
      'codigo': code,
      'status': status,
      'ordemExibicao': order,
      'traducoes': {
        'pt-BR': {'nome': 'Starter', 'descricao': 'Balcão $code'},
      },
      'precos': [
        {'currencyCode': 'BRL', 'valor': price, 'periodicidade': 'MENSAL'},
        {'currencyCode': 'BRL', 'valor': 249, 'periodicidade': 'ANUAL'},
        {'currencyCode': 'BRL', 'valor': 0, 'periodicidade': 'GRATUITO'},
      ],
    });
void main() {
  final plans = [
    make('TERCEIRO', 'PUBLICADO', 10, 9),
    make('STARTER', 'ARQUIVADO', 1, 100),
    make('PRO', 'RASCUNHO', 3, 25),
  ];
  const texts = PlanTexts('pt');
  test(
    'ordem da lista, busca, filtros e preços não alteram a ordem publicada',
    () {
      final d = PlanDirectory();
      expect(d.filtered(plans, texts).first.codigo, 'STARTER');
      d.order('MENSAL');
      expect(d.filtered(plans, texts).first.codigo, 'TERCEIRO');
      d.order('MENSAL');
      expect(d.filtered(plans, texts).first.codigo, 'STARTER');
      d.columns({'status'});
      expect(d.sort, 'name');
      expect(d.visible, {'name', 'status'});
      d.query = 'balcão pro';
      expect(d.search(plans).single.codigo, 'PRO');
      d.filter = 'PUBLICADO';
      expect(d.filtered(plans, texts).single.codigo, 'TERCEIRO');
      expect(plans.first.ordemExibicao, 10);
      expect(plans.first.display('MENSAL', texts, 'pt-BR'), contains('9,00'));
      expect(plans.first.display('other', texts, 'pt-BR'), 'Gratuito');
    },
  );
  for (final mobile in [true, false]) {
    for (final dark in [true, false]) {
      testWidgets('catálogo mobile=$mobile dark=$dark', (tester) async {
        await tester.binding.setSurfaceSize(Size(mobile ? 360 : 1440, 900));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final d = PlanDirectory();
        String edited = '';
        await tester.pumpWidget(
          MaterialApp(
            theme: dark ? ThemeData.dark() : ThemeData.light(),
            home: Scaffold(
              body: SingleChildScrollView(
                child: StatefulBuilder(
                  builder: (c, update) {
                    void change() => update(() {});
                    void edit(AdminPlanoPublico p) {
                      edited = p.codigo;
                    }

                    return mobile
                        ? PlanMobileList(plans, d, change, edit, (_) {})
                        : PlanWebList(plans, d, change, edit, (_) {});
                  },
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.byType(FilterChip), findsNWidgets(4));
        expect(find.textContaining('MRR'), findsNothing);
        await tester.tap(find.byType(FilterChip).at(1));
        await tester.pumpAndSettle();
        expect(d.filter, 'PUBLICADO');
        expect(find.byIcon(Icons.edit_outlined), findsOneWidget);
        await tester.ensureVisible(find.byIcon(Icons.edit_outlined));
        await tester.tap(find.byIcon(Icons.edit_outlined));
        expect(edited, 'TERCEIRO');
        await tester.enterText(find.byType(TextFormField), 'notfound');
        await tester.pumpAndSettle();
        expect(find.byIcon(Icons.edit_outlined), findsNothing);
        expect(tester.takeException(), isNull);
      });
    }
  }
}
