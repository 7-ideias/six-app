import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sixpos/data/models/admin_visual_assets_models.dart';
import 'package:sixpos/presentation/admin/visual_asset_image_guide.dart';

void main() {
  for (final brightness in Brightness.values) {
    for (final language in ['pt', 'en', 'es']) {
      testWidgets('Financeiro · $language · $brightness', (tester) async {
        for (final space in ['EMPRESA', 'PESSOAL']) {
          final slot = AdminVisualAssetSlotPanel.fromJson({
            'slot': 'FINANCEIRO_MOBILE_$space',
            'plataforma': 'MOBILE',
            'recommendedWidth': 1536,
            'recommendedHeight': 1280,
          });
          expect(slot.hasImageGuide, isTrue);
          expect(slot.isFrontDeskImage, isFalse);
          expect(slot.aspectRatio, 6 / 5);
          await tester.pumpWidget(
            MaterialApp(
              theme: ThemeData(brightness: brightness),
              locale: Locale(language),
              supportedLocales: [Locale(language)],
              localizationsDelegates: GlobalMaterialLocalizations.delegates,
              home: Scaffold(
                body: SizedBox(
                  width: 230,
                  child: VisualAssetImageGuide(slot: slot),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(find.text('MOBILE · 1536 × 1280 px · 6:5'), findsOneWidget);
          final hint = switch (language) {
            'en' => 'title and description',
            'es' => 'título y la descripción',
            _ => 'título e a descrição',
          };
          expect(find.textContaining(hint), findsOneWidget);
          expect(tester.takeException(), isNull);
        }
      });

      testWidgets('Frente de caixa · $language · $brightness', (tester) async {
        for (final mobile in [false, true]) {
          final platform = mobile ? 'MOBILE' : 'WEB';
          final width = mobile ? 800 : 1600;
          final height = mobile ? 1000 : 600;
          for (final action in [
            'NOVA_VENDA',
            'NOVA_ASSISTENCIA',
            'VENDAS_A_RECEBER',
            'ASSISTENCIAS_A_RECEBER',
          ]) {
            final slot = AdminVisualAssetSlotPanel.fromJson({
              'slot': 'PDV_FRENTE_${platform}_$action',
              'plataforma': platform,
              'recommendedWidth': width,
              'recommendedHeight': height,
              'current': {'width': 960, 'height': 640},
            });
            expect(slot.isFrontDeskImage, isTrue);
            expect(slot.aspectRatio, width / height);
            expect(slot.current!.width, 960);
            expect(slot.current!.height, 640);
            await tester.pumpWidget(
              MaterialApp(
                theme: ThemeData(brightness: brightness),
                locale: Locale(language),
                supportedLocales: [Locale(language)],
                localizationsDelegates: GlobalMaterialLocalizations.delegates,
                home: Scaffold(
                  body: SizedBox(
                    width: 230,
                    child: VisualAssetImageGuide(slot: slot),
                  ),
                ),
              ),
            );
            await tester.pumpAndSettle();
            expect(
              find.text(
                mobile
                    ? 'MOBILE · 800 × 1000 px · 4:5'
                    : 'WEB · 1600 × 600 px · 8:3',
              ),
              findsOneWidget,
            );
            final hint = switch (language) {
              'en' => mobile ? 'top corners' : 'edges',
              'es' => mobile ? 'esquinas superiores' : 'bordes',
              _ => mobile ? 'cantos superiores' : 'bordas',
            };
            expect(find.textContaining(hint), findsOneWidget);
            expect(tester.takeException(), isNull);
          }
        }
      });
    }
  }

  test('Outros cards do PDV mantêm a apresentação original', () {
    expect(
      AdminVisualAssetSlotPanel.fromJson({
        'slot': 'PDV_SELECAO_MOBILE_PRODUTO',
      }).isFrontDeskImage,
      isFalse,
    );
  });
}
