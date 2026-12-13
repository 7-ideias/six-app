import 'dart:math';
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';
import 'package:sixpos/presentation/utils/atendimento_tecnico_foto_payload.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'Compacta PNG grande para caberem dez fotos e atualiza a prévia',
    () async {
      final random = Random(7);
      final dados = Uint8List.fromList(
        List.generate(800 * 600 * 3, (_) => random.nextInt(256)),
      );
      final bytes = img.encodePng(
        img.Image.fromBytes(
          width: 800,
          height: 600,
          bytes: dados.buffer,
          numChannels: 3,
        ),
      );
      expect(bytes.length, greaterThan(1000000));
      final foto = await AtendimentoTecnicoFotoPayload.fromXFile(
        XFile.fromData(bytes, path: 'teste.png', name: 'teste.png'),
      );
      expect(foto.tamanhoBytes, lessThanOrEqualTo(800000));
      expect(foto.mimeType, 'image/jpeg');
      expect(foto.nomeArquivo, 'teste.jpg');
      final previa = AtendimentoTecnicoFotoPayload.previewBytes(foto);
      expect(previa.length, foto.tamanhoBytes);
      expect(img.decodeJpg(previa)?.width, 800);
    },
  );
}
