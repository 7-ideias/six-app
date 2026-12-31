import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sixpos/core/services/admin_portal_service.dart';
import 'package:sixpos/presentation/components/directory_detail_fields.dart';
import 'package:sixpos/presentation/components/mobile/admin_account_card.dart';
import 'package:sixpos/presentation/controllers/sixo_user_detail.dart';
import 'package:sixpos/presentation/screens/usuario_sixo_detalhe_mobile_screen.dart';
import 'package:sixpos/presentation/screens/usuario_sixo_detalhe_web_page.dart';
import 'package:sixpos/providers/colaborador_autorizacoes_provider.dart';
import 'package:sixpos/providers/locale_settings_provider.dart';

class _Access extends ColaboradorAutorizacoesProvider {
  _Access(this.allowed);
  bool allowed;

  @override
  bool get ehSuperUsuario => allowed;

  void revoke() {
    allowed = false;
    notifyListeners();
  }
}

class _Locale extends ChangeNotifier implements LocaleSettingsProvider {
  @override
  String get timeZone => 'UTC';
  @override
  String formatInteger(num value) => value.toString();
  @override
  String formatDate(DateTime value) => value.toIso8601String().split('T').first;
  @override
  String formatTime(DateTime value) => '${value.hour}h';
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

AdminUsuarioEmpresaAtiva _row({bool paid = false, bool admin = true}) =>
    AdminUsuarioEmpresaAtiva.fromJson({
      'idUnicoDoUsuario': 'person-1',
      'email': 'list@example.test',
      'celular': '+55 0000',
      'ultimoLoginEm': '2026-01-05T11:30:00Z',
      'contas': {
        'colaboradores': 3,
        'admins': [
          if (admin) ...[
            {'id': 'north', 'nome': 'Norte', 'pago': true},
            {'id': 'south', 'nome': 'Sul', 'pago': paid, 'manual': true},
          ],
        ],
      },
    });

AdminUsuarioDetalhe _detail({String id = 'person-1', bool done = false}) =>
    AdminUsuarioDetalhe.fromJson({
      'idUnicoDoUsuario': id,
      'fezOnboardingInicial': done,
      'dadosPessoais': {
        'nome': 'Ana',
        'email': 'contact@example.test',
        'celular': ' ',
      },
      'empresas': [
        {'idUnicoDaEmpresa': 'south', 'nomeFantasia': 'Sul'},
        {'idUnicoDaEmpresa': 'north', 'nomeFantasia': 'Norte'},
      ],
    });

class _Portal extends Fake implements AdminPortalService {
  int queries = 0;
  int refreshes = 0;
  Completer<AdminUsuarioDetalhe>? pending;
  Completer<AdminUsuarioDetalhe>? saving;
  final changes = <(String, bool)>[];

  @override
  Future<AdminUsuarioDetalhe> buscarUsuarioSixo(String idUsuario) async {
    queries++;
    return pending == null ? _detail(id: idUsuario) : pending!.future;
  }

  @override
  Future<List<AdminUsuarioEmpresaAtiva>> listarUsuariosSixo() async {
    refreshes++;
    return [_row(paid: true)];
  }

  @override
  Future<AdminUsuarioDetalhe> atualizarOnboardingInicial({
    required String idUsuario,
    required bool fezOnboardingInicial,
  }) async {
    changes.add((idUsuario, fezOnboardingInicial));
    return saving == null
        ? _detail(id: idUsuario, done: fezOnboardingInicial)
        : saving!.future;
  }
}

Future<void> _pump(
  WidgetTester tester,
  bool mobile,
  _Portal service,
  _Access access, {
  bool dark = false,
  bool admin = true,
  String language = 'pt',
  bool compact = false,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = Size(
    mobile ? (compact ? 320 : 390) : (compact ? 760 : 1440),
    compact ? 820 : 2500,
  );
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(access.dispose);
  final user = _row(admin: admin);
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<ColaboradorAutorizacoesProvider>.value(
          value: access,
        ),
        ChangeNotifierProvider<LocaleSettingsProvider>(
          create: (_) => _Locale(),
        ),
      ],
      child: MaterialApp(
        locale: Locale(language),
        supportedLocales: [Locale(language)],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        theme: dark ? ThemeData.dark() : ThemeData.light(),
        builder:
            (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                disableAnimations: true,
                textScaler: TextScaler.linear(compact ? 1.5 : 1),
              ),
              child: child!,
            ),
        home:
            mobile
                ? UsuarioSixoDetalheMobileScreen(
                  usuario: user,
                  service: service,
                )
                : Scaffold(
                  body: UsuarioSixoDetalheWebPage(
                    usuario: user,
                    service: service,
                    onBack: () {},
                    onChanged: (_) {},
                  ),
                ),
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
}

void main() {
  test('atualizar contas preserva o vínculo e recalcula o resumo', () async {
    final service = _Portal();
    final model = SixoUserDetail(_row(), service);
    addTearDown(model.dispose);
    await model.load(refresh: false);
    expect(model.email, 'contact@example.test');
    expect(model.phone, '+55 0000');
    expect(model.counts, {'admins': 2, 'staff': 3, 'paid': 1, 'unpaid': 1});
    await model.refreshAccounts();
    expect(model.counts, {'admins': 2, 'staff': 3, 'paid': 2, 'unpaid': 0});
    expect(service.queries, 1);
    expect(service.refreshes, 1);
    await model.changeOnboarding(true);
    expect(model.detail!.fezOnboardingInicial, isTrue);
    expect(service.changes, [('person-1', true)]);
  });

  test('resposta de outro usuário não é exibida', () async {
    final service = _Portal()..pending = Completer<AdminUsuarioDetalhe>();
    final model = SixoUserDetail(_row(), service);
    addTearDown(model.dispose);
    final loading = model.load(refresh: false);
    service.pending!.complete(_detail(id: 'other'));
    await loading;
    expect(model.failed, isTrue);
    expect(model.detail, isNull);
  });

  test('não confirma onboarding depois de perder o acesso', () async {
    final service = _Portal()..saving = Completer<AdminUsuarioDetalhe>();
    final model = SixoUserDetail(_row(), service);
    await model.load(refresh: false);
    final saving = model.changeOnboarding(true);
    model.dispose();
    service.saving!.complete(_detail(done: true));
    await expectLater(saving, throwsStateError);
  });

  for (final mobile in [true, false]) {
    final platform = mobile ? 'mobile' : 'web';
    testWidgets('$platform exige SUPER e não consulta dados sem acesso', (
      tester,
    ) async {
      final service = _Portal();
      await _pump(tester, mobile, service, _Access(false));
      expect(find.text('Acesso exclusivo para SUPER'), findsOneWidget);
      expect(service.queries, 0);
      expect(find.byType(DirectoryCopyButton), findsNothing);
    });
    testWidgets('$platform descarta resposta após perda de permissão', (
      tester,
    ) async {
      final access = _Access(true);
      final service = _Portal()..pending = Completer<AdminUsuarioDetalhe>();
      await _pump(tester, mobile, service, access);
      expect(find.byType(DirectoryCount), findsNothing);
      access.revoke();
      await tester.pump();
      service.pending!.complete(_detail());
      await tester.pump();
      expect(find.text('Acesso exclusivo para SUPER'), findsOneWidget);
      expect(find.text('Ana'), findsNothing);
      expect(tester.takeException(), isNull);
    });
    for (final dark in [false, true]) {
      testWidgets(
        '$platform mantém as ações e copia os dados corretos, escuro=$dark',
        (tester) async {
          final service = _Portal();
          final clipboard = <String>[];
          tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
            SystemChannels.platform,
            (call) async {
              if (call.method == 'Clipboard.setData') {
                clipboard.add(call.arguments['text'] as String);
              }
              return null;
            },
          );
          addTearDown(
            () => tester.binding.defaultBinaryMessenger
                .setMockMethodCallHandler(SystemChannels.platform, null),
          );
          await _pump(tester, mobile, service, _Access(true), dark: dark);
          expect(service.queries, 1);
          expect(service.refreshes, 0);
          for (final label in [
            'ADMIN',
            'Contas ADMIN · 2',
            'Colaborador · 3',
            'Plano pago · 1',
            'Plano não pago · 1',
            'Comércios administrados · 2',
            'Marcar como concluído',
            'Reenviar resumo financeiro',
            'Resetar senha padrão',
            'Assinatura e acesso · Sul',
            'Ver armazenamento · Norte',
          ]) {
            expect(find.text(label), findsOneWidget, reason: label);
          }
          expect(
            find.ancestor(
              of: find.text('Enviar recuperação'),
              matching: find.byWidgetPredicate(
                (widget) => widget is OutlinedButton,
              ),
            ),
            findsOneWidget,
          );
          expect(find.textContaining('Última entrada'), findsOneWidget);
          expect(find.byType(Switch), findsNWidgets(2));
          if (mobile) {
            expect(find.byType(AdminAccountCard), findsNWidgets(2));
            await tester.tap(find.text('Comparar comércios'));
            await tester.pumpAndSettle();
            expect(find.byType(DataTable), findsOneWidget);
            expect(find.byType(AdminAccountCard), findsNWidgets(2));
          }
          for (final field in ['id', 'email', 'phone']) {
            await tester.tap(find.byKey(ValueKey('directory-copy-$field')));
            await tester.pump();
          }
          expect(clipboard, ['person-1', 'contact@example.test', '+55 0000']);
          expect(tester.takeException(), isNull);
        },
      );
    }
    testWidgets(
      '$platform abre a segunda empresa por ID e atualiza ao retornar',
      (tester) async {
        SharedPreferences.setMockInitialValues({'accessToken': 'test'});
        final service = _Portal();
        final calls = <(String, String?)>[];
        await http.runWithClient(
          () async {
            await _pump(tester, mobile, service, _Access(true));
            for (final action in ['billing', 'storage']) {
              final button = find.byKey(
                ValueKey('admin-account-$action-south'),
              );
              await tester.ensureVisible(button);
              await tester.pumpAndSettle();
              await tester.tap(button);
              await tester.pumpAndSettle();
              await tester.binding.handlePopRoute();
              await tester.pumpAndSettle();
            }
            expect(calls, [
              ('/private/api/admin/assinatura/south/acesso', 'south'),
              ('/private/api/admin/armazenamento/south', 'south'),
            ]);
            expect(service.refreshes, 2);
            expect(find.text('Plano pago · 2'), findsOneWidget);
            expect(tester.takeException(), isNull);
          },
          () => MockClient((request) async {
            calls.add((request.url.path, request.headers['idUnicoDaEmpresa']));
            return http.Response('{}', 403);
          }),
        );
      },
    );
    for (final locale in ['en', 'es']) {
      testWidgets('$platform $locale com fonte ampliada e sem lojas ADMIN', (
        tester,
      ) async {
        await _pump(
          tester,
          mobile,
          _Portal(),
          _Access(true),
          admin: false,
          compact: true,
          language: locale,
        );
        expect(
          find.text(locale == 'en' ? 'Non-admin' : 'No ADMIN'),
          findsOneWidget,
        );
        expect(find.byKey(const ValueKey('directory-compare')), findsNothing);
        expect(find.byType(Switch), findsNothing);
        expect(tester.takeException(), isNull);
      });
    }
  }
}
