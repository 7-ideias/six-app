import 'package:uuid/uuid.dart';
import '../../data/models/produto_model.dart';
import 'catalogo_comercial.dart';
import 'produto_cadastro_form_utils.dart';

class ComposicaoProduto {
  String tipo = 'SIMPLES';
  String entrega = 'LICENCA';
  final nomes = <String, String>{};
  final quantidades = <String, String>{};
  String busca = '';
  String montar = '1';
  String chave = const Uuid().v4();
  bool get simples => tipo == 'SIMPLES';
  bool get kit => tipo == 'MONTADO' || tipo == 'VIRTUAL';

  Map<String, dynamic> rascunho() => {
    'tipo': tipo,
    'entrega': entrega,
    'nomes': nomes,
    'quantidades': quantidades,
  };

  void recuperar(Map? dados) {
    entrega = dados?['entrega'] ?? 'LICENCA';
    tipo = dados?['tipo'] ?? 'SIMPLES';
    nomes
      ..clear()
      ..addAll(Map<String, String>.from(dados?['nomes'] ?? {}));
    quantidades
      ..clear()
      ..addAll(Map<String, String>.from(dados?['quantidades'] ?? {}));
    busca = '';
    chave = const Uuid().v4();
  }

  void editar(ProdutoDetalhesModel? d, ProdutoCadastroNumberFormat formato) {
    recuperar(null);
    entrega = d?.entregaDigital ?? 'LICENCA';
    tipo = d?.estrutura ?? 'SIMPLES';
    for (final item in d?.componentes ?? const <Map<String, dynamic>>[]) {
      final id = item['produto'].toString();
      nomes[id] = item['nome']?.toString() ?? id;
      quantidades[id] = numeroCatalogo(
        num.tryParse('${item["quantidade"]}'),
        formato,
      );
    }
  }

  List<Map<String, dynamic>> componentes(ProdutoCadastroNumberFormat formato) =>
      [
        if (kit)
          for (final e in quantidades.entries)
            {
              'produto': e.key,
              'quantidade': ProdutoCadastroFormUtils.parseDecimal(
                e.value,
                numberFormat: formato,
              ),
            },
      ];

  bool valido(ProdutoCadastroNumberFormat formato) =>
      !kit ||
      quantidades.isNotEmpty &&
          componentes(formato).every((c) {
            final q = c['quantidade'] as double;
            return q.isFinite && q > 0 && q <= 1000000;
          });
}
