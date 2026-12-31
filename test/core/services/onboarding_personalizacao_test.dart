import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sixpos/core/services/auth_service.dart';
import 'package:sixpos/core/services/onboarding_inicial_service.dart';
import 'package:sixpos/data/models/pdv_selecao_assets.dart';

class _Auth extends Fake implements AuthService {
  @override
  Future<String?> getAccessToken() async => 'token';
  @override
  Future<String?> getEmpresaId() async => 'empresa';
}

void main() {
  test('preferências são autenticadas e vinculadas à empresa ativa', () async {
    final client = MockClient((request) async {
      expect(request.method, 'PUT');
      expect(request.url.path, endsWith('/onboarding-inicial/funcionalidades'));
      expect(request.headers['idUnicoDaEmpresa'], 'empresa');
      expect(request.headers['Authorization'], 'Bearer token');
      expect(jsonDecode(request.body), {
        'ocultos': ['VENDA'],
      });
      return http.Response('{"ocultos":["VENDA"],"sugestoes":[]}', 200);
    });
    final service = OnboardingInicialService(
      authService: _Auth(),
      client: client,
    );
    addTearDown(service.dispose);
    final result = await service.extra(
      'empresa',
      'funcionalidades',
      body: {
        'ocultos': ['VENDA'],
      },
    );
    expect(result['ocultos'], ['VENDA']);
  });

  test('troca de empresa bloqueia requisição antes de enviar', () async {
    final client = MockClient((request) async {
      fail('requisição não deve ser enviada');
    });
    final service = OnboardingInicialService(
      authService: _Auth(),
      client: client,
    );
    addTearDown(service.dispose);
    await expectLater(
      service.extra('outra', 'funcionalidades'),
      throwsA(isA<OnboardingInicialException>()),
    );
  });

  test('imagens aceitam somente chaves conhecidas e URLs seguras', () {
    final images = pdvSelecaoUrls(
      {
        'LANGUAGE': 'https://assets.example.test/language.webp',
        'BUSINESS': 'javascript:alert(1)',
        'SUCCESS': 'https://user:password@assets.example.test/image.webp',
        'UNKNOWN': 'https://assets.example.test/unknown.webp',
      },
      keys: ['LANGUAGE', 'BUSINESS', 'SUCCESS'],
    );
    expect(images, {'LANGUAGE': 'https://assets.example.test/language.webp'});
  });
}
