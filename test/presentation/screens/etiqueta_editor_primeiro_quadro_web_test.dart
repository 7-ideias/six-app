import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sixpos/providers/empresa_provider.dart';
import 'package:sixpos/providers/locale_settings_provider.dart';
import 'package:sixpos/presentation/screens/etiqueta_editor_web_page.dart';

import 'package:sixpos/domain/services/regionalizacao/regionalizacao_service.dart';

class _Regionalizacao extends Fake implements RegionalizacaoService {}

void main() {
  testWidgets('editor pronto no primeiro quadro e Esc com foco no campo', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1500, 960);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    var closed = false;
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: EmpresaProvider()),
          ChangeNotifierProvider.value(
            value: LocaleSettingsProvider(
              regionalizacaoService: _Regionalizacao(),
            ),
          ),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: EtiquetaEditorWebPage(
              onClose: () => closed = true,
              onSave: (m) async => m,
            ),
          ),
        ),
      ),
    );
    expect(find.byType(TextField), findsWidgets);
    await tester.tap(find.byType(TextField).first);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pump();
    expect(closed, isTrue);
  });
}
