import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sixpos/presentation/components/customer_invite_qr.dart';
import 'package:sixpos/presentation/screens/cliente_auto_cadastro_link_section.dart';
import 'package:sixpos/presentation/screens/customer_invite_mobile.dart';

void main() {
  for (final brightness in Brightness.values) {
    testWidgets('Web invitation and manual route $brightness', (tester) async {
      String? choice;
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(brightness: brightness),
          home: Builder(
            builder:
                (context) => Scaffold(
                  body: TextButton(
                    onPressed: () async {
                      choice = await showCustomerJourney(context);
                    },
                    child: const Text('Open'),
                  ),
                ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Register now'));
      await tester.pumpAndSettle();
      expect(choice, 'manual');
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Self-registration'));
      await tester.pumpAndSettle();
      for (final label in [
        'WhatsApp',
        'Copy link',
        'Show QR code',
        'More options',
      ]) {
        expect(find.text(label), findsOneWidget);
      }
      expect(find.text('Generate link'), findsNothing);
      expect(tester.takeException(), isNull);
    });
    testWidgets('Mobile invitation $brightness', (tester) async {
      tester.view.physicalSize = const Size(320, 580);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(brightness: brightness),
          home: const Scaffold(body: CustomerInviteMobile()),
        ),
      );
      for (final label in [
        'WhatsApp',
        'Copy link',
        'Show QR code',
        'More options',
      ]) {
        expect(find.text(label), findsOneWidget);
      }
      expect(tester.takeException(), isNull);
    });
  }
  test('QR matrix reflects the full invitation', () {
    const link =
        'https://sixoapp.com/cliente/auto-cadastro?token=example&idUnicoDaEmpresa=company';
    final image = CustomerInviteQr(link).image;
    final other = CustomerInviteQr('${link}2').image;
    expect(image.moduleCount, greaterThan(21));
    expect(
      [for (int i = 0; i < image.moduleCount; i++) image.isDark(i, 15)],
      isNot([for (int i = 0; i < other.moduleCount; i++) other.isDark(i, 15)]),
    );
  });
}
