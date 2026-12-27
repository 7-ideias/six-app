import 'dart:async';

/// Invalida leituras sem armazenar dados pessoais no processo.
enum CadastroAlterado { cliente, colaborador, ambos }

class AlteracoesPessoas {
  static final _eventos =
      StreamController<({String empresa, CadastroAlterado tipo})>.broadcast();
  static Stream<({String empresa, CadastroAlterado tipo})> get eventos =>
      _eventos.stream;

  static void informar(String? empresa, CadastroAlterado tipo) {
    final id = empresa?.trim() ?? '';
    if (id.isNotEmpty) _eventos.add((empresa: id, tipo: tipo));
  }
}
