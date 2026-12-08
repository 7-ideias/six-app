import 'package:flutter_test/flutter_test.dart';
import 'package:sixpos/core/utils/numero_publico.dart';
import 'package:sixpos/data/models/atendimento_tecnico_models.dart';

void main() {
  const interno = 'AT-536f04ac4003453fa80b3a51d3393e1f';
  const numero = '1796742338546';

  test('o atendimento e a consulta pública exibem o mesmo número', () {
    final dados = {'numero': interno, 'numeroCurto': int.parse(numero)};
    expect(AtendimentoTecnicoModel.fromJson(dados).numero, numero);
    expect(AtendimentoTecnicoStatusPublicoModel.fromJson(dados).numero, numero);
    expect(
      AtendimentoTecnicoModel.fromJson({'numero': interno}).referencia,
      isEmpty,
    );
    expect(numeroPublico(null, numero), numero);
  });

  test('descrição legada usa o número público disponível', () {
    expect(
      descricaoSemHashAssistencia('Atendimento técnico $interno', numero),
      'Atendimento técnico $numero',
    );
    expect(
      descricaoSemHashAssistencia('Atendimento técnico $interno'),
      'Atendimento técnico',
    );
    expect(descricaoSemHashAssistencia('Troca de tela'), 'Troca de tela');
  });
}
