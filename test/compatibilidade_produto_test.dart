import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:sixpos/data/models/produto_model.dart';

void main() {
  test(
    'compatibilidade local e global preserva IDs no rascunho e na edição',
    () {
      final detalhes = ProdutoDetalhesModel.fromJson({
        'compatibilidades': [
          {'id': 'a', 'fabricante': 'Marca A', 'modelo': 'M1', 'global': true},
          {'id': 'b', 'fabricante': 'Marca B', 'modelo': 'M1', 'global': false},
        ],
      });
      final restaurado = ProdutoDetalhesModel.fromJson(
        jsonDecode(jsonEncode(detalhes.toJson())),
      );
      expect(restaurado.compatibilidades.map((m) => m.id), ['a', 'b']);
      expect(restaurado.compatibilidades.first.global, isTrue);
      expect(restaurado.compatibilidades.last.global, isFalse);
      expect(ProdutoDetalhesModel.fromJson({}).compatibilidades, isEmpty);
    },
  );
}
