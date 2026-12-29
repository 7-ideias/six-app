import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../core/services/commerce_images_service.dart';
import '../../core/services/http_client_factory.dart';
import '../../l10n/commerce_images_texts.dart';
import '../../l10n/visual_slot_title.dart';
import '../../data/models/admin_visual_assets_models.dart';
import '../../l10n/storage_texts.dart';
import '../components/six_cached_network_image.dart';
import '../components/web/six_web_animated_dialog.dart';
import 'image_workspace.dart';
import 'image_crop.dart';
import '../../core/services/admin_visual_assets_service.dart';
import '../../core/services/visual_asset_sync_service.dart';
import '../../providers/empresa_provider.dart';
import '../../providers/colaborador_autorizacoes_provider.dart';
import 'package:provider/provider.dart';
import 'image_center.dart' show ImageSettings;

String slotTitle(BuildContext c, RowData s) => visualSlotTitle(
  c,
  AdminVisualAssetSlotPanel(
    slot: s['id'],
    platform: s['platform'],
    labelKey: s['label'],
    labelFallback: s['name'],
    recommendedWidth: s['width'],
    recommendedHeight: s['height'],
    displayMode: 'FULL_CARD',
    additionalScheduled: 0,
    historyCount: 0,
  ),
);
Widget photo(String? url, {BoxFit fit = BoxFit.contain}) =>
    url == null
        ? const Center(child: Icon(Icons.image_outlined, size: 48))
        : SixCachedNetworkImage(
          imageUrl: url,
          fit: fit,
          placeholder: const Center(
            child: CircularProgressIndicator.adaptive(),
          ),
          errorBuilder:
              (_, __, ___) =>
                  const Center(child: Icon(Icons.broken_image_outlined)),
        );

Future<T?> imageDialog<T>(BuildContext c, WidgetBuilder builder) =>
    kIsWeb
        ? showSixWebAnimatedDialog<T>(
          context: c,
          builder: builder,
          barrierLabel: MaterialLocalizations.of(c).modalBarrierDismissLabel,
        )
        : showDialog<T>(context: c, builder: builder);

Future<void> applyImages(
  BuildContext c,
  ImageWorkspace w,
  String action,
  List<String> ids,
) async {
  final affected = ids.isEmpty ? w.drafts.keys : ids;
  final count = affected.length;
  final summary = affected
      .map((id) => w.slot(id))
      .whereType<RowData>()
      .map((s) => slotTitle(c, s))
      .join('\n');
  final ok = await imageDialog<bool>(
    c,
    (ctx) => AlertDialog(
      icon: Icon(action == 'publish' ? Icons.publish : Icons.restore, size: 40),
      title: Text(imageWord(c, action == 'reset' ? 'reset' : action)),
      scrollable: true,
      content: Text(
        '${imageWord(c, 'impact')} · $count\n\n${imageWord(c, action == 'publish'
            ? 'visible'
            : action == 'reset'
            ? 'onlyDraft'
            : 'discard')}\n\n$summary',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: Text(MaterialLocalizations.of(c).cancelButtonLabel),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(imageWord(c, 'confirm')),
        ),
      ],
    ),
  );
  if (ok != true || !c.mounted) return;
  final success = await w.change(action, ids);
  if (success && c.mounted && action == 'publish') {
    ScaffoldMessenger.of(
      c,
    ).showSnackBar(SnackBar(content: Text(imageWord(c, 'published'))));
  }
}

Future<void> cropImage(
  BuildContext c,
  ImageWorkspace w,
  RowData slot, {
  bool global = false,
  Uint8List? bytes,
  ImageSource source = ImageSource.gallery,
}) async {
  final file =
      bytes == null
          ? await ImagePicker().pickImage(
            source: source,
            maxWidth: 4096,
            maxHeight: 4096,
          )
          : null;
  bytes ??= await file?.readAsBytes();
  if (bytes == null || !c.mounted) return;
  final codec = await ui.instantiateImageCodec(bytes);
  final image = (await codec.getNextFrame()).image;
  codec.dispose();
  try {
    if (!c.mounted) return;
    final out = await imageDialog<Uint8List>(
      c,
      (_) => ImageCrop(source: image, slot: slot),
    );
    if (out == null || !c.mounted) return;
    if (global) {
      if (!w.canPublishGlobal || w.invalid || w.closed) return;
      final accepted = await imageDialog<bool>(
        c,
        (ctx) => AlertDialog(
          scrollable: true,
          icon: const Icon(Icons.public),
          title: Text(imageWord(ctx, 'publishGlobal')),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('${slotTitle(ctx, slot)} · ${slot['platform']}'),
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 160),
                child: Image.memory(out),
              ),
              Text(imageWord(ctx, 'globalImpact')),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(MaterialLocalizations.of(ctx).cancelButtonLabel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(imageWord(ctx, 'publishGlobal')),
            ),
          ],
        ),
      );
      if (accepted != true || !c.mounted || !w.canPublishGlobal) return;
      final success = await w.run((_) async {
        final service = AdminVisualAssetsService();
        try {
          await service.upload(
            slot: slot['id'],
            scope: 'GLOBAL',
            bytes: out,
            fileName: 'image.png',
            mimeType: 'image/png',
            focalX: .5,
            focalY: .5,
          );
        } finally {
          service.dispose();
        }
        await VisualAssetSyncService.instance.synchronize(notifyWhenSame: true);
      });
      if (success && c.mounted) {
        ScaffoldMessenger.of(
          c,
        ).showSnackBar(SnackBar(content: Text(imageWord(c, 'published'))));
      }
      return;
    }
    if (w.superUser) {
      final title = TextEditingController(), segment = TextEditingController();
      final ok = await imageDialog<bool>(
        c,
        (ctx) => AlertDialog(
          title: Text(imageWord(ctx, 'gallery')),
          scrollable: true,
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: title,
                maxLength: 100,
                decoration: InputDecoration(labelText: imageWord(ctx, 'name')),
              ),
              TextField(
                controller: segment,
                maxLength: 80,
                decoration: InputDecoration(
                  labelText: imageWord(ctx, 'segment'),
                ),
              ),
            ],
          ),
          actions: [
            FilledButton(
              onPressed: () {
                if (title.text.trim().isNotEmpty &&
                    segment.text.trim().isNotEmpty) {
                  Navigator.pop(ctx, true);
                }
              },
              child: Text(imageWord(ctx, 'confirm')),
            ),
          ],
        ),
      );
      if (ok == true) {
        await w.run((api) async {
          await api.request(
            'POST',
            fields: {
              'title': title.text,
              'segment': segment.text,
              'slot': slot['id'],
            },
            bytes: out,
          );
        });
      }
      return;
    }
    if (!await w.change('upload', [slot['id']], bytes: out) || !c.mounted) {
      return;
    }
    final other = w.pair(slot);
    if (other == null) return;
    final both = await imageDialog<bool>(
      c,
      (ctx) => AlertDialog(
        title: Text("${imageWord(ctx, 'pair')} ${other['platform']}?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(MaterialLocalizations.of(ctx).cancelButtonLabel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(imageWord(ctx, 'confirm')),
          ),
        ],
      ),
    );
    if (both != true || !c.mounted) return;
    final next = await imageDialog<Uint8List>(
      c,
      (_) => ImageCrop(source: image, slot: other),
    );
    if (next != null) await w.change('upload', [other['id']], bytes: next);
  } finally {
    image.dispose();
  }
}

Future<void> browse(
  BuildContext c,
  ImageWorkspace w,
  RowData slot,
  bool history,
) async {
  final id = slot['id'];
  final entries =
      history
          ? <RowData>[
            if (w.active[id] != null) w.active[id],
            ...List<RowData>.from(w.state['history']?[id] ?? []),
          ]
          : w.rows('gallery').where((s) => s['slot'] == id).toList();
  var search = '';
  String? segment;
  final segments =
      history ? <String>{} : entries.map((g) => g['segment'] as String).toSet();
  final selected = await imageDialog<RowData>(
    c,
    (ctx) => StatefulBuilder(
      builder:
          (context, set) => AlertDialog(
            title: Text(imageWord(c, history ? 'history' : 'gallery')),
            content: SizedBox(
              width: 500,
              height: 420,
              child: Column(
                children: [
                  if (!history)
                    TextField(
                      decoration: InputDecoration(
                        labelText: imageWord(c, 'search'),
                      ),
                      onChanged: (v) => set(() => search = v.toLowerCase()),
                    ),
                  if (segments.isNotEmpty)
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          for (final value in segments)
                            Padding(
                              padding: const EdgeInsets.only(right: 6),
                              child: FilterChip(
                                label: Text(value),
                                selected: segment == value,
                                onSelected:
                                    (on) =>
                                        set(() => segment = on ? value : null),
                              ),
                            ),
                        ],
                      ),
                    ),
                  Expanded(
                    child: ListView(
                      children: [
                        if (entries.isEmpty) Text(imageWord(c, 'empty')),
                        for (final e in entries.where(
                          (e) => segment == null || e['segment'] == segment,
                        ))
                          if (history ||
                              "${e['title']} ${e['segment']}"
                                  .toLowerCase()
                                  .contains(search))
                            ListTile(
                              leading: SizedBox(
                                width: 80,
                                child: photo(
                                  '${CommerceImagesService.prefix}${e[history ? 'image' : 'id']}',
                                ),
                              ),
                              title: Text(
                                history
                                    ? storageTimestamp(
                                      c,
                                      DateTime.parse(e['at']),
                                    )
                                    : e['title'],
                              ),
                              subtitle: Text(
                                history
                                    ? "${e == w.active[id] ? imageWord(c, 'active') : imageWord(c, 'author')} · ${e['author']}"
                                    : e['segment'],
                              ),
                              onTap: () => Navigator.pop(ctx, e),
                            ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text(MaterialLocalizations.of(ctx).closeButtonLabel),
              ),
            ],
          ),
    ),
  );
  if (selected == null || !c.mounted) return;
  final ref = selected[history ? 'image' : 'id'];
  final ok = await imageDialog<bool>(
    c,
    (ctx) => AlertDialog(
      title: Text(slotTitle(c, slot)),
      content: SizedBox(
        width: 620,
        height: 320,
        child: photo('${CommerceImagesService.prefix}$ref'),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: Text(MaterialLocalizations.of(ctx).closeButtonLabel),
        ),
        if (selected != w.active[id])
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(imageWord(ctx, 'apply')),
          ),
      ],
    ),
  );
  if (ok == true) {
    await w.change(history ? 'restore' : 'gallery', [id], source: ref);
  }
}

enum ImageScope { company, global, gallery }

class ImageScopeDialog extends StatelessWidget {
  const ImageScopeDialog({
    super.key,
    required this.company,
    required this.gallery,
  });
  final bool company, gallery;

  @override
  Widget build(BuildContext context) => AlertDialog(
    scrollable: true,
    title: Text(imageWord(context, 'scope')),
    content: SizedBox(
      width: 420,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (company)
            ListTile(
              leading: const Icon(Icons.storefront_outlined),
              title: Text(imageWord(context, 'local')),
              subtitle: Text(
                EmpresaProvider().empresa?.nomeFantasia ??
                    imageWord(context, 'onlyDraft'),
              ),
              onTap: () => Navigator.pop(context, ImageScope.company),
            ),
          ListTile(
            leading: const Icon(Icons.public),
            title: Text(imageWord(context, 'global')),
            subtitle: Text(imageWord(context, 'globalImpact')),
            onTap: () => Navigator.pop(context, ImageScope.global),
          ),
          if (gallery)
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: Text(imageWord(context, 'gallery')),
              onTap: () => Navigator.pop(context, ImageScope.gallery),
            ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
      ),
    ],
  );
}

Future<void> chooseAction(
  BuildContext c,
  ImageWorkspace w,
  RowData slot,
) async {
  final id = slot['id'] as String;
  final url = w.url(id);
  final options = {
    'gallery': Icons.photo_library_outlined,
    'file': Icons.upload_outlined,
    if (!kIsWeb) 'camera': Icons.camera_alt_outlined,
    if (url != null) 'edit': Icons.crop,
    'history': Icons.history,
    'reset': Icons.restore,
  };
  try {
    if (w.canPublishGlobal && !w.companyOnly) {
      final company =
          !w.superUser ||
          c.read<ColaboradorAutorizacoesProvider?>()?.ehAdministrador == true;
      final scope = await imageDialog<ImageScope>(
        c,
        (_) => ImageScopeDialog(company: company, gallery: w.superUser),
      );
      if (scope == null || !c.mounted || w.invalid || w.closed) return;
      if (scope == ImageScope.global || scope == ImageScope.gallery) {
        await cropImage(c, w, slot, global: scope == ImageScope.global);
        return;
      }
      if (w.superUser) {
        if (company) ImageSettings(slotId: id).open(c, companyOnly: true);
        return;
      }
    }
    if (!c.mounted) return;
    final String? selected;
    if (kIsWeb) {
      final box = c.findRenderObject()! as RenderBox;
      final overlayState = Overlay.of(c);
      if (!overlayState.mounted) return;
      final overlay = overlayState.context.findRenderObject()! as RenderBox;
      selected = await showMenu<String>(
        context: c,
        position: RelativeRect.fromRect(
          box.localToGlobal(Offset.zero, ancestor: overlay) & box.size,
          Offset.zero & overlay.size,
        ),
        items: [
          PopupMenuItem(enabled: false, child: Text(slotTitle(c, slot))),
          for (final e in options.entries)
            PopupMenuItem(
              value: e.key,
              child: Row(
                children: [
                  Icon(e.value),
                  const SizedBox(width: 10),
                  Text(imageWord(c, e.key)),
                ],
              ),
            ),
        ],
      );
    } else {
      selected = await showModalBottomSheet<String>(
        context: c,
        showDragHandle: true,
        useSafeArea: true,
        isScrollControlled: true,
        builder:
            (ctx) => SafeArea(
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ListTile(
                      title: Text(
                        slotTitle(c, slot),
                        style: Theme.of(c).textTheme.titleLarge,
                      ),
                      trailing: CloseButton(
                        onPressed: () => Navigator.pop(ctx),
                      ),
                    ),
                    for (final e in options.entries)
                      ListTile(
                        leading: Icon(
                          e.value,
                          color: Theme.of(c).colorScheme.primary,
                        ),
                        title: Text(imageWord(c, e.key)),
                        onTap: () => Navigator.pop(ctx, e.key),
                      ),
                  ],
                ),
              ),
            ),
      );
    }
    if (!c.mounted) return;
    switch (selected) {
      case 'reset':
        await applyImages(c, w, 'reset', [id]);
      case 'history':
      case 'gallery':
        await browse(c, w, slot, selected == 'history');
      case 'file':
      case 'camera':
        await cropImage(
          c,
          w,
          slot,
          source:
              selected == 'camera' ? ImageSource.camera : ImageSource.gallery,
        );
      case 'edit':
        final Uint8List bytes;
        if (url!.startsWith(CommerceImagesService.prefix)) {
          bytes = await CommerceImagesService.privateBytes(url);
        } else {
          final client = createHttpClient();
          try {
            bytes = await client.readBytes(Uri.parse(url));
          } finally {
            client.close();
          }
        }
        if (c.mounted) await cropImage(c, w, slot, bytes: bytes);
    }
  } catch (_) {
    if (c.mounted) {
      ScaffoldMessenger.of(
        c,
      ).showSnackBar(SnackBar(content: Text(imageWord(c, 'error'))));
    }
  }
}
