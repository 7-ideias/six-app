import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;

import '../../models/chat_suporte_models.dart';

const limiteImagemChat = 5 * 1024 * 1024;

Future<ChatSuporteImagemUpload> prepararImagemChat(
  String nome,
  Uint8List bytes,
) async {
  final jpeg = bytes.length >= 3 && bytes[0] == 255 && bytes[1] == 216 && bytes[2] == 255;
  final png = bytes.length >= 8 && listEquals(bytes.sublist(0, 8), [137, 80, 78, 71, 13, 10, 26, 10]);
  final webp = bytes.length >= 12 && String.fromCharCodes(bytes, 0, 4) == 'RIFF' &&
      String.fromCharCodes(bytes, 8, 12) == 'WEBP';
  if (bytes.length <= limiteImagemChat && (jpeg || png || webp)) {
    return ChatSuporteImagemUpload(nomeArquivo: nome, dados: bytes);
  }

  final codec = await ui.instantiateImageCodec(bytes);
  try {
    final frame = await codec.getNextFrame();
    final image = frame.image;
    try {
      final pixels = await image.toByteData(format: ui.ImageByteFormat.rawStraightRgba);
      if (pixels == null) throw const FormatException('Imagem ilegível');
      final dados = await compute(_compactar, (image.width, image.height, Uint8List.sublistView(pixels)));
      final base = nome.replaceFirst(RegExp(r'\.[^.]*$'), '');
      return ChatSuporteImagemUpload(nomeArquivo: '$base.jpg', dados: dados);
    } finally {
      image.dispose();
    }
  } finally {
    codec.dispose();
  }
}

Uint8List _compactar((int, int, Uint8List) entrada) {
  final (largura, altura, pixels) = entrada;
  var imagem = img.Image.fromBytes(width: largura, height: altura,
      bytes: pixels.buffer, bytesOffset: pixels.offsetInBytes, numChannels: 4);
  for (final qualidade in [92, 82, 72]) {
    final bytes = img.encodeJpg(imagem, quality: qualidade);
    if (bytes.length <= limiteImagemChat) return bytes;
  }
  while (imagem.width > 1 || imagem.height > 1) {
    imagem = img.copyResize(imagem,
        width: math.max(1, imagem.width * 4 ~/ 5),
        height: math.max(1, imagem.height * 4 ~/ 5),
        interpolation: img.Interpolation.average);
    final bytes = img.encodeJpg(imagem, quality: 82);
    if (bytes.length <= limiteImagemChat) return bytes;
  }
  throw const FormatException('Falha ao compactar imagem');
}
