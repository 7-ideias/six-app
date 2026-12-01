import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sixpos/presentation/components/web/settings_page_storage.dart';

void main() {
  testWidgets('reabre contato e restaura a expansão sem corromper a rolagem', (tester) async {
    final bucket = PageStorageBucket();
    final sectionBucket = PageStorageBucket();
    final phone = TextEditingController();
    addTearDown(phone.dispose);
    Widget page() => MaterialApp(
      home: Scaffold(
        body: PageStorage(
          bucket: bucket,
          child: SingleChildScrollView(
            key: const PageStorageKey('settings-geral'),
            child: PageStorage(
              bucket: sectionBucket,
              child: ExpansionTile(
                key: const PageStorageKey('settings-contact'),
                title: const Text('Contato'),
                children: [
                  SettingsPageStorage(child: Column(children: [
                    TextField(controller: phone),
                    const TextField(),
                  ])),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpWidget(page());
    await tester.tap(find.text('Contato'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, '12345678');
    await tester.tap(find.text('Contato'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Contato'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('12345678'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(page());
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsNWidgets(2));
    expect(tester.takeException(), isNull);
  });
}
