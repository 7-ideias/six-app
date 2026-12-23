import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sixpos/data/models/admin_visual_assets_models.dart';
import 'package:sixpos/presentation/admin/visual_asset_search_web.dart';

void main() {
  for (final theme in Brightness.values) {
    testWidgets('Image filters, filenames and reset in $theme', (tester) async {
      final slots = [
        for (final platform in ['WEB', 'MOBILE'])
          AdminVisualAssetSlotPanel.fromJson({
            'slot': 'PDV_FRENTE_${platform}_NOVA_ASSISTENCIA',
            'plataforma': platform,
            'current': {
              'imageUrl': 'https://example.com/banner-$platform.webp?v=1',
            },
          }),
        AdminVisualAssetSlotPanel.fromJson({
          'slot': 'ATENDIMENTO_RESUMIDO',
          'plataforma': 'MOBILE',
        }),
      ];
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(brightness: theme),
          home: Scaffold(
            body: SizedBox(
              width: theme == Brightness.dark ? 340 : 800,
              child: VisualAssetSearchWeb(
                slots: slots,
                title:
                    (s) =>
                        s.isSharedImage
                            ? 'Cadastro resumido'
                            : 'Nova assistência',
                header: const Text('Header'),
                results:
                    (items) => Column(
                      children: [for (final item in items) Text(item.slot)],
                    ),
              ),
            ),
          ),
        ),
      );
      Future<void> tap(String label) async {
        await tester.tap(find.text(label));
        await tester.pumpAndSettle();
      }

      Future<void> search(String value) async {
        await tester.enterText(find.byType(TextField), value);
        await tester.pumpAndSettle();
      }

      expect(find.text('Header'), findsOneWidget);
      await tap('Mobile');
      expect(find.text('Header'), findsNothing);
      expect(find.text(slots[0].slot), findsNothing);
      expect(find.text(slots[1].slot), findsOneWidget);
      await tap('Web');
      expect(find.text(slots[2].slot), findsOneWidget);
      await search('assistencia CAIXA');
      expect(find.text('Header'), findsNothing);
      expect(find.text(slots[0].slot), findsOneWidget);
      expect(find.text(slots[2].slot), findsNothing);
      await search('banner-mobile.webp');
      await tap('Clear filters');
      expect(find.text('Header'), findsOneWidget);
      await search('banner-mobile.webp');
      expect(find.text(slots[0].slot), findsNothing);
      expect(find.text(slots[1].slot), findsOneWidget);
      await tester.tap(find.byIcon(Icons.close));
      await tester.pumpAndSettle();
      for (final slot in slots) {
        expect(find.text(slot.slot), findsOneWidget);
      }
    });
  }
}
