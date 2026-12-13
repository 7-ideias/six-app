import '../compactar_imagem.dart';
import 'package:flutter/foundation.dart';
import '../../models/chat_suporte_models.dart';

const limiteImagemChat = 5 * 1024 * 1024;

Future<ChatSuporteImagemUpload> prepararImagemChat(
  String nome,
  Uint8List bytes,
) async {
  final jpeg =
      bytes.length >= 3 &&
      bytes[0] == 255 &&
      bytes[1] == 216 &&
      bytes[2] == 255;
  final png =
      bytes.length >= 8 &&
      listEquals(bytes.sublist(0, 8), [137, 80, 78, 71, 13, 10, 26, 10]);
  final webp =
      bytes.length >= 12 &&
      String.fromCharCodes(bytes, 0, 4) == 'RIFF' &&
      String.fromCharCodes(bytes, 8, 12) == 'WEBP';
  if (bytes.length <= limiteImagemChat && (jpeg || png || webp)) {
    return ChatSuporteImagemUpload(nomeArquivo: nome, dados: bytes);
  }

  final dados = await compactarImagem(bytes, limiteImagemChat);
  final base = nome.replaceFirst(RegExp(r'\.[^.]*$'), '');
  return ChatSuporteImagemUpload(nomeArquivo: '$base.jpg', dados: dados);
}
