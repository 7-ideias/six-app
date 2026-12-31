import 'package:uuid/uuid.dart';
import 'package:http/http.dart' as http;
import 'package:sixpos/core/services/produto_service.dart';
import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';
import 'package:sixpos/data/models/produto_imagem_model.dart';
import 'package:sixpos/l10n/six_i18n.dart';
import 'catalog_dialog.dart';

Future<List<ProdutoImagemModel>> adicionarFotos(
  ImagePicker picker,
  int vagas,
) async {
  if (vagas <= 0) return const [];
  final arquivos =
      vagas == 1
          ? [await picker.pickImage(source: ImageSource.gallery)]
          : await picker.pickMultiImage(limit: vagas);
  if (arquivos.length > vagas) throw const FormatException('photos.limit');
  final fotos = <ProdutoImagemModel>[];
  for (final arquivo in arquivos.whereType<XFile>()) {
    fotos.add(await prepararFotoProduto(arquivo));
  }
  return fotos;
}

const limitePreviaProdutoBytes = 900000;

/// Garante o limite da imagem derivada sem modificar o original privado.
/// Transparência nunca é convertida em JPEG.
Uint8List compactarPreviaProduto(
  img.Image imagem, {
  required bool preservarAlpha,
  bool preferirPng = false,
}) {
  var previa = imagem;
  while (true) {
    if (preservarAlpha || preferirPng) {
      final png = img.encodePng(previa);
      if (png.length <= limitePreviaProdutoBytes) return png;
    }
    if (!preservarAlpha) {
      for (final qualidade in [86, 72, 65]) {
        final jpg = img.encodeJpg(previa, quality: qualidade);
        if (jpg.length <= limitePreviaProdutoBytes) return jpg;
      }
    }
    if (previa.width == 1 && previa.height == 1) {
      throw const FormatException('photos.limit');
    }
    previa = img.copyResize(
      previa,
      width: math.max(1, previa.width * 4 ~/ 5),
      height: math.max(1, previa.height * 4 ~/ 5),
      interpolation: img.Interpolation.average,
    );
  }
}

Uint8List previaProduto(Uint8List bytes) {
  final imagem = img.decodeImage(bytes);
  if (imagem == null) throw const FormatException('photos.invalid');
  final original = img.bakeOrientation(imagem);
  final maior = math.max(original.width, original.height);
  final menor =
      maior <= 1280
          ? original
          : img.copyResize(
            original,
            width: original.width >= original.height ? 1280 : null,
            height: original.height > original.width ? 1280 : null,
          );
  // A prévia compartilhada não leva localização ou outros metadados do arquivo.
  final limpa = img.Image.fromBytes(
    width: menor.width,
    height: menor.height,
    bytes: menor.getBytes(order: img.ChannelOrder.rgba).buffer,
    numChannels: 4,
  );
  return compactarPreviaProduto(limpa, preservarAlpha: imagem.hasAlpha);
}

Future<ProdutoImagemModel> prepararFotoProduto(XFile arquivo) async {
  if (await arquivo.length() > 10 * 1024 * 1024) {
    throw const FormatException('photos.limit');
  }
  final bytes = await arquivo.readAsBytes();
  if (bytes.isEmpty) throw const FormatException('photos.empty');
  final previa =
      bytes.length <= 32768
          ? previaProduto(bytes)
          : await compute(previaProduto, bytes);
  return ProdutoImagemModel(
    id: const Uuid().v4(),
    origem: 'UPLOAD',
    nomeArquivo: arquivo.name,
    originalBase64: base64Encode(bytes),
    imagemBase64: base64Encode(previa),
  );
}

Future<ProdutoImagemModel> guardarOriginalProduto(
  ProdutoImagemModel foto,
  ProdutoService api,
  String tipo,
) async {
  if (foto.originalBase64 == null || foto.originalId != null) return foto;
  final r = await api.catalogo(
    'originais',
    metodo: 'POST',
    consulta: {'tipo': tipo},
    dados: {'conteudo': foto.originalBase64!.split(',').last},
  );
  if (r is! Map || r['id'] is! String || (r['id'] as String).isEmpty) {
    throw const FormatException('photos.invalid');
  }
  return ProdutoImagemModel.fromJson(
    {...foto.toJson(), 'originalId': r['id']}..remove('originalBase64'),
  );
}

bool ajustavel(ProdutoImagemModel? foto) {
  if (foto == null) return false;
  final url = Uri.tryParse(foto.url ?? '');
  return foto.imagemBase64 != null ||
      foto.originalId != null ||
      url != null &&
          url.scheme == 'https' &&
          url.host == 'images.pexels.com' &&
          url.userInfo.isEmpty &&
          url.port == 443;
}

Future<String?> _fonte(
  ProdutoImagemModel foto,
  ProdutoService? api,
  String tipo,
) async {
  if (foto.originalBase64 != null) return foto.originalBase64;
  if (foto.originalId != null && api != null) {
    final r = await api.catalogo(
      'originais/${foto.originalId}',
      consulta: {'tipo': tipo},
    );
    return r['conteudo'] as String;
  }
  if (foto.imagemBase64 != null) return foto.imagemBase64;
  if (!ajustavel(foto)) return null;
  final resposta = await http
      .get(Uri.parse(foto.url!))
      .timeout(const Duration(seconds: 15));
  if (resposta.statusCode != 200 ||
      resposta.bodyBytes.length > 10 * 1024 * 1024) {
    throw const FormatException('photos.invalid');
  }
  return base64Encode(resposta.bodyBytes);
}

typedef RecorteProduto =
    ({Uint8List bytes, double x, double y, double zoom, int voltas});

Uint8List recortarProduto(RecorteProduto dados) {
  final bruto = img.decodeImage(dados.bytes);
  if (bruto == null) throw const FormatException('photos.invalid');
  final original = img.bakeOrientation(bruto);
  final foto =
      dados.voltas == 0
          ? original
          : img.copyRotate(original, angle: dados.voltas * 90);
  final lado = math.max(
    1,
    (math.min(foto.width, foto.height) / dados.zoom).round(),
  );
  final corte = img.copyCrop(
    foto,
    x: ((foto.width - lado) * dados.x).round(),
    y: ((foto.height - lado) * dados.y).round(),
    width: lado,
    height: lado,
  );
  final recorte = corte.width > 960 ? img.copyResize(corte, width: 960) : corte;
  final limpa = img.Image.fromBytes(
    width: recorte.width,
    height: recorte.height,
    bytes: recorte.getBytes(order: img.ChannelOrder.rgba).buffer,
    numChannels: 4,
  );
  return compactarPreviaProduto(limpa, preservarAlpha: corte.hasAlpha,
      preferirPng: true);
}

Future<ProdutoImagemModel?> ajustarFotoProduto(
  BuildContext context,
  ProdutoImagemModel foto, {
  ProdutoService? api,
  String tipo = 'PRODUTO',
}) async {
  final original = await _fonte(foto, api, tipo);
  if (!context.mounted || original == null) return null;
  final bytes = base64Decode(original.split(',').last);
  final recorte = await showCatalogDialog<RecorteProduto>(
    context: context,
    builder: (_) => _Ajuste(bytes: bytes),
  );
  if (recorte == null) return null;
  final resultado = await compute(recortarProduto, recorte);
  return ProdutoImagemModel(
    origem: foto.origem,
    nomeArquivo: foto.nomeArquivo,
    id: foto.id,
    sugestaoId: foto.sugestaoId,
    imagemBase64: base64Encode(resultado),
    originalId: foto.originalId,
    originalBase64: foto.originalId == null ? original : null,
  );
}

class _Ajuste extends StatefulWidget {
  const _Ajuste({required this.bytes});
  final Uint8List bytes;
  @override
  State<_Ajuste> createState() => _AjusteState();
}

class _AjusteState extends State<_Ajuste> {
  double zoom = 1, x = .5, y = .5;
  int voltas = 0;

  @override
  Widget build(BuildContext context) {
    String t(String key) => context.t('six.$key');
    return catalogDialog(
      width: 440,
      title: Text(t('ajustarFoto')),
      content: SizedBox(
        width: 340,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AspectRatio(
              aspectRatio: 1,
              child: GestureDetector(
                onPanUpdate:
                    (d) => setState(() {
                      x = (x - d.delta.dx / 240).clamp(0, 1);
                      y = (y - d.delta.dy / 240).clamp(0, 1);
                    }),
                child: ClipRect(
                  child: FittedBox(
                    fit: BoxFit.cover,
                    alignment: Alignment(x * 2 - 1, y * 2 - 1),
                    child: Transform.scale(
                      scale: zoom,
                      alignment: Alignment(x * 2 - 1, y * 2 - 1),
                      child: RotatedBox(
                        quarterTurns: voltas,
                        child: Image.memory(
                          widget.bytes,
                          semanticLabel: t('ajustarFoto'),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Row(
              children: [
                const Icon(Icons.zoom_in),
                Expanded(
                  child: Slider(
                    value: zoom,
                    min: 1,
                    max: 5,
                    semanticFormatterCallback: (v) => '${(v * 100).round()}%',
                    onChanged: (v) => setState(() => zoom = v),
                  ),
                ),
              ],
            ),
            Wrap(
              alignment: WrapAlignment.center,
              children: [
                IconButton(
                  tooltip: t('esquerda'),
                  icon: const Icon(Icons.arrow_back),
                  onPressed: () => setState(() => x = math.max(0, x - .1)),
                ),
                IconButton(
                  tooltip: t('direita'),
                  icon: const Icon(Icons.arrow_forward),
                  onPressed: () => setState(() => x = math.min(1, x + .1)),
                ),
                IconButton(
                  tooltip: t('acima'),
                  icon: const Icon(Icons.arrow_upward),
                  onPressed: () => setState(() => y = math.max(0, y - .1)),
                ),
                IconButton(
                  tooltip: t('abaixo'),
                  icon: const Icon(Icons.arrow_downward),
                  onPressed: () => setState(() => y = math.min(1, y + .1)),
                ),
                IconButton(
                  tooltip: t('girar'),
                  icon: const Icon(Icons.rotate_right),
                  onPressed:
                      () => setState(() {
                        voltas = (voltas + 1) % 4;
                        x = y = .5;
                      }),
                ),
                IconButton(
                  tooltip: t('redefinir'),
                  icon: const Icon(Icons.restart_alt),
                  onPressed:
                      () => setState(() {
                        voltas = 0;
                        zoom = 1;
                        x = y = .5;
                      }),
                ),
              ],
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(t('cancel')),
        ),
        FilledButton(
          onPressed:
              () => Navigator.pop(context, (
                bytes: widget.bytes,
                x: x,
                y: y,
                zoom: zoom,
                voltas: voltas,
              )),
          child: Text(t('done')),
        ),
      ],
    );
  }
}
