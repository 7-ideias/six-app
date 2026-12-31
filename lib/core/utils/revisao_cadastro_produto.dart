import 'dart:convert';

/// Identifica seções modificadas sem retornar dados comerciais sensíveis.
Set<int> secoesAlteradasProduto(String inicial, String atual, {required bool fotosAlteradas}) {
  final antes = jsonDecode(inicial) as Map<String, dynamic>;
  final depois = jsonDecode(atual) as Map<String, dynamic>;
  final camposAntes = antes['campos'] as Map? ?? const {};
  final camposDepois = depois['campos'] as Map? ?? const {};
  final alteradas = <int>{if (fotosAlteradas) 2};
  const camposPorSecao = <int, List<String>>{
    0: ['nome', 'codigo', 'sku', 'modelo', 'grupo', 'unidade'],
    1: ['preco', 'custo', 'garantia'],
    3: ['min', 'max', 'quantidade', 'minVenda'],
    4: ['descricao', 'marca', 'fabricante'],
    5: ['ncm', 'cest', 'cfop', 'origem', 'icms', 'csosn', 'pis', 'cofins'],
    6: ['comissao'],
  };
  const dadosPorSecao = <int, List<String>>{
    0: ['tipo', 'categoria', 'unidade', 'composicao'],
    1: ['ativo', 'alterar', 'favorito', 'catalogo'],
    3: ['entrada', 'estoque', 'fracao', 'negativo'],
    4: ['modelos', 'grade', 'extras'],
    6: ['herdar', 'comissao'],
  };
  for (final entry in camposPorSecao.entries) {
    if (entry.value.any((k) => camposAntes[k] != camposDepois[k])) {
      alteradas.add(entry.key);
    }
  }
  for (final entry in dadosPorSecao.entries) {
    if (entry.value.any((k) => jsonEncode(antes[k]) != jsonEncode(depois[k]))) {
      alteradas.add(entry.key);
    }
  }
  return alteradas;
}
