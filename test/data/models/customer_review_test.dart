import 'package:flutter_test/flutter_test.dart';
import 'package:sixpos/data/models/permissao_colaborador.dart';

void main() {
  const request = PermissaoColaborador.solicitarRevisao;
  const approve = PermissaoColaborador.aprovarRevisao;
  test('Revisões começam desligadas e são independentes da edição', () {
    for (final selection in <Set<PermissaoColaborador>>[
      {},
      {request},
      {approve},
      {request, approve},
    ]) {
      final auth = <String, dynamic>{};
      expect(
        PermissaoColaborador.ler(auth).intersection({request, approve}),
        isEmpty,
      );
      PermissaoColaborador.aplicar(auth, selection);
      final saved = PermissaoColaborador.ler(auth);
      expect(saved.intersection({request, approve}), selection);
      expect(saved.contains(PermissaoColaborador.clientes), isFalse);
    }
  });
}
