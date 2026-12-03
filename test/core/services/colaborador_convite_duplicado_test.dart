import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sixpos/core/services/auth_service.dart';
import 'package:sixpos/core/services/colaborador_convite_web_service.dart';
import 'package:sixpos/data/models/colaborador_convite_model.dart';

class _Sessao extends Fake implements AuthService {
  @override
  Future<String?> getAccessToken() async => 'token';
  @override
  Future<String?> getEmpresaId() async => 'loja';
}

void main() {
  for (final caso
      in {
        'CONVITE_JA_PENDENTE': 'alreadyPending',
        'COLABORADOR_JA_VINCULADO': 'alreadyLinked',
        'Conflict': 'duplicateInvite',
      }.entries) {
    test('criação de convite trata conflito ${caso.key}', () async {
      final service = ColaboradorConviteWebService(
        authService: _Sessao(),
        client: MockClient((request) async {
          expect(request.headers['idUnicoDaEmpresa'], 'loja');
          return http.Response('{"message":"${caso.key}"}', 409);
        }),
      );
      await expectLater(
        service.criarConvite(
          const ColaboradorConviteRequest(
            nome: 'Colaborador',
            email: 'teste@example.com',
            celular: '',
            permissoes: [],
          ),
        ),
        throwsA(
          isA<ConviteException>().having((e) => e.key, 'key', caso.value),
        ),
      );
    });
  }
}
