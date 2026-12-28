import 'package:flutter_test/flutter_test.dart';
import 'package:sixpos/core/utils/entrada_pessoa.dart';
import 'package:sixpos/data/models/onboarding_inicial_model.dart';

void main() {
  test('valida grafemas, espaços e limites inclusive para cadastro legado', () {
    for (final entrada in [
      null,
      '',
      '  ',
      ' A ',
      '12345678901',
      'Jo\não',
      'Jo😀',
      'A\u0301',
      '\u200bA',
      '1️⃣a',
    ]) {
      expect(NomeDeGuerra.valido(entrada), isFalse, reason: entrada);
    }
    for (final entrada in [
      '李明',
      '  João\u00a0  Paulo ',
      'A\u0301123456789',
      'Técnico 01',
    ]) {
      expect(NomeDeGuerra.valido(entrada), isTrue, reason: entrada);
    }
    expect(NomeDeGuerra.normalizar(' João  Paulo '), 'João Paulo');
  });

  test('correção de legado dispensa as etapas da empresa e sinaliza a API', () {
    final estado = OnboardingInicialModel.fromJson({
      'fezOnboardingInicial': true,
      'podeConfigurarEmpresa': true,
      'nomeDeGuerra': 'Nome muito longo',
      'corrigirNomeDeGuerra': true,
    });
    expect(estado.configurarEmpresa, isFalse);
    expect(estado.nomeDeGuerra, 'Nome muito longo');
    final json =
        ConcluirOnboardingInicialRequest(
          idiomaPreferencial: 'pt-BR',
          nomeUsuario: 'Ana Maria Silva',
          nomeDeGuerra: 'Ana',
          nomeEmpresa: 'Loja',
          realizaVendas: true,
          prestaServicosTecnicos: false,
          corrigirNomeDeGuerra: estado.corrigirNomeDeGuerra,
        ).toJson();
    expect(json['corrigirNomeDeGuerra'], isTrue);
    expect(json['nomeUsuario'], 'Ana Maria Silva');
    expect(json['nomeDeGuerra'], 'Ana');
  });
}
