import 'package:flutter/widgets.dart';
import '../../data/models/agenda_financeira_detalhe_valores.dart';

/// Mantém a última leitura separada do que o usuário digitou no formulário.
class NomesLancamento {
  String? _contato;
  String? _responsavel;

  void registrar(String contato, String responsavel) {
    _contato = contato;
    _responsavel = responsavel;
  }

  void atualizar(
    Map<String, dynamic> detalhe, {
    required String? idContato,
    required TextEditingController contato,
    required TextEditingController responsavel,
  }) {
    final pessoa = detalhe['contato'];
    final nome = AgendaFinanceiraDetalheValores.nome(pessoa);
    if (pessoa is Map &&
        pessoa['tipo'] == 'CLIENTE' &&
        idContato != null &&
        idContato.trim().isNotEmpty &&
        pessoa['id']?.toString() == idContato &&
        nome != null &&
        contato.text == _contato &&
        nome != _contato) {
      _contato = nome;
      contato.text = nome;
    }
    final atual = AgendaFinanceiraDetalheValores.nome(detalhe['responsavel']);
    if (atual != null &&
        responsavel.text == _responsavel &&
        atual != _responsavel) {
      _responsavel = atual;
      responsavel.text = atual;
    }
  }
}
