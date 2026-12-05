import 'package:flutter_test/flutter_test.dart';
import 'package:sixpos/data/models/produto_imagem_model.dart';
import 'package:sixpos/presentation/components/produto_web_image.dart';

void main() {
  final remota = ProdutoImagemModel(
    origem: 'SUGESTAO',
    url: 'https://example.org/produto.png',
    urlMiniatura: 'https://example.org/miniatura.png',
  );
  final semFoto = ProdutoImagemModel(origem: 'UPLOAD');

  test(
    'usa a miniatura do cadastro mesmo quando o primeiro slot está vazio',
    () {
      final imagem = ProdutoWebImageResolver.imagemPrincipal([semFoto, remota]);
      expect(
        ProdutoWebImageResolver.resolve(imagem, preferThumbnail: true).url,
        remota.urlMiniatura,
      );
    },
  );

  test('prioriza a foto enviada pelo usuário como na seleção do catálogo', () {
    final upload = ProdutoImagemModel(
      origem: 'UPLOAD',
      imagemBase64: 'iVBORw0KGgo=',
    );
    expect(
      ProdutoWebImageResolver.imagemPrincipal([remota, upload]),
      same(upload),
    );
  });

  test('cadastro sem imagem usa o ícone do item', () {
    expect(ProdutoWebImageResolver.imagemPrincipal(null), isNull);
    expect(ProdutoWebImageResolver.imagemPrincipal([semFoto]), isNull);
  });
}
