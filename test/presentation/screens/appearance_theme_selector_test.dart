import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sixpos/domain/models/aparencia_models.dart';
import 'package:sixpos/presentation/components/web/appearance_theme_selector.dart';
import 'package:sixpos/providers/theme_provider.dart';

void main() {
  for (final brightness in Brightness.values) {
    testWidgets('tema automático legado em $brightness e troca pelo avatar', (tester) async {
      final provider = ThemeProvider(
        enableLocalPersistence: false,
        initialTheme: TemaSistema.automatico,
      );
      addTearDown(provider.dispose);
      var edicoes = 0;
      await tester.pumpWidget(ChangeNotifierProvider.value(
        value: provider,
        child: MaterialApp(
          home: Scaffold(
            body: MediaQuery(
              data: MediaQueryData(platformBrightness: brightness),
              child: AppearanceThemeSelector(onEdited: () => edicoes++),
            ),
          ),
        ),
      ));

      SegmentedButton<TemaSistema> seletor() => tester.widget(
        find.byType(SegmentedButton<TemaSistema>),
      );
      expect(seletor().segments.map((segment) => segment.value), [
        TemaSistema.claro,
        TemaSistema.escuro,
      ]);
      expect(seletor().selected, {
        brightness == Brightness.dark ? TemaSistema.escuro : TemaSistema.claro,
      });
      expect(provider.themeMode, ThemeMode.system);

      await provider.toggleTheme(false);
      await tester.pumpAndSettle();
      expect(seletor().selected, {TemaSistema.claro});
      expect(edicoes, 0);

      await tester.tap(find.byIcon(Icons.dark_mode_outlined));
      await tester.pumpAndSettle();
      expect(seletor().selected, {TemaSistema.escuro});
      expect(provider.themeMode, ThemeMode.dark);
      expect(edicoes, 1);
    });
  }
}
