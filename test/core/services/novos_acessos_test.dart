import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sixpos/core/services/auth_service.dart';
import 'package:sixpos/core/services/notificacao_service.dart';
import 'package:sixpos/core/services/novos_acessos_service.dart';
import 'package:sixpos/presentation/components/novo_acesso.dart';

import 'package:sixpos/presentation/navigation/web_sidebar_navigation.dart';
import 'package:sixpos/presentation/navigation/web_navigation_registry.dart';

class _Auth extends Fake implements AuthService {
  @override
  Future<String?> getAccessToken() async => 'token-de-teste';
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await NotificacaoService().selectInbox('pessoa', 'loja');
  });
  for (final brightness in Brightness.values) {
    testWidgets('cada agenda mantém seu selo até a abertura em ${brightness.name}', (tester) async {
      final pendentes = {'AGENDA_PESSOAL': 'p', 'FINANCEIRO_EMPRESA': 'e'};
      final service = NovosAcessosService(
        auth: _Auth(),
        client: MockClient((request) async {
          if (request.method == 'POST') {
            final query = request.url.queryParameters;
            expect(query['evento'], pendentes[query['codigo']]);
            pendentes.remove(query['codigo']);
            return http.Response('', 204);
          }
          return http.Response(jsonEncode(pendentes), 200);
        }),
      );
      await service.atualizar();
      Future<void> render(String? espaco) async {
        await tester.pumpWidget(ChangeNotifierProvider.value(
          value: service,
          child: MaterialApp(
            theme: ThemeData(brightness: brightness),
            home: Scaffold(body: Builder(builder: (context) {
              if (espaco != null) registrarEspacoFinanceiroVisivel(context, espaco);
              return const Column(children: [
                NovoAcesso(PermissaoColaborador.agendaPessoal, child: Text('Pessoal')),
                NovoAcesso(PermissaoColaborador.financeiroEmpresa, child: Text('Empresa')),
              ]);
            })),
          ),
        ));
        await tester.pumpAndSettle();
      }

      await render(null);
      expect(find.text('New'), findsNWidgets(2));
      await render('PESSOAL');
      expect(find.text('New'), findsOneWidget);
      expect(pendentes, {'FINANCEIRO_EMPRESA': 'e'});
      await render('EMPRESA');
      expect(find.text('New'), findsNothing);
      expect(pendentes, isEmpty);
    });

    testWidgets('menu sinaliza edição de fornecedor em ${brightness.name}', (
      tester,
    ) async {
      final service = NovosAcessosService(
        auth: _Auth(),
        client: MockClient(
          (_) async => http.Response(
            jsonEncode({PermissaoColaborador.fornecedoresEdit.codigo: 'nova'}),
            200,
          ),
        ),
      );
      await service.atualizar();
      final people =
          WebNavigationRegistry.findActiveById(WebNavigationIds.people)!;
      Future<void> render({required bool open, bool wide = true}) async {
        await tester.pumpWidget(
          ChangeNotifierProvider.value(
            value: service,
            child: MaterialApp(
              theme: ThemeData(brightness: brightness),
              home: Scaffold(
                body: SizedBox(
                  width: wide ? 248 : 72,
                  child: WebSidebarNavigation(
                    items: [people],
                    activeDestination: null,
                    expanded: wide,
                    expandedGroupIds: {if (open) people.id},
                    appVersion: '1',
                    onToggleGroup: (_) {},
                    onDestinationSelected: (_) {},
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
      }

      await render(open: false);
      expect(find.widgetWithText(Wrap, 'New'), findsOneWidget);
      await render(open: true);
      final selo = find.widgetWithText(Wrap, 'New');
      expect(selo, findsOneWidget);
      expect(
        find.descendant(
          of: selo,
          matching: find.textContaining(
            RegExp('Suppliers|Fornecedores', caseSensitive: false),
          ),
        ),
        findsOneWidget,
      );
      await render(open: false, wide: false);
      expect(find.byType(Badge), findsOneWidget);
      expect(
        service.evento(PermissaoColaborador.fornecedoresEdit.codigo),
        'nova',
      );
    });
    testWidgets('selo no CTA correto e descoberta em tema ${brightness.name}', (
      tester,
    ) async {
      final codigo = PermissaoColaborador.produtos.codigo;
      final requests = <http.Request>[];
      var descoberto = false;
      final service = NovosAcessosService(
        auth: _Auth(),
        client: MockClient((request) async {
          requests.add(request);
          if (request.method == 'POST') {
            descoberto = true;
            return http.Response('', 204);
          }
          return http.Response(
            jsonEncode(descoberto ? {} : {codigo: 'concessao'}),
            200,
          );
        }),
      );
      await service.atualizar();
      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: service,
          child: MaterialApp(
            theme: ThemeData(brightness: brightness),
            home: const Scaffold(
              body: Column(
                children: [
                  NovoAcesso(
                    PermissaoColaborador.produtos,
                    child: Text('Produto'),
                  ),
                  NovoAcesso(
                    PermissaoColaborador.servicos,
                    child: Text('Serviço'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      expect(find.text('New'), findsOneWidget);
      expect(
        find.descendant(
          of: find.widgetWithText(NovoAcesso, 'Serviço'),
          matching: find.text('New'),
        ),
        findsNothing,
      );
      NotificacaoService().marcarTodasComoLidas();
      await tester.pump();
      expect(find.text('New'), findsOneWidget);
      await service.descobrir(codigo, 'concessao-antiga');
      expect(requests.length, 1);
      await service.descobrir(codigo, 'concessao');
      await tester.pump();
      expect(find.text('New'), findsNothing);
      expect(requests.last.headers['idUnicoDaEmpresa'], 'loja');
      expect(
        requests.firstWhere((r) => r.method == 'POST').url.queryParameters,
        {'codigo': codigo, 'evento': 'concessao'},
      );
    });
  }
}
