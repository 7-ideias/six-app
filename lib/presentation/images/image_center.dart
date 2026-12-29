import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/services/commerce_images_service.dart';
import '../../core/services/admin_visual_assets_service.dart';
import '../../l10n/commerce_images_texts.dart';
import '../../providers/colaborador_autorizacoes_provider.dart';
import '../components/web/six_web_select_field.dart';
import 'image_workspace.dart';
import 'image_actions.dart';
import 'image_center_web.dart';
import 'image_center_mobile.dart';
import '../screens/subscription_mobile_screen.dart';
import '../screens/subscription_web_page.dart';
import '../../l10n/storage_texts.dart';

class ImageSettings extends StatelessWidget {
  const ImageSettings({
    super.key,
    this.area = '',
    this.superUser = false,
    this.compact = false,
    this.slotId,
  });
  final String area;
  final String? slotId;
  final bool superUser, compact;
  void open(BuildContext context, {bool companyOnly = false}) {
    final w = ImageWorkspace(
      Localizations.localeOf(context).languageCode,
      area: area,
      superUser: superUser,
    );
    w.single = slotId != null;
    w.companyOnly = companyOnly;
    Widget panel() => ChangeNotifierProvider(
      create: (_) => w..run(),
      child: kIsWeb ? WebImageCenter(slotId) : MobileImageCenter(slotId),
    );
    if (!superUser && (slotId != null || area.isNotEmpty)) {
      if (kIsWeb) {
        imageDialog<void>(
          context,
          (_) => Dialog(
            clipBehavior: Clip.antiAlias,
            child: SizedBox(
              width: slotId == null ? 1050 : 760,
              height: 720,
              child: panel(),
            ),
          ),
        );
      } else {
        showModalBottomSheet<void>(
          context: context,
          useSafeArea: true,
          isScrollControlled: true,
          clipBehavior: Clip.antiAlias,
          builder:
              (_) => FractionallySizedBox(heightFactor: .92, child: panel()),
        );
      }
      return;
    }
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => panel()));
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<ColaboradorAutorizacoesProvider?>();
    if ((superUser ? auth?.ehSuperUsuario : auth?.ehAdministrador) != true) {
      return const SizedBox.shrink();
    }
    final label = imageWord(context, superUser ? 'plans' : 'title');
    return compact
        ? IconButton(
          tooltip: label,
          onPressed: () => open(context),
          icon: const Icon(Icons.add_photo_alternate_outlined),
        )
        : OutlinedButton.icon(
          onPressed: () => open(context),
          icon: const Icon(Icons.photo_library_outlined),
          label: Text(label),
        );
  }
}

List<RowData> visibleImages(BuildContext c, ImageWorkspace w, String? id) =>
    w.slots.where((s) {
      if (id != null && id != s['id']) return false;
      return (w.platform.isEmpty || w.platform == s['platform']) &&
          (w.area.isEmpty || w.area == s['area']) &&
          (!w.custom ||
              w.active.containsKey(s['id']) ||
              w.drafts.containsKey(s['id'])) &&
          '${slotTitle(c, s)} ${imageWord(c, s['area'])}'
              .toLowerCase()
              .contains(w.search.toLowerCase());
    }).toList();

class ImageTile extends StatelessWidget {
  const ImageTile(this.s, {super.key});
  final RowData s;
  @override
  Widget build(BuildContext context) {
    final w = context.watch<ImageWorkspace>();
    final id = s['id'] as String;
    final draft = w.drafts.containsKey(id);
    final label = slotTitle(context, s);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          Expanded(
            child: Stack(
              fit: StackFit.expand,
              children: [
                photo(w.url(id), fit: BoxFit.contain),
                PositionedDirectional(
                  end: 6,
                  top: 6,
                  child: IconButton.filled(
                    tooltip: label,
                    onPressed:
                        w.busy ? null : () => chooseAction(context, w, s),
                    icon: const Icon(Icons.photo_camera_outlined),
                  ),
                ),
                if (draft)
                  PositionedDirectional(
                    start: 6,
                    top: 6,
                    child: Chip(label: Text(imageWord(context, 'draft'))),
                  ),
              ],
            ),
          ),
          ListTile(
            title: Text(label, maxLines: 2, overflow: TextOverflow.ellipsis),
            subtitle: Text("${s['platform']} · ${s['width']} × ${s['height']}"),
            onTap: w.busy ? null : () => chooseAction(context, w, s),
            trailing:
                w.superUser
                    ? IconButton(
                      icon: const Icon(Icons.history),
                      tooltip: imageWord(context, 'history'),
                      onPressed: () async {
                        try {
                          final api = AdminVisualAssetsService();
                          final entries = await api.history(
                            slot: id,
                            scope: 'GLOBAL',
                          );
                          if (!context.mounted) return;
                          final picked = await imageDialog<String>(
                            context,
                            (c) => AlertDialog(
                              title: Text(label),
                              content: SizedBox(
                                width: 580,
                                height: 440,
                                child: ListView(
                                  children: [
                                    if (entries.isEmpty)
                                      Text(imageWord(c, 'empty')),
                                    for (final e in entries)
                                      Column(
                                        children: [
                                          SizedBox(
                                            height: 180,
                                            child: photo(e.imageUrl),
                                          ),
                                          Text(
                                            e.activateAtUtc == null
                                                ? e.version
                                                : storageTimestamp(
                                                  c,
                                                  e.activateAtUtc!,
                                                ),
                                          ),
                                          if (e.status != 'ATIVA')
                                            TextButton(
                                              onPressed:
                                                  () => Navigator.pop(c, e.id),
                                              child: Text(
                                                imageWord(c, 'apply'),
                                              ),
                                            ),
                                        ],
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          );
                          if (picked != null && context.mounted) {
                            final confirmed = await imageDialog<bool>(
                              context,
                              (c) => AlertDialog(
                                title: Text(imageWord(c, 'confirm')),
                                content: Text('GLOBAL · $label'),
                                actions: [
                                  TextButton(
                                    onPressed: () => Navigator.pop(c),
                                    child: Text(
                                      MaterialLocalizations.of(
                                        c,
                                      ).cancelButtonLabel,
                                    ),
                                  ),
                                  FilledButton(
                                    onPressed: () => Navigator.pop(c, true),
                                    child: Text(imageWord(c, 'publish')),
                                  ),
                                ],
                              ),
                            );
                            if (confirmed == true) {
                              await w.run((_) async {
                                await api.reuse(id: picked);
                              });
                            }
                          }
                        } catch (_) {
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(imageWord(context, 'error')),
                              ),
                            );
                          }
                        }
                      },
                    )
                    : null,
          ),
        ],
      ),
    );
  }
}

class ImageFilters extends StatelessWidget {
  const ImageFilters(this.update, {super.key});
  final void Function(VoidCallback) update;
  @override
  Widget build(BuildContext c) {
    final w = c.watch<ImageWorkspace>();
    final all = imageWord(c, 'all');
    String module(String a) => a == all ? all : imageWord(c, a);
    return Wrap(
      spacing: 10,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        SizedBox(
          width: 260,
          child: TextField(
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.search),
              labelText: imageWord(c, 'search'),
            ),
            onChanged: (v) => update(() => w.search = v),
          ),
        ),
        if (kIsWeb)
          SixWebSelectField(
            width: 235,
            label: imageWord(c, 'all'),
            value: w.area.isEmpty ? all : w.area,
            items: [all, ...w.areas],
            itemLabel: module,
            displayValue: w.area.isEmpty ? all : module(w.area),
            onSelected: (v) => update(() => w.area = v == all ? '' : v),
          )
        else
          ActionChip(
            avatar: const Icon(Icons.filter_list),
            label: Text(w.area.isEmpty ? all : module(w.area)),
            onPressed: () async {
              final result = await showModalBottomSheet<String>(
                context: c,
                showDragHandle: true,
                builder:
                    (ctx) => SafeArea(
                      child: ListView(
                        children: [
                          for (final a in ['', ...w.areas])
                            ListTile(
                              title: Text(a.isEmpty ? all : module(a)),
                              selected: a == w.area,
                              onTap: () => Navigator.pop(ctx, a),
                            ),
                        ],
                      ),
                    ),
              );
              if (result != null && c.mounted) update(() => w.area = result);
            },
          ),
        for (final p in ['WEB', 'MOBILE'])
          FilterChip(
            label: Text(p),
            selected: w.platform == p,
            onSelected: (v) => update(() => w.platform = v ? p : ''),
          ),
        if (!w.superUser)
          FilterChip(
            label: Text(imageWord(c, 'custom')),
            selected: w.custom,
            onSelected: (v) => update(() => w.custom = v),
          ),
      ],
    );
  }
}

class PublicationBar extends StatelessWidget {
  const PublicationBar({super.key});
  @override
  Widget build(BuildContext c) {
    final w = c.watch<ImageWorkspace>();
    if (w.superUser || w.data.isEmpty) return const SizedBox.shrink();
    return Wrap(
      spacing: 8,
      runSpacing: 4,
      alignment: WrapAlignment.end,
      children: [
        if (w.resets.isNotEmpty && !w.single)
          TextButton.icon(
            icon: const Icon(Icons.restore),
            onPressed:
                w.busy
                    ? null
                    : () => applyImages(
                      c,
                      w,
                      'reset',
                      w.resets.map((s) => s['id'] as String).toList(),
                    ),
            label: Text(
              imageWord(c, w.area.isEmpty ? 'resetAll' : 'resetArea'),
            ),
          ),
        if (w.drafts.isNotEmpty) ...[
          TextButton(
            onPressed: w.busy ? null : () => applyImages(c, w, 'discard', []),
            child: Text(imageWord(c, 'discard')),
          ),
          FilledButton.icon(
            icon: const Icon(Icons.check),
            onPressed: w.busy ? null : () => applyImages(c, w, 'publish', []),
            label: Text("${imageWord(c, 'publish')} (${w.drafts.length})"),
          ),
        ],
      ],
    );
  }
}

class ImageStatus extends StatelessWidget {
  const ImageStatus({super.key});
  @override
  Widget build(BuildContext c) {
    final w = c.watch<ImageWorkspace>();
    if (w.busy) return const LinearProgressIndicator();
    final failure = w.failure;
    if (failure == null) return const SizedBox.shrink();
    final offerPlan = failure.planRequired && !w.superUser;
    return ListTile(
      title: Text(
        imageWord(c, switch (failure.status) {
          403 when offerPlan => 'upgrade',
          403 => 'permission',
          409 => 'conflict',
          _ => 'error',
        }),
      ),
      onTap:
          offerPlan
              ? () {
                if (kIsWeb) {
                  showSubscriptionWebDialog(c);
                } else {
                  Navigator.push(
                    c,
                    MaterialPageRoute<void>(
                      builder: (_) => const SubscriptionMobileScreen(),
                    ),
                  );
                }
              }
              : null,
      trailing:
          w.invalid
              ? const CloseButton()
              : IconButton(
                onPressed: () => w.run(),
                icon: const Icon(Icons.refresh),
              ),
    );
  }
}

class SuperRules extends StatelessWidget {
  const SuperRules({super.key});
  @override
  Widget build(BuildContext c) {
    final w = c.watch<ImageWorkspace>();
    return Column(
      children: [
        ExpansionTile(
          title: Text(imageWord(c, 'plans')),
          children: [
            for (final p in w.rows('plans'))
              ListTile(
                title: Text(p['name']),
                trailing: Icon(
                  p['rule']['enabled']
                      ? Icons.check_circle
                      : Icons.lock_outline,
                ),
                onTap: () async {
                  var enabled = p['rule']['enabled'] as bool;
                  int? history = p['rule']['history'], days = p['rule']['days'];
                  final ok = await imageDialog<bool>(
                    c,
                    (ctx) => StatefulBuilder(
                      builder:
                          (ctx, set) => AlertDialog(
                            scrollable: true,
                            title: Text(p['name']),
                            content: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                SwitchListTile(
                                  title: Text(imageWord(c, 'title')),
                                  value: enabled,
                                  onChanged: (v) => set(() => enabled = v),
                                ),
                                for (final h in [true, false])
                                  TextFormField(
                                    initialValue: '${h ? history : days}',
                                    keyboardType: TextInputType.number,
                                    maxLength: 3,
                                    decoration: InputDecoration(
                                      labelText: imageWord(
                                        c,
                                        h ? 'versions' : 'days',
                                      ),
                                    ),
                                    onChanged:
                                        (v) => set(() {
                                          if (h) {
                                            history = int.tryParse(v);
                                          } else {
                                            days = int.tryParse(v);
                                          }
                                        }),
                                  ),
                              ],
                            ),
                            actions: [
                              FilledButton(
                                onPressed:
                                    (history ?? 0) > 0 &&
                                            history! <= 50 &&
                                            (days ?? 0) > 0 &&
                                            days! <= 365
                                        ? () => Navigator.pop(ctx, true)
                                        : null,
                                child: Text(imageWord(c, 'confirm')),
                              ),
                            ],
                          ),
                    ),
                  );
                  if (ok == true) {
                    await w.run((api) async {
                      await api.request(
                        'PUT',
                        body: {
                          'id': p['id'],
                          'enabled': enabled,
                          'days': days,
                          'history': history,
                        },
                      );
                    });
                  }
                },
              ),
          ],
        ),
        ExpansionTile(
          title: Text(imageWord(c, 'gallery')),
          children: [
            for (final g in w.rows('gallery'))
              ListTile(
                leading: SizedBox(
                  width: 64,
                  child: FutureBuilder(
                    future: w.api!.request('GET', path: "/file/${g['id']}"),
                    builder:
                        (ctx, snap) =>
                            snap.hasData
                                ? Image.memory(snap.data!)
                                : const Icon(Icons.photo_outlined),
                  ),
                ),
                title: Text(g['title']),
                subtitle: Text(
                  "${g['segment']} · ${w.slot(g['slot']) == null ? '' : slotTitle(c, w.slot(g['slot'])!)}",
                ),
                trailing: IconButton(
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () async {
                    final ok = await imageDialog<bool>(
                      c,
                      (ctx) => AlertDialog(
                        title: Text(imageWord(c, 'remove')),
                        content: Text(g['title']),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(ctx),
                            child: Text(
                              MaterialLocalizations.of(ctx).cancelButtonLabel,
                            ),
                          ),
                          FilledButton(
                            onPressed: () => Navigator.pop(ctx, true),
                            child: Text(imageWord(c, 'confirm')),
                          ),
                        ],
                      ),
                    );
                    if (ok == true) {
                      await w.run((api) async {
                        await api.request('DELETE', path: "/${g['id']}");
                      });
                    }
                  },
                ),
              ),
          ],
        ),
      ],
    );
  }
}
