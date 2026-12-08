import 'package:flutter_test/flutter_test.dart';
import 'package:sixpos/data/models/permissao_colaborador.dart';

void main() {
  String traduzir(String key) => {
    'web.navigation.operations.technicalService': 'Assistência técnica',
    'staff.groups.atendimento': 'Atendimento',
  }[key] ?? key;

  test('busca por tipo ou grupo e restaura todas ao limpar', () {
    expect(PermissaoColaborador.filtrar(' assistencia TEC ', traduzir),
        [PermissaoColaborador.assistencia]);
    expect(PermissaoColaborador.filtrar('Atendimento', traduzir),
        PermissaoColaborador.values.where((p) => p.grupo == GrupoPermissao.atendimento));
    expect(PermissaoColaborador.filtrar('inexistente', traduzir), isEmpty);
    expect(PermissaoColaborador.filtrar('', traduzir), PermissaoColaborador.values);
  });
}
