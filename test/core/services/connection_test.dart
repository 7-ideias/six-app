import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sixpos/core/config/app_config.dart';
import 'package:sixpos/core/services/connection_client.dart';
import 'package:sixpos/core/services/connection_monitor.dart';
import 'package:sixpos/presentation/components/connection_gate.dart';
import 'package:sixpos/presentation/components/web/web_connection_panel.dart';

import 'package:sixpos/presentation/components/mobile/mobile_realtime_status.dart';
import 'package:sixpos/presentation/components/web/web_realtime_status.dart';
import 'package:sixpos/l10n/six_i18n.dart';

void main() {
  test(
    'Suppress duplicate in-flight payments and leave financial queries alone',
    () async {
      final completed = Completer<http.Response>();
      var submissions = 0;
      final client = ConnectionClient(
        MockClient((request) async {
          if (request.url.path.endsWith('consultar')) {
            expect(request.headers['X-Six-Operation'], isNull);
            return http.Response('{}', 200);
          }
          submissions++;
          return completed.future;
        }),
        ConnectionMonitor(),
      );
      Future<http.Response> submit(String path) => client.post(
        Uri.parse('${AppConfig.baseUrl}/private/api/agenda-financeira/$path'),
        headers: {'Authorization': 'Bearer test', 'idUnicoDaEmpresa': 'shop'},
        body: '{}',
      );
      final first = submit('lancamentos/1/confirmar');
      await expectLater(
        submit('lancamentos/1/confirmar'),
        throwsA(isA<http.ClientException>()),
      );
      await submit('consultar');
      completed.complete(http.Response('{}', 200));
      expect((await first).statusCode, 200);
      expect(submissions, 1);
      client.close();
    },
  );
  tearDown(() => OperationCheck.queue.value = []);
  testWidgets('Socket loss keeps HTTP usable and recovers without blocking', (
    tester,
  ) async {
    final m = ConnectionMonitor(probe: () async => ProbeResult.ready)..start();
    m.socket(true);
    await tester.pump(const Duration(seconds: 20));
    m.socket(true);
    await tester.pump(const Duration(milliseconds: 9999));
    expect(m.state, LinkState.online);
    await tester.pump(const Duration(milliseconds: 1));
    expect(m.state, LinkState.limited);
    expect(m.paused, isFalse);
    m.socket(false);
    expect(m.state, LinkState.online);
    m.dispose();
  });
  testWidgets(
    'Recovery cancels the pending warning and resume preserves elapsed time',
    (tester) async {
      final m = ConnectionMonitor(
        probe: () async => ProbeResult.ready,
        now: tester.binding.clock.now,
      )..start();
      m.socket(true);
      await tester.pump(const Duration(seconds: 29));
      m.socket(false);
      await tester.pump(const Duration(seconds: 5));
      expect(m.state, LinkState.online);
      m.socket(true);
      await tester.pump(const Duration(seconds: 10));
      m.stop();
      await tester.pump(const Duration(seconds: 15));
      m.start();
      await tester.pump(const Duration(seconds: 4));
      expect(m.state, LinkState.online);
      await tester.pump(const Duration(seconds: 1));
      expect(m.state, LinkState.limited);
      m.dispose();
    },
  );
  for (final dark in [true, false]) {
    testWidgets('Only headers show sustained socket loss dark=$dark', (
      tester,
    ) async {
      final m = ConnectionMonitor(
        probe: () async => ProbeResult.ready,
        now: tester.binding.clock.now,
      );
      await tester.pumpWidget(
        MaterialApp(
          theme: dark ? ThemeData.dark() : ThemeData.light(),
          builder: (_, child) => ConnectionGate(monitor: m, child: child!),
          home: Scaffold(
            appBar: AppBar(
              actions: [
                WebRealtimeStatus(connected: false, monitor: m),
                MobileRealtimeStatus(monitor: m),
              ],
            ),
          ),
        ),
      );
      final context = tester.element(find.byType(Scaffold));
      final short = context.t('link.limitedShort');
      final icon = find.byIcon(Icons.sync_disabled_rounded);
      expect(find.byKey(const Key('web-header-backend-status')), findsNothing);
      m.socket(true);
      await tester.pump(const Duration(seconds: 29));
      expect(icon, findsNothing);
      expect(find.text(short), findsNothing);
      await tester.pump(const Duration(seconds: 1));
      await tester.pump();
      expect(find.text(short), findsOneWidget);
      expect(icon, findsOneWidget);
      expect(find.byTooltip(short), findsOneWidget);
      expect(find.text(context.t('link.limited')), findsNothing);
      expect(find.byKey(const ValueKey('connection-block')), findsNothing);
      m.socket(false);
      await tester.pump();
      expect(icon, findsNothing);
      expect(find.text(short), findsNothing);
      expect(find.text(context.t('link.restored')), findsNothing);
      await tester.pumpWidget(const SizedBox());
      m.dispose();
    });
  }
  test(
    'Single flight and isolated failure do not trigger reload loop',
    () async {
      var count = 0;
      final c = Completer<ProbeResult>();
      final m = ConnectionMonitor(
        probe: () {
          count++;
          return c.future;
        },
      )..start();
      m.suspect();
      m.check();
      c.complete(ProbeResult.ready);
      await Future<void>.delayed(Duration.zero);
      expect(count, 1);
      expect(m.recovered.value, 0);
      expect(m.state, LinkState.online);
      m.dispose();
    },
  );
  test(
    'Lost receipt response never replays a mutation or exposes URL',
    () async {
      var sent = 0;
      final client = ConnectionClient(
        MockClient((r) async {
          sent++;
          expect(r.headers['X-Six-Operation'], isNotEmpty);
          throw http.ClientException('Failed to fetch', r.url);
        }),
        ConnectionMonitor(),
      );
      await expectLater(
        client.post(
          Uri.parse('${AppConfig.baseUrl}/operacao/inserir'),
          headers: {'Authorization': 'Bearer test', 'idUnicoDaEmpresa': 'shop'},
        ),
        throwsA(
          predicate(
            (e) => e is http.ClientException && !e.toString().contains('http'),
          ),
        ),
      );
      expect(sent, 1);
      expect(OperationCheck.queue.value.length, 1);
      client.close();
    },
  );
  for (final dark in [true, false]) {
    testWidgets('Preserve input and block until ready dark=$dark', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(340, 600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      var result = ProbeResult.ready;
      final m = ConnectionMonitor(
        probe: () async => result,
        now: tester.binding.clock.now,
      );
      final controller = TextEditingController();
      await tester.pumpWidget(
        MaterialApp(
          theme: dark ? ThemeData.dark() : ThemeData.light(),
          builder:
              (context, child) => ConnectionGate(monitor: m, child: child!),
          home: Scaffold(body: TextField(controller: controller)),
        ),
      );
      await tester.enterText(find.byType(TextField), '123456');
      result = ProbeResult.unreachable;
      m.suspect();
      await tester.pump();
      expect(m.blocked, isFalse);
      await tester.pump(const Duration(seconds: 4));
      await tester.pump();
      expect(m.blocked, isTrue);
      expect(find.byKey(const ValueKey("connection-block")), findsOneWidget);
      expect(find.byType(TextField).hitTestable(), findsNothing);
      expect(find.byType(FilledButton), findsNothing);
      result = ProbeResult.unavailable;
      await tester.pump(const Duration(seconds: 11));
      await tester.pump();
      expect(m.state, LinkState.unavailable);
      result = ProbeResult.ready;
      expect(find.byType(FilledButton), findsNothing);
      await tester.pump(const Duration(seconds: 21));
      await tester.pumpAndSettle();
      expect(m.blocked, isFalse);
      expect(controller.text, '123456');
      expect(m.recovered.value, 1);
      await tester.pumpWidget(const SizedBox());
      controller.dispose();
      m.dispose();
    });
    testWidgets('Web panel handles narrow windows dark=$dark', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: dark ? ThemeData.dark() : ThemeData.light(),
          home: Center(
            child: SizedBox(
              width: 320,
              height: 280,
              child: WebConnectionPanel(
                title: 'Connection lost',
                message: 'Reconnecting automatically.',
                icon: Icons.cloud_off,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Reconnecting automatically.'), findsOneWidget);
      expect(find.byType(FilledButton), findsNothing);
    });
  }
}
