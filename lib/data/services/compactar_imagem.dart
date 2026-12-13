import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;

Future<Uint8List> compactarImagem(Uint8List bytes, int limite) async {
  final codec = await ui.instantiateImageCodec(bytes);
  try {
    final frame = await codec.getNextFrame();
    final image = frame.image;
    try {
      final pixels = await image.toByteData(
        format: ui.ImageByteFormat.rawStraightRgba,
      );
      if (pixels == null) throw const FormatException('Imagem ilegível');
      final dados = await compute(_compactar, (
        image.width,
        image.height,
        Uint8List.sublistView(pixels),
        limite,
      ));
      return dados;
    } finally {
      image.dispose();
    }
  } finally {
    codec.dispose();
  }
}

Uint8List _compactar((int, int, Uint8List, int) entrada) {
  final (largura, altura, pixels, limite) = entrada;
  var imagem = img.Image.fromBytes(
    width: largura,
    height: altura,
    bytes: pixels.buffer,
    bytesOffset: pixels.offsetInBytes,
    numChannels: 4,
  );
  for (final qualidade in [92, 82, 72]) {
    final bytes = img.encodeJpg(imagem, quality: qualidade);
    if (bytes.length <= limite) return bytes;
  }
  while (imagem.width > 1 || imagem.height > 1) {
    imagem = img.copyResize(
      imagem,
      width: math.max(1, imagem.width * 4 ~/ 5),
      height: math.max(1, imagem.height * 4 ~/ 5),
      interpolation: img.Interpolation.average,
    );
    final bytes = img.encodeJpg(imagem, quality: 82);
    if (bytes.length <= limite) return bytes;
  }
  throw const FormatException('Falha ao compactar imagem');
}
