import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker_platform_interface/image_picker_platform_interface.dart';
import 'package:sixpos/presentation/components/pessoa_foto_campo.dart';

class _Galeria extends ImagePickerPlatform {
  XFile? arquivo;

  @override
  Future<XFile?> getImageFromSource({
    required ImageSource source,
    ImagePickerOptions options = const ImagePickerOptions(),
  }) async => arquivo;
}

void main() {
  const png =
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR4nGP4z8DwHwAFAAH/iZk9HQAAAABJRU5ErkJggg==';
  for (final brilho in Brightness.values) {
    testWidgets(
      'adiciona, cancela e preserva a foto após erro no tema ${brilho.name}',
      (tester) async {
        final original = ImagePickerPlatform.instance;
        final galeria = _Galeria();
        ImagePickerPlatform.instance = galeria;
        addTearDown(() => ImagePickerPlatform.instance = original);
        String? foto;

        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData(brightness: brilho),
            home: Scaffold(
              body: StatefulBuilder(
                builder: (context, atualizar) {
                  return PessoaFotoCampo(
                    foto: foto,
                    onChanged: (valor) => atualizar(() => foto = valor),
                  );
                },
              ),
            ),
          ),
        );
        expect(find.text('Add photo'), findsOneWidget);

        Future<void> escolher(XFile? arquivo) async {
          galeria.arquivo = arquivo;
          final acao =
              tester
                  .widget<OutlinedButton>(find.byType(OutlinedButton))
                  .onPressed!;
          await tester.runAsync(
            () async => await (acao as Future<void> Function())(),
          );
          await tester.pump();
        }

        await escolher(XFile.fromData(base64Decode(png), name: 'foto.png'));
        expect(foto, startsWith('data:image/png;base64,'));
        expect(find.text('Change photo'), findsOneWidget);
        final anterior = foto;
        await escolher(null);
        expect(foto, anterior);
        await escolher(
          XFile.fromData(base64Decode('AQID'), name: 'invalida.png'),
        );
        expect(foto, anterior);
        expect(
          find.text('Could not open the image. Choose another photo.'),
          findsOneWidget,
        );
      },
    );
  }
}
