import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../l10n/six_i18n.dart';
import 'codigo_produto.dart';
import 'entrada_pessoa.dart';

/// As chaves são as mesmas do rascunho Web e Mobile.
/// Os limites fiscais incluem pontuação (ex.: 1234.56.78 e 12.345.67).
enum EntradaProduto {
  nome(150),
  sku(CodigoProduto.limite, integral: true),
  codigo(14, integral: true),
  modelo(100),
  grupo(80),
  marca(70),
  fabricante(100),
  descricao(5000),
  garantia(120, etapa: 1),
  quantidade(18, etapa: 1, integral: true),
  minVenda(18, etapa: 2, integral: true),
  ncm(10, etapa: 3, integral: true),
  cest(9, etapa: 3, integral: true),
  cfop(5, etapa: 3, integral: true),
  origem(1, etapa: 3, integral: true),
  icms(3, etapa: 3, integral: true),
  csosn(3, etapa: 3, integral: true),
  pis(2, etapa: 3, integral: true),
  cofins(2, etapa: 3, integral: true),
  categoria(80),
  taxa(10, integral: true),
  moeda(14, etapa: 1, integral: true);

  const EntradaProduto(this.limite, {this.etapa = 0, this.integral = false});

  final int limite;
  final int etapa;
  final bool integral;

  static EntradaProduto daChave(String chave) => switch (chave) {
    'min' || 'max' => quantidade,
    'preco' || 'custo' || 'comissao' => moeda,
    _ => values.byName(chave),
  };

  static EntradaProduto doCampo(
    Map<String, TextEditingController> campos,
    TextEditingController controller,
  ) => daChave(campos.entries.firstWhere((e) => e.value == controller).key);

  static ({EntradaProduto regra, int total, int etapa, bool completo})? excesso(
    Map<String, TextEditingController> campos, {
    required bool servico,
  }) {
    for (final campo in campos.entries) {
      final chave = campo.key;
      if (chave == 'unidade' || (servico && chave == 'codigo')) continue;
      final regra = daChave(chave);
      final total = regra.contar(campo.value.text);
      if (total <= regra.limite) continue;
      final etapa = chave == 'comissao' ? 2 : regra.etapa;
      return (
        regra: regra,
        total: total,
        etapa: etapa,
        completo: etapa >= 2 || const {'descricao', 'marca', 'fabricante'}.contains(chave),
      );
    }
    return null;
  }

  int contar(String texto) => switch (this) {
    EntradaProduto.sku => texto.runes.length, // Mesmo contrato do CodigoProduto no servidor.
    EntradaProduto.moeda => texto.replaceAll(RegExp('[^0-9]'), '').length,
    _ => texto.characters.length,
  };

  InputCounterWidgetBuilder contador(TextEditingController controller) {
    if (this != sku && this != moeda) return EntradaPessoa.contador;
    return (context, {required currentLength, required maxLength, required isFocused}) =>
        EntradaPessoa.contador(context, currentLength: contar(controller.text),
            maxLength: limite, isFocused: isFocused);
  }

  String? erro(BuildContext context, String texto) {
    final excesso = contar(texto) - limite;
    return excesso <= 0 ? null : context.t('people.counter.excess')
        .replaceAll('{n}', excesso.toString());
  }

  void avisar(BuildContext context, int total) {
    final mensagem = context.t('people.counter.excess')
        .replaceAll('{n}', (total - limite).toString());
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text('$total/$limite · $mensagem')));
  }

  // Nunca cortar identificadores ou números, mesmo ao colar no meio do valor.
  TextInputFormatter filtro(BuildContext context) =>
      TextInputFormatter.withFunction((anterior, novo) {
        final total = contar(novo.text);
        if (total <= limite || total < contar(anterior.text)) return novo;
        avisar(context, total);
        return anterior;
      });
}
