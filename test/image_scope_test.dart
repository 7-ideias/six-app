import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sixpos/core/config/app_config.dart';
import 'package:sixpos/core/services/billing_http_client.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sixpos/presentation/images/image_actions.dart';
import 'package:sixpos/presentation/images/image_center.dart';
import 'package:sixpos/presentation/images/image_plan_fields.dart';
import 'package:sixpos/presentation/images/image_workspace.dart';
import 'package:sixpos/core/services/commerce_images_service.dart';

void main() {
  testWidgets(
    'global panel without an administered company keeps the gallery but hides company edits',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: ImageScopeDialog(company: false, gallery: true)),
        ),
      );
      expect(find.byIcon(Icons.storefront_outlined), findsNothing);
      expect(find.byIcon(Icons.public), findsOneWidget);
      expect(find.byIcon(Icons.photo_library_outlined), findsOneWidget);
    },
  );

  testWidgets('SUPER workspace never sends a user to subscription checkout', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ChangeNotifierProvider(
            create:
                (_) => ImageWorkspace('en', superUser: true)
                  ..failure = ImageFailure.fromResponse(
                    http.Response('{"code":"IMAGE_PLAN_REQUIRED"}', 403),
                  ),
            child: const ImageStatus(),
          ),
        ),
      ),
    );
    expect(find.textContaining('paid plan'), findsNothing);
    expect(tester.widget<ListTile>(find.byType(ListTile)).onTap, isNull);
  });

  test('a local workspace never infers global permission from a plan', () {
    final w = ImageWorkspace('en');
    addTearDown(w.dispose);
    w.data = {
      'plans': [],
      'state': {'superEditor': 'someone'},
    };
    expect(w.canPublishGlobal, isFalse);
    w.data['canPublishGlobal'] = true;
    expect(w.canPublishGlobal, isTrue);
    expect(w.superUser, isFalse);
  });
  test('rule binds to the saved plan and rejects invalid limits', () {
    final rule = ImagePlanDraft();
    expect(rule.payload('new'), {
      'id': 'new',
      'enabled': false,
      'history': 10,
      'days': 90,
    });
    rule.load({'id': 'other', 'enabled': true, 'history': 50, 'days': 365});
    expect(rule.changed, isFalse);
    expect(rule.payload('pro')['id'], 'pro');
    for (final h in [0, 51, null]) {
      rule.history = h;
      expect(() => rule.payload('pro'), throwsA(isA<ImageFailure>()));
    }
    rule.history = 1;
    for (final d in [0, 366, null]) {
      rule.days = d;
      expect(rule.valid, isFalse);
    }
  });
  for (final dark in [false, true]) {
    testWidgets('scope is explicit and can be cancelled dark=$dark', (
      tester,
    ) async {
      tester.view.physicalSize =
          dark ? const Size(360, 740) : const Size(1200, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      ImageScope? selected;
      await tester.pumpWidget(
        MaterialApp(
          theme: dark ? ThemeData.dark() : ThemeData.light(),
          home: Scaffold(
            body: Builder(
              builder:
                  (context) => TextButton(
                    onPressed: () async {
                      selected = await imageDialog<ImageScope>(
                        context,
                        (_) => const ImageScopeDialog(
                          company: true,
                          gallery: false,
                        ),
                      );
                    },
                    child: const Text('Open'),
                  ),
            ),
          ),
        ),
      );
      for (final item in [Icons.public, Icons.storefront_outlined, null]) {
        await tester.tap(find.text('Open'));
        await tester.pumpAndSettle();
        expect(find.byIcon(Icons.photo_library_outlined), findsNothing);
        await tester.tap(
          item == null ? find.text('Cancel') : find.byIcon(item),
        );
        await tester.pumpAndSettle();
        expect(
          selected,
          item == null
              ? null
              : item == Icons.public
              ? ImageScope.global
              : ImageScope.company,
        );
      }
      expect(tester.takeException(), isNull);
    });
    testWidgets('plan editor validates numeric fields dark=$dark', (
      tester,
    ) async {
      final draft = ImagePlanDraft();
      await tester.pumpWidget(
        MaterialApp(
          theme: dark ? ThemeData.dark() : ThemeData.light(),
          home: Scaffold(
            body: SingleChildScrollView(
              child: ImagePlanFields(planId: null, draft: draft),
            ),
          ),
        ),
      );
      await tester.tap(find.byType(SwitchListTile));
      await tester.pumpAndSettle();
      expect(draft.changed, isTrue);
      expect(draft.enabled, isTrue);
      await tester.enterText(
        find.byKey(const ValueKey('plan-image-true')),
        '51',
      );
      await tester.pump();
      expect(draft.valid, isFalse);
      await tester.enterText(
        find.byKey(const ValueKey('plan-image-true')),
        '20',
      );
      await tester.pump();
      expect(draft.valid, isTrue);
      expect(tester.takeException(), isNull);
    });
  }

  for (final scenario in [
    (status: 403, body: '{"code":"IMAGE_PLAN_REQUIRED"}', offer: true),
    (status: 403, body: '{"code":"PERMISSAO_NEGADA"}', offer: false),
    (status: 403, body: 'Forbidden', offer: false),
    (status: 402, body: '{"code":"PAYMENT_REQUIRED"}', offer: false),
  ]) {
    testWidgets(
      'image access and company billing stay separate ${scenario.body}',
      (tester) async {
        final previous = billingCompanyResolver;
        billingCompanyResolver = () async => 'test-shop';
        final client = BillingHttpClient(
          MockClient(
            (_) async => http.Response(scenario.body, scenario.status),
          ),
        );
        addTearDown(() {
          client.close();
          billingCompanyResolver = previous;
          paymentRequiredCompany.value = null;
        });
        final response = await client.get(
          Uri.parse('${AppConfig.baseUrl}/private/api/commerce-images'),
          headers: {'Authorization': 'Bearer test'},
        );
        expect(
          paymentRequiredCompany.value,
          scenario.status == 402 ? 'test-shop' : null,
        );
        final w = ImageWorkspace('en')
          ..api = CommerceImagesService('test-shop', 'en');
        addTearDown(w.dispose);
        await w.run((_) async => throw ImageFailure.fromResponse(response));
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: ChangeNotifierProvider.value(
                value: w,
                child: const ImageStatus(),
              ),
            ),
          ),
        );
        expect(
          tester.widget<ListTile>(find.byType(ListTile)).onTap != null,
          scenario.offer,
        );
        expect(
          find.textContaining('paid plan'),
          scenario.offer ? findsOneWidget : findsNothing,
        );
      },
    );
  }
}
