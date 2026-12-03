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
