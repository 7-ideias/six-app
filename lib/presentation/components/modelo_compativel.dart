import 'package:flutter/material.dart';
import 'package:sixpos/l10n/six_i18n.dart';
import 'catalog_dialog.dart';

Future<Map<String, dynamic>?> novoModeloCompativel(
  BuildContext context, {
  required bool global,
}) {
  String fabricante = '', modelo = '';
  bool publicar = false;
  return showCatalogDialog<Map<String, dynamic>>(
    context: context,
    builder:
        (ctx) => StatefulBuilder(
          builder:
              (ctx, atualizar) => catalogDialog(
                title: Text(ctx.t('six.novoModelo')),
                content: SizedBox(
                  width: 360,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextField(
                        autofocus: true,
                        maxLength: 80,
                        decoration: InputDecoration(
                          labelText: ctx.t('six.fabricanteModelo'),
                        ),
                        onChanged:
                            (v) => atualizar(() => fabricante = v.trim()),
                      ),
                      TextField(
                        maxLength: 80,
                        decoration: InputDecoration(
                          labelText: ctx.t('six.modeloCompativel'),
                        ),
                        onChanged: (v) => atualizar(() => modelo = v.trim()),
                      ),
                      if (global)
                        SwitchListTile(
                          value: publicar,
                          title: Text(ctx.t('six.publicarGlobal')),
                          onChanged: (v) => atualizar(() => publicar = v),
                        ),
                    ],
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: Text(ctx.t('common.cancel')),
                  ),
                  FilledButton(
                    onPressed:
                        fabricante.isEmpty || modelo.isEmpty
                            ? null
                            : () => Navigator.pop(ctx, <String, dynamic>{
                              'fabricante': fabricante,
                              'modelo': modelo,
                              'global': publicar,
                            }),
                    child: Text(ctx.t('common.save')),
                  ),
                ],
              ),
        ),
  );
}
