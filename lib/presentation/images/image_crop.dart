import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import '../../l10n/commerce_images_texts.dart';
import '../../core/services/commerce_images_service.dart';

class ImageCrop extends StatefulWidget {
  const ImageCrop({super.key, required this.source, required this.slot});
  final ui.Image source;
  final RowData slot;
  @override
  State<ImageCrop> createState() => _CropState();
}

Rect imageRegion(Size original, Size target, double zoom, Offset center) {
  final size = applyBoxFit(BoxFit.cover, original, target).source / zoom;
  final x = (center.dx * original.width - size.width / 2).clamp(
    0.0,
    original.width - size.width,
  );
  final y = (center.dy * original.height - size.height / 2).clamp(
    0.0,
    original.height - size.height,
  );
  return Offset(x, y) & size;
}

class _CropState extends State<ImageCrop> {
  double zoom = 1;
  Offset center = const Offset(.5, .5);
  bool busy = false;
  @override
  Widget build(BuildContext context) {
    final img = widget.source;
    final original = Size(img.width.toDouble(), img.height.toDouble());
    final target = Size(
      widget.slot['width'].toDouble(),
      widget.slot['height'].toDouble(),
    );
    final region = imageRegion(original, target, zoom, center);
    final painter = _Preview(img, region);
    return AlertDialog(
      title: Text(imageWord(context, 'edit')),
      scrollable: true,
      content: SizedBox(
        width: 480,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '${target.width.toInt()} × ${target.height.toInt()} · ${imageWord(context, 'move')}',
            ),
            const SizedBox(height: 12),
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 330),
              child: AspectRatio(
                aspectRatio: target.aspectRatio,
                child: Builder(
                  builder:
                      (c) => GestureDetector(
                        onPanUpdate:
                            (e) => setState(() {
                              final p =
                                  region.center -
                                  e.delta * (region.width / c.size!.width);
                              center = Offset(
                                p.dx.clamp(
                                      region.width / 2,
                                      original.width - region.width / 2,
                                    ) /
                                    original.width,
                                p.dy.clamp(
                                      region.height / 2,
                                      original.height - region.height / 2,
                                    ) /
                                    original.height,
                              );
                            }),
                        child: CustomPaint(painter: painter),
                      ),
                ),
              ),
            ),
            Slider(
              value: zoom,
              min: 1,
              max: 4,
              label: '${zoom.toStringAsFixed(1)}×',
              onChanged: (v) => setState(() => zoom = v),
            ),
            if (region.width < target.width || region.height < target.height)
              Text(
                imageWord(context, 'low'),
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
        ),
        FilledButton(
          onPressed:
              busy
                  ? null
                  : () async {
                    setState(() => busy = true);
                    try {
                      final recorder = ui.PictureRecorder();
                      painter.paint(Canvas(recorder), target);
                      final picture = recorder.endRecording();
                      final output = await picture.toImage(
                        target.width.toInt(),
                        target.height.toInt(),
                      );
                      picture.dispose();
                      final bytes = await output.toByteData(
                        format: ui.ImageByteFormat.png,
                      );
                      output.dispose();
                      if (context.mounted) {
                        Navigator.pop<Uint8List>(
                          context,
                          bytes?.buffer.asUint8List(),
                        );
                      }
                    } finally {
                      if (mounted) setState(() => busy = false);
                    }
                  },
          child: Text(imageWord(context, 'upload')),
        ),
      ],
    );
  }
}

class _Preview extends CustomPainter {
  _Preview(this.img, this.region);
  final ui.Image img;
  final Rect region;
  @override
  void paint(Canvas canvas, Size size) => canvas.drawImageRect(
    img,
    region,
    Offset.zero & size,
    Paint()..filterQuality = FilterQuality.high,
  );
  @override
  bool shouldRepaint(_Preview old) => old.region != region || old.img != img;
}
