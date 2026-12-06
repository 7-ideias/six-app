class CodigoProduto {
  static const limite = 64;

  static bool excedeLimite(String? valor, {String? original}) {
    final codigo = valor?.trim() ?? '';
    return codigo != original?.trim() && codigo.runes.length > limite;
  }
}
