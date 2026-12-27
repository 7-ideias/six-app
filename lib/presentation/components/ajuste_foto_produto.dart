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
          ? [
            await picker.pickImage(
              source: ImageSource.gallery,
              maxWidth: 1600,
              imageQuality: 82,
            ),
          ]
          : await picker.pickMultiImage(
            maxWidth: 1600,
            imageQuality: 82,
            limit: vagas,
          );
  if (arquivos.length > vagas) throw const FormatException('photos.limit');
  final fotos = <ProdutoImagemModel>[];
  for (final arquivo in arquivos.whereType<XFile>()) {
    final bytes = await arquivo.readAsBytes();
    if (bytes.isEmpty) throw const FormatException('photos.empty');
    fotos.add(
      ProdutoImagemModel(
        origem: 'UPLOAD',
        nomeArquivo: arquivo.name,
        imagemBase64: base64Encode(bytes),
      ),
    );
  }
  return fotos;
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
  return img.encodePng(
    corte.width > 960 ? img.copyResize(corte, width: 960) : corte,
  );
}

Future<ProdutoImagemModel?> ajustarFotoProduto(
  BuildContext context,
  ProdutoImagemModel foto,
) async {
  final original = foto.originalBase64 ?? foto.imagemBase64;
  if (original == null) return null;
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
    originalBase64: original,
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
