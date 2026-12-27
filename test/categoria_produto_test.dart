import 'package:flutter_test/flutter_test.dart';
import 'package:sixpos/data/models/categoria_catalogo_model.dart';

void main() {
  test('caminho e ficha herdam atributos apenas da mesma empresa', () {
    CategoriaCatalogoModel categoria(
      String id,
      String? pai,
      List<String> campos, {
      String loja = 'a',
    }) => CategoriaCatalogoModel.fromJson({
      'id': id,
      'nome': id,
      'categoriaPaiId': pai,
      'idUnicoDaEmpresa': loja,
      'camposTecnicos': campos,
    });
    final pai = categoria('Áudio', null, ['Marca', 'Cor']);
    final filha = categoria('Fones', 'Áudio', ['Cor', 'Conexão']);
    final outra = categoria('Áudio', null, ['Código privado'], loja: 'b');
    final lista = [pai, filha, outra];
    expect(filha.caminho(lista), 'Áudio › Fones');
    expect(filha.ficha(lista), ['Marca', 'Cor', 'Conexão']);
    expect(filha.caminho([outra]), 'Fones');
    expect(
      filha.caminho([filha, categoria('Áudio', 'Fones', [])]),
      'Áudio › Fones',
    );
  });
}
