import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sixpos/domain/models/aparencia_models.dart';
import 'package:sixpos/design_system/helpers/six_theme_resolver.dart';
import 'package:sixpos/domain/services/regionalizacao/regionalizacao_service.dart';
import 'package:sixpos/presentation/components/web/appearance_palette_preview.dart';
import 'package:sixpos/presentation/components/web/appearance_palette_editor.dart';
import 'package:sixpos/providers/locale_settings_provider.dart';

class _UnusedService extends Fake implements RegionalizacaoService {}

void main() {
  testWidgets(
    'A secondary swatch recolors only the supporting sample buttons',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(1200, 1000);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      var palette = PaletaSistema.defaultPalette();
      await tester.pumpWidget(
        ChangeNotifierProvider(
          create:
              (_) => LocaleSettingsProvider(
                regionalizacaoService: _UnusedService(),
              ),
          child: MaterialApp(
            home: Scaffold(
              body: StatefulBuilder(
                builder:
                    (context, update) => Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          width: 260,
                          child: AppearancePaletteEditor(
                            palette: palette,
                            onChanged: (value) => update(() => palette = value),
                          ),
                        ),
                        Expanded(
                          child: AppearancePalettePreview(
                            palette: palette,
                            companyName: 'Michelli',
                          ),
                        ),
                      ],
                    ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      Color fill(String label) =>
          tester
              .widget<Material>(
                find
                    .ancestor(
                      of: find.text(label),
                      matching: find.byType(Material),
                    )
                    .first,
              )
              .color!;
      final primary = fill('Add entry');
      final secondary = fill('Prepare closing');
      await tester.tap(find.text('Secondary'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Green'));
      await tester.pumpAndSettle();
      expect(palette.secundaria, const Color(0xFF0FA958));
      expect(fill('Add entry'), primary);
      expect(fill('Prepare closing'), isNot(secondary));
      expect(fill('Refresh'), fill('Prepare closing'));
      expect(fill('Refresh').a, 1);
      expect(tester.takeException(), isNull);
    },
  );

  for (final width in [360.0, 1100.0]) {
    testWidgets('Preview switches scene and theme locally at width $width', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = Size(width, 1100);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final originalMode = SixThemeResolver().tema;
      await tester.pumpWidget(
        ChangeNotifierProvider(
          create:
              (_) => LocaleSettingsProvider(
                regionalizacaoService: _UnusedService(),
              ),
          child: MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: AppearancePalettePreview(
                  companyName: 'Michelli',
                  palette: PaletaSistema.defaultPalette(),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('Michelli'), findsOneWidget);
      expect(find.text('Add entry'), findsOneWidget);
      final primary = find.byIcon(Icons.add_rounded);
      final initial = Theme.of(tester.element(primary)).brightness;
      await tester.tap(find.text('Dark'));
      await tester.pumpAndSettle();
      expect(initial, Brightness.light);
      expect(Theme.of(tester.element(primary)).brightness, Brightness.dark);
      expect(SixThemeResolver().tema, originalMode);
      await tester.tap(find.widgetWithText(TextButton, 'Stock'));
      await tester.pumpAndSettle();
      expect(find.text('Products below minimum stock'), findsOneWidget);
      await tester.tap(find.widgetWithText(TextButton, 'Service calls'));
      await tester.pumpAndSettle();
      expect(find.text('New service order'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
