import 'dart:convert';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../l10n/six_i18n.dart';
import 'user_profile_avatar_image.dart';

class PessoaFotoCampo extends StatefulWidget {
  const PessoaFotoCampo({
    super.key,
    required this.foto,
    required this.onChanged,
  });

  final String? foto;
  final ValueChanged<String>? onChanged;

  @override
  State<PessoaFotoCampo> createState() => _PessoaFotoCampoState();
}

class _PessoaFotoCampoState extends State<PessoaFotoCampo> {
  bool _preparando = false;
  bool _erro = false;

  Future<void> _selecionar() async {
    if (_preparando || widget.onChanged == null) return;
    setState(() {
      _preparando = true;
      _erro = false;
    });
    try {
      final arquivo = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxHeight: 320,
        maxWidth: 320,
        imageQuality: 82,
        requestFullMetadata: false,
      );
      if (arquivo == null || !mounted) return;
      final foto = await _miniatura(arquivo);
      if (mounted) widget.onChanged?.call(foto);
    } catch (_) {
      if (mounted) setState(() => _erro = true);
    } finally {
      if (mounted) setState(() => _preparando = false);
    }
  }

  Future<String> _miniatura(XFile arquivo) async {
    final buffer = await ui.ImmutableBuffer.fromUint8List(
      await arquivo.readAsBytes(),
    );
    final codec = await ui.instantiateImageCodecWithSize(
      buffer,
      getTargetSize: (largura, altura) {
        if (largura >= altura && largura > 320) {
          return const ui.TargetImageSize(width: 320);
        }
        if (altura > 320) return const ui.TargetImageSize(height: 320);
        return const ui.TargetImageSize();
      },
    );
    try {
      final frame = await codec.getNextFrame();
      try {
        final png = await frame.image.toByteData(
          format: ui.ImageByteFormat.png,
        );
        if (png == null) throw const FormatException();
        final bytes = png.buffer.asUint8List(
          png.offsetInBytes,
          png.lengthInBytes,
        );
        return 'data:image/png;base64,${base64Encode(bytes)}';
      } finally {
        frame.image.dispose();
      }
    } finally {
      codec.dispose();
    }
  }

  @override
  Widget build(BuildContext context) {
    final temFoto = widget.foto?.trim().isNotEmpty == true;
    final colors = Theme.of(context).colorScheme;
    return FormField<void>(
      validator: (_) => _preparando ? context.t('people.photo.loading') : null,
      builder:
          (_) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 12,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  CircleAvatar(
                    radius: 26,
                    backgroundColor: colors.surfaceContainerHighest,
                    child: UserProfileAvatarImage(
                      imageValue: widget.foto,
                      size: 52,
                      circle: true,
                      fallbackIcon: Icons.person_outline,
                      fallbackIconSize: 26,
                      fallbackColor: colors.onSurfaceVariant,
                    ),
                  ),
                  if (widget.onChanged != null)
                    OutlinedButton.icon(
                      onPressed: _preparando ? null : _selecionar,
                      icon: const Icon(Icons.add_a_photo_outlined),
                      label: Text(
                        context.t(
                          _preparando
                              ? 'people.photo.loading'
                              : temFoto
                              ? 'people.photo.change'
                              : 'people.photo.add',
                        ),
                      ),
                    ),
                ],
              ),
              if (_erro)
                Semantics(
                  liveRegion: true,
                  child: Text(
                    context.t('people.photo.error'),
                    style: TextStyle(color: colors.error),
                  ),
                ),
            ],
          ),
    );
  }
}
