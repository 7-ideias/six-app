import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sixpos/core/services/billing_http_client.dart';
import 'package:sixpos/data/models/billing_access.dart';
import 'package:sixpos/data/models/colaborador_convite_model.dart';
import 'package:sixpos/data/services/billing_access_api.dart';
import 'package:sixpos/presentation/screens/billing_access_mobile_screen.dart';
import 'package:sixpos/presentation/screens/billing_access_web_page.dart';

class _Access extends Fake implements BillingAccessApi {
  _Access(this.reason);
  final String reason;
  bool allowed = false;

  @override
  Future<BillingAccess> load(String company, {bool admin = false}) async {
    final active = company == 'other' || allowed;
    return BillingAccess(
      companyId: company,
      status: active ? 'PAID' : 'PAYMENT_REQUIRED',
      allowed: active,
      manualRelease: false,
      version: 1,
      blockedReason: active ? null : reason,
    );
  }

  @override
  void close() {}
}

EmpresaVinculoWebModel member(String id, String name, String role) =>
    EmpresaVinculoWebModel(
      idUnicoDaEmpresa: id,
      nomeFantasia: name,
      papel: role,
      status: 'ATIVO',
      permissoes: const [],
    );

void main() {
  for (final web in [false, true]) {
    for (final reason in ['TRIAL_ENDED', 'PAYMENT_PENDING', 'CONTACT_ADMIN']) {
      testWidgets(
        '${web ? 'Web' : 'Mobile'} offers tenant-specific actions for $reason',
        (tester) async {
          if (!web) {
            tester.view.devicePixelRatio = 1;
            tester.view.physicalSize = const Size(390, 844);
            addTearDown(tester.view.resetPhysicalSize);
            addTearDown(tester.view.resetDevicePixelRatio);
          }
          final staff = reason == 'CONTACT_ADMIN';
          final access = _Access(reason);
          final links = [
            member(
              'current',
              'Oficina Central',
              staff ? 'COLABORADOR' : 'ADMINISTRADOR',
            ),
            member('other', 'Smart Reparos', 'ADMINISTRADOR'),
          ];
          String? switched;
          Future<void> select(String id, bool allowed) async {
            expect(allowed, isTrue);
            switched = id;
          }

          var restored = false;
          paymentRequiredCompany.value = 'current';
          addTearDown(() => paymentRequiredCompany.value = null);
          await tester.pumpWidget(
            MaterialApp(
              theme: web ? ThemeData.light() : ThemeData.dark(),
              home:
                  web
                      ? BillingAccessWebPage(
                        companyId: 'current',
                        accessApi: access,
                        memberships: () async => links,
                        onSwitch: select,
                        onRestored: () => restored = true,
                      )
                      : BillingAccessMobileScreen(
                        companyId: 'current',
                        accessApi: access,
                        memberships: () async => links,
                        onSwitch: select,
                        onRestored: () => restored = true,
                      ),
            ),
          );
          await tester.pump();
          await tester.pump();
          expect(find.text('Oficina Central'), findsOneWidget);
          expect(
            find.text('Resolve payment'),
            reason == 'PAYMENT_PENDING' ? findsOneWidget : findsNothing,
          );
          expect(
            find.text('Choose a plan'),
            reason == 'TRIAL_ENDED' ? findsOneWidget : findsNothing,
          );
          expect(
            find.text(
              'Contact the administrator of this business to restore access.',
            ),
            staff ? findsOneWidget : findsNothing,
          );
          await tester.tap(find.text('Switch business'));
          await tester.pumpAndSettle();
          expect(find.text('Administrator · Access available'), findsOneWidget);
          await tester.tap(find.text('Smart Reparos'));
          await tester.pumpAndSettle();
          if (web) {
            expect(switched, isNull);
            expect(find.text('Switch to Smart Reparos?'), findsOneWidget);
            await tester.tap(find.widgetWithText(FilledButton, 'Switch business'));
            await tester.pumpAndSettle();
          }
          expect(switched, 'other');
          await tester.tap(find.text('Back'));
          await tester.pumpAndSettle();
          await tester.tap(find.text('Check access'));
          await tester.pump();
          await tester.pump();
          expect(
            find.text('Access to this business is still suspended.'),
            findsOneWidget,
          );
          access.allowed = true;
          await tester.tap(find.text('Check access'));
          await tester.pump();
          expect(restored, isTrue);
          expect(paymentRequiredCompany.value, isNull);
        },
      );
    }
  }
}
