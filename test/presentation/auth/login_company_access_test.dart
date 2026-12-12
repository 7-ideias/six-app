@TestOn('vm')
library;

import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sixpos/core/config/app_config.dart';
import 'package:sixpos/core/services/auth_service.dart';
import 'package:sixpos/core/services/billing_http_client.dart';
import 'package:sixpos/core/services/http_client_factory.dart';
import 'package:sixpos/domain/services/usuario/login_company_notice.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({
      'sixo.auth.refreshToken': 'test',
    });
    paymentRequiredCompany.value = null;
  });

  test(
    'an old implicit company is discarded and a confirmed one resumes',
    () async {
      final auth = AuthService();
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('idUnicoDaEmpresa', 'suspenso');
      paymentRequiredCompany.value = 'suspenso';
      await auth.prepareLoginCompany(newEntry: false);
      expect(await auth.getEmpresaId(), isNull);
      expect(paymentRequiredCompany.value, isNull);

      await auth.setEmpresaId('disponivel');
      await auth.prepareLoginCompany(newEntry: false);
      expect(await auth.getEmpresaId(), 'disponivel');
      await auth.prepareLoginCompany(newEntry: true);
      expect(await auth.getEmpresaId(), isNull);
    },
  );

  test(
    'login waits for the choice even when only the first ID is in the token response',
    () async {
      final auth = AuthService();
      final checkedCompanies = <String>[];
      final payload = base64Url.encode(
        utf8.encode(jsonEncode({'sub': 'user', 'exp': 4102444800})),
      );
      final token = 'header.$payload.signature';
      final mock = MockClient((request) async {
        final company = request.headers['idUnicoDaEmpresa'];
        switch (request.url.path) {
          case '/auth/mobile/login':
          case '/auth/mobile/refresh':
            return http.Response(
              jsonEncode({
                'accessToken': token,
                'idUnicoDaEmpresa': ['suspenso'],
              }),
              200,
            );
          case '/private/api/usuario/empresas-vinculos':
            expect(request.url.queryParameters['incluirLogos'], 'true');
            expect(company, isNull);
            return http.Response(
              jsonEncode([
                {
                  'idUnicoDaEmpresa': 'suspenso',
                  'nomeFantasia': 'A',
                  'papel': 'COLABORADOR',
                  'status': 'ATIVO',
                },
                {
                  'idUnicoDaEmpresa': 'disponivel',
                  'nomeFantasia': 'B',
                  'papel': 'ADMINISTRADOR',
                  'status': 'ATIVO',
                },
              ]),
              200,
            );
          case '/private/api/assinatura/acesso':
            checkedCompanies.add(company!);
            if (company == 'revogado') return http.Response('', 403);
            return http.Response(
              jsonEncode({
                'companyId': company,
                'allowed': company == 'disponivel',
                'status': company == 'disponivel' ? 'PAID' : 'BLOCKED',
                'version': 1,
              }),
              200,
            );
          case '/private/api/dados-empresa':
            expect(company, 'disponivel');
            return http.Response('{}', 200);
          case '/private/api/produto/lista':
            return http.Response('', 402);
          default:
            throw StateError('Unexpected request to ${request.url.path}');
        }
      });

      await http.runWithClient(() async {
        for (final selection in ['disponivel', 'suspenso']) {
          await auth.login('user', 'test');
          await auth.refreshToken();
          expect(await auth.getEmpresaId(), isNull);
          final choices = await loadLoginCompanyNotice();
          expect(choices.map((c) => c.idUnicoDaEmpresa), [
            'suspenso',
            'disponivel',
          ]);
          expect(checkedCompanies, isEmpty);
          // A stale request for the first company must not cover the chooser.
          final client = createHttpClient();
          await client.get(
            Uri.parse('${AppConfig.baseUrl}/private/api/produto/lista'),
            headers: {
              'Authorization': 'Bearer $token',
              'idUnicoDaEmpresa': 'suspenso',
            },
          );
          client.close();
          expect(paymentRequiredCompany.value, isNull);

          await selectLoginCompany(selection);
          await auth.refreshToken();
          expect(checkedCompanies, [selection]);
          expect(await auth.getEmpresaId(), selection);
          expect(
            paymentRequiredCompany.value,
            selection == 'suspenso' ? 'suspenso' : null,
          );
          checkedCompanies.clear();
        }
        await auth.setEmpresaId('disponivel');
        await expectLater(
          selectLoginCompany('revogado', switchingFrom: 'disponivel'),
          throwsException,
        );
        expect(await auth.getEmpresaId(), 'disponivel');
        expect(paymentRequiredCompany.value, isNull);
        await expectLater(
          selectLoginCompany('suspenso', switchingFrom: 'anterior'),
          throwsStateError,
        );
        expect(await auth.getEmpresaId(), 'disponivel');
        await selectLoginCompany('suspenso', switchingFrom: 'disponivel');
        expect(await auth.getEmpresaId(), 'suspenso');
        expect(paymentRequiredCompany.value, 'suspenso');
        await selectLoginCompany('disponivel', switchingFrom: 'suspenso');
        expect(await auth.getEmpresaId(), 'disponivel');
        expect(paymentRequiredCompany.value, isNull);
      }, () => mock);
    },
  );
}
