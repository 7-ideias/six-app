import 'package:flutter_test/flutter_test.dart';
import 'package:sixpos/data/models/onboarding_inicial_model.dart';
import 'package:sixpos/data/models/perfil_negocio_model.dart';

void main() {
  test('cliente antigo permanece no fluxo legado', () {
    final model = OnboardingInicialModel.fromJson({
      'fezOnboardingInicial': false,
    });
    expect(model.novoFluxo, isFalse);
    expect(model.rascunho, isNull);
  });

  test('retoma rascunho com versão e etapa do servidor', () {
    final model = OnboardingInicialModel.fromJson({
      'novoFluxo': true,
      'rascunho': {'etapa': 'business', 'versao': 4, 'dados': {}},
    });
    expect(model.novoFluxo, isTrue);
    expect(model.rascunho!['etapa'], 'business');
    expect(model.rascunho!['versao'], 4);
  });

  test('perfil preserva especialidades por segmento', () {
    final perfil = PerfilNegocioModel(
      segmentoPrincipal: 'ELETRONICOS',
      atividades: ['VENDA_PRODUTOS'],
      objetivoPrincipal: 'GERAL',
      segmentos: const [
        SelecaoSegmentoModel(
          'ELETRONICOS',
          ['CELULARES', 'TV_AUDIO'],
          ['Consoles'],
        ),
        SelecaoSegmentoModel('INFORMATICA', ['IMPRESSORAS'], []),
      ],
    );
    final restored = PerfilNegocioModel.fromJson(perfil.toJson());
    expect(restored.segmentos!.length, 2);
    expect(restored.segmentos!.first.especialidades, ['CELULARES', 'TV_AUDIO']);
    expect(restored.segmentos!.first.personalizadas, ['Consoles']);
  });
}
