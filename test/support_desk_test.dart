import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sixpos/core/services/auth_service.dart';
import 'package:sixpos/core/services/notificacao_service.dart';
import 'package:sixpos/data/models/chat_suporte_models.dart';
import 'package:sixpos/data/models/support_metrics.dart';
import 'package:sixpos/data/services/chat_suporte/chat_suporte_api_client.dart';
import 'package:sixpos/providers/chat_suporte_provider.dart';
import 'package:sixpos/presentation/components/support_atoms.dart';
import 'package:sixpos/presentation/screens/support_desk_mobile.dart';
import 'package:sixpos/presentation/screens/support_desk_web.dart';
import 'package:sixpos/l10n/interface_messages.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'paginacao inclui as conversas seguintes e tolera servidor antigo',
    () async {
      for (final antigo in [true, false]) {
        var calls = 0;
        final api = ChatSuporteApiClient(
          httpClient: MockClient((request) async {
            calls++;
            final next = request.url.queryParameters['pagina'] == '1';
            return http.Response(
              jsonEncode(
                next && !antigo
                    ? [
                      {'id': 'last'},
                    ]
                    : List.generate(300, (i) => {'id': '$i'}),
              ),
              200,
            );
          }),
        );
        expect((await api.listarConversas()).length, antigo ? 300 : 301);
        expect(calls, 2);
      }
    },
  );
  setUp(() => SharedPreferences.setMockInitialValues({'accessToken': 'abc'}));
  test(
    'restaura push SUPER sem comércio sem habilitar outras contas',
    () async {
      for (final role in ['SUPER_USER', 'ADMIN']) {
        final data = base64Url.encode(
          utf8.encode(
            jsonEncode({
              'sub': 'u',
              'realm_access': {
                'roles': [role],
              },
            }),
          ),
        );
        SharedPreferences.setMockInitialValues({'accessToken': 'a.$data.b'});
        await AuthService().restoreNotificationInbox();
        final inbox = NotificacaoService().inbox;
        if (role == 'ADMIN') {
          expect(inbox, isNull);
        } else {
          expect(inbox?.acceptsPush({'notificationRecipient': 'u'}), isTrue);
          expect(
            inbox?.belongsToAccount({'notificationRecipient': 'x'}),
            isFalse,
          );
        }
      }
    },
  );
  test('transferência não envia comércio do cliente', () async {
    final api = ChatSuporteApiClient(
      httpClient: MockClient((req) async {
        expect(req.headers.containsKey('idUnicoDaEmpresa'), isFalse);
        expect(jsonDecode(req.body), {
          'origem': 'A',
          'destino': 'B',
          'nota': 'teste',
        });
        return http.Response('{}', 200);
      }),
    );
    await api.transferir(
      ChatSuporteConversaModel.fromJson({
        'id': 'x',
        'idSuperResponsavel': 'A',
        'idUnicoDaEmpresa': 'outra',
      }),
      'B',
      'teste',
    );
  });
  test('prioridade independe de mensagens recentes e leitura', () {
    final items =
        [null, 2, 1]
            .map(
              (x) => ChatSuporteConversaModel.fromJson({
                'id': '$x',
                if (x != null) 'esperaDesde': '2026-01-0${x}T12:00:00Z',
              }),
            )
            .toList()
          ..sort(ChatSuporteProvider.prioridade);
    expect(items.map((e) => e.id), ['1', '2', 'null']);
  });
  test('compara períodos sem transformar respostas ausentes em zero', () {
    final metrics = SupportMetrics(
      [
        {
          'inicio': '2026-01-15T12:00:00Z',
          'fim': '2026-01-15T12:10:00Z',
          'nota': 4,
        },
        {'fim': '2026-01-05T12:10:00Z'},
      ],
      DateTime.utc(2026, 1, 16),
      7,
      'en',
    );
    expect(metrics.previous.length, 1);
    final summary = SupportMetrics.summary(metrics.current, 'en');
    expect(summary['duration'], '10 min');
    expect(summary['wait'], '—');
  });
  test('catálogos equivalentes', () {
    Set<String> keys(String code) =>
        interfaceMessages[code]!.keys
            .where((k) => k.startsWith('supportDesk.'))
            .toSet();
    expect(keys('pt').length, greaterThan(45));
    for (final code in ['en', 'es']) {
      expect(keys(code), keys('pt'));
    }
  });
  for (final theme in [ThemeData.light(), ThemeData.dark()]) {
    for (final mobile in [true, false]) {
      testWidgets('Painel mobile=$mobile ${theme.brightness}', (tester) async {
        tester.view.physicalSize = Size(mobile ? 375 : 1280, 820);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final api = ChatSuporteApiClient(
          httpClient: MockClient(
            (req) async => http.Response(
              req.url.path.endsWith('equipe')
                  ? '{"gestor":true,"equipe":[]}'
                  : '[]',
              200,
            ),
          ),
        );
        final chat = ChatSuporteProvider(ehSuper: true, apiClient: api)
          ..idioma('en');
        addTearDown(chat.dispose);
        await tester.pumpWidget(
          MaterialApp(
            theme: theme,
            home: Scaffold(
              body: Builder(
                builder:
                    (context) => Column(
                      children: [
                        const SupportAvatar(null, 'Ana Silva'),
                        const SupportCopy('hello'),
                        TextButton(
                          onPressed:
                              () =>
                                  mobile
                                      ? openMobileDesk(context, chat)
                                      : openWebDesk(context, chat),
                          child: const Text('open'),
                        ),
                      ],
                    ),
              ),
            ),
          ),
        );
        expect(find.text('AS'), findsOneWidget);
        await tester.tap(find.text('open'));
        await tester.pumpAndSettle();
        expect(find.text('Support metrics'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  }
}
