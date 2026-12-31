import 'dart:convert';
import 'dart:math';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:sixpos/data/models/produto_imagem_model.dart';
import 'package:sixpos/presentation/components/ajuste_foto_produto.dart';

void main() {
  test('referência privada substitui o arquivo bruto no catálogo', () {
    final foto = ProdutoImagemModel(
      origem: 'UPLOAD',
      originalId: 'ref',
      originalBase64: 'privado',
      imagemBase64: 'foto',
    );
    expect(foto.toJson().containsKey('originalBase64'), isFalse);
    expect(
      ProdutoImagemModel.fromJson(foto.toJson()).copyWith().originalId,
      'ref',
    );
  });
  test('editor remoto só aceita o host de fotos da integração', () {
    bool aceita(String url) =>
        ajustavel(ProdutoImagemModel(origem: 'SUGESTAO', url: url));
    expect(aceita('https://images.pexels.com/photos/1/a.jpeg'), isTrue);
    expect(aceita('https://example.org/foto'), isFalse);
    expect(aceita('http://images.pexels.com/foto'), isFalse);
  });

  test('prévia complexa preserva transparência e respeita o limite em bytes', () {
    final imagem = img.Image(width: 1280, height: 1280, numChannels: 4);
    final aleatorio = Random(13);
    for (final pixel in imagem) {
      pixel.r = aleatorio.nextInt(256);
      pixel.g = aleatorio.nextInt(256);
      pixel.b = aleatorio.nextInt(256);
      pixel.a = aleatorio.nextInt(256);
    }
    final original = img.encodePng(imagem);
    final previa = previaProduto(original);
    final resultado = img.decodePng(previa)!;
    expect(previa.length, lessThanOrEqualTo(limitePreviaProdutoBytes));
    expect(resultado.hasAlpha, isTrue);
    expect(img.decodePng(original)!.width, 1280);
    final recorte = recortarProduto((bytes: original, x: 0, y: 0, zoom: 1, voltas: 0));
    expect(recorte.length, lessThanOrEqualTo(limitePreviaProdutoBytes));
    expect(img.decodePng(recorte)!.hasAlpha, isTrue);
  });

  final imagem = img.Image(width: 8, height: 4);
  for (final pixel in imagem) {
    pixel.r = pixel.x * 10;
    pixel.g = pixel.y * 10;
  }
  final bytes = img.encodePng(imagem);
  test('enquadramento recorta a direita e aplica zoom sem alterar a fonte', () {
    final corte = recortarProduto((
      bytes: bytes,
      x: 1,
      y: 0,
      zoom: 2,
      voltas: 0,
    ));
    final foto = img.decodePng(corte)!;
    expect(foto.width, 2);
    expect(foto.height, 2);
    expect(foto.getPixel(0, 0).r, 60);
    expect(img.decodePng(bytes)!.width, 8);
  });
  test('giro precede enquadramento e o original sobrevive ao rascunho', () {
    final corte = recortarProduto((
      bytes: bytes,
      x: 0,
      y: 0,
      zoom: 1,
      voltas: 1,
    ));
    expect(img.decodePng(corte)!.getPixel(0, 0).g, 30);
    final foto = ProdutoImagemModel(
      origem: 'UPLOAD',
      imagemBase64: base64Encode(corte),
      originalBase64: base64Encode(bytes),
    );
    final salvo = ProdutoImagemModel.fromJson(foto.toJson()).copyWith(id: 'id');
    expect(base64Decode(salvo.originalBase64!), bytes);
    expect(base64Decode(salvo.imagemBase64!), corte);
  });
}
