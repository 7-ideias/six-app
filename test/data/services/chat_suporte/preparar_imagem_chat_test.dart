import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:sixpos/data/services/chat_suporte/preparar_imagem_chat.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('preserva bytes e nome do PNG que já cabe', () async {
    final png = img.encodePng(img.Image(width: 12, height: 20));
    final anexo = await prepararImagemChat('print.png', png);
    expect(anexo.dados, same(png));
    expect(anexo.nomeArquivo, 'print.png');
  });

  test('compacta um print longo acima do limite mantendo a resolução', () async {
    final png = img.encodePng(img.Image(width: 800, height: 2400), level: 0);
    expect(png.length, greaterThan(limiteImagemChat));
    final anexo = await prepararImagemChat('print.png', Uint8List.fromList(png));
    expect(anexo.nomeArquivo, 'print.jpg');
    expect(anexo.dados.length, lessThanOrEqualTo(limiteImagemChat));
    final imagem = img.decodeJpg(anexo.dados)!;
    expect([imagem.width, imagem.height], [800, 2400]);
  });
}
